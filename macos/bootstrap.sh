#!/usr/bin/env bash
# Installs Ansible and its dependencies so that setup-macos.yml can be applied.
#
# Homebrew is intentionally NOT installed here, the playbook installs it.
# macOS only ships Python 3.9, which is too old for current ansible-core, so the
# script uses uv (standalone, no dependencies) to fetch a recent Python and to
# install ansible-core into an isolated environment under ~/.local.
set -euo pipefail

PYTHON_VERSION="${PYTHON_VERSION:-3.13}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "This script is meant for macOS only."
    exit 1
fi

if [[ $EUID == 0 ]]; then
    echo "Please run this script as your regular user, not with sudo."
    exit 1
fi

# Tools are called by full path on purpose: if ~/.local/bin were added to PATH
# here, the uv installer and `uv tool update-shell` would assume it's already
# configured and skip adding it to the shell profile.
UV="$(command -v uv || echo "$HOME/.local/bin/uv")"

if [[ ! -x "$UV" ]]; then
    # The installer also adds ~/.local/bin (uv and uv tools) to the shell profile
    echo "Installing uv..."
    curl -LsSf https://astral.sh/uv/install.sh | sh
elif [[ "$UV" != "$HOME/.local/bin/uv" ]]; then
    # uv installed some other way, its tools directory may not be in PATH yet.
    # Fails harmlessly when the profile is already set up but not yet loaded.
    echo "Making sure uv tools are in PATH for new shells..."
    "$UV" tool update-shell || true
fi

echo "Installing ansible-core (Python $PYTHON_VERSION)..."
"$UV" tool install --upgrade --python "$PYTHON_VERSION" ansible-core

echo "Installing Ansible Galaxy dependencies..."
"$("$UV" tool dir --bin)/ansible-galaxy" install -r "$SCRIPT_DIR/requirements.yml"

echo "Done :)"
echo "Re-open your shell so that ~/.local/bin is in PATH, then apply the playbook:"
echo "  ansible-playbook -i inventory.yml -K setup-macos.yml"
