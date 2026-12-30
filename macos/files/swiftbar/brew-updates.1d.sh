#!/bin/bash
# SwiftBar plugin: number of outdated Homebrew packages in the menu bar.
# The "1d" in the file name makes SwiftBar run it once per day (and on SwiftBar start).
# Menu items call the plugin itself with "terminal upgrade" to upgrade everything, or with
# "terminal upgrade --formula|--cask <name>" to upgrade one package; it then refreshes itself.

# <swiftbar.title>Homebrew updates</swiftbar.title>
# <swiftbar.desc>Number of outdated Homebrew packages</swiftbar.desc>
# <swiftbar.hideAbout>true</swiftbar.hideAbout>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>
# <swiftbar.hideLastUpdated>false</swiftbar.hideLastUpdated>
# <swiftbar.hideDisablePlugin>true</swiftbar.hideDisablePlugin>
# <swiftbar.hideSwiftBar>false</swiftbar.hideSwiftBar>

BREW=/opt/homebrew/bin/brew
PLUGIN="${SWIFTBAR_PLUGIN_PATH:-$0}"
export HOMEBREW_NO_ENV_HINTS=1

refresh() {
  /usr/bin/open -g "swiftbar://refreshplugin?name=brew-updates"
}

# Runs the rest of the arguments (a plugin mode) in Terminal so the progress is visible.
# Reuses the front window when it is idle, opens a new one when it is busy or there is none.
# Not SwiftBar's terminal=true: with a window open it presses Cmd+T via System Events,
# which silently fails without the Accessibility permission.
if [[ "$1" == "terminal" ]]; then
  shift
  printf -v cmd '%q ' "$PLUGIN" "$@"
  /usr/bin/osascript - "clear; ${cmd}" <<'APPLESCRIPT'
on run argv
  set cmd to item 1 of argv
  tell application "Terminal"
    -- windows are ordered front to back; skip ones without a usable tab
    repeat with w in windows
      try
        set t to selected tab of w
        if (busy of t) is false then
          do script cmd in t
          set index of w to 1
          activate
          return
        end if
      end try
    end repeat
    do script cmd
    activate
  end tell
end run
APPLESCRIPT
  exit
fi

# The plugin is re-run when the upgrade ends, also when it fails or the window is closed,
# so the count is current. (SwiftBar's refresh=true would re-run it right on click.)
if [[ "$1" == "upgrade" ]]; then
  shift
  trap refresh EXIT
  "$BREW" update
  "$BREW" upgrade --yes "$@"
  exit
fi

# Refresh the package index first, otherwise `brew outdated` only knows what the last update fetched.
# Failure (e.g. offline) is not fatal, the count is then based on the previous index.
"$BREW" update --quiet >/dev/null 2>&1

if formulae=$("$BREW" outdated --formula --quiet 2>/dev/null) &&
  casks=$("$BREW" outdated --cask --quiet 2>/dev/null); then
  count=$(grep -c . <<<"${formulae}"$'\n'"${casks}")
  echo "${count} | sfimage=mug"
  echo "---"
  # Submenu with the outdated packages, clicking one upgrades just that package
  if ((count > 0)); then
    echo "Outdated packages"
    for kind in formula cask; do
      [[ $kind == formula ]] && list=$formulae || list=$casks
      while read -r pkg; do
        [[ -n $pkg ]] || continue
        echo "-- ${pkg} | bash='${PLUGIN}' param1=terminal param2=upgrade param3=--${kind} param4=${pkg} terminal=false"
      done <<<"$list"
    done
    echo "---"
  fi
else
  echo "! | sfimage=mug"
  echo "---"
  echo "brew outdated failed | color=red"
fi

echo "Open Homebrew | bash=/usr/bin/open param1=-a param2=Homebrew terminal=false"
echo "Upgrade All | bash='${PLUGIN}' param1=terminal param2=upgrade terminal=false"
# No action, refresh=true makes SwiftBar re-run the plugin on click
echo "Refresh | refresh=true"
