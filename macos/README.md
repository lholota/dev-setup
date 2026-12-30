# Automated development workstation set up (macOS)

Ansible-based setup of a macOS development workstation. Ansible runs locally against the machine it's started on.

> Note: this repo contains set up for what I need, it's not aimed to create a generic set up for any developer. Fork the repo for customizations.

## Layout

| Path                            | Purpose                                                                         |
| ------------------------------- | ------------------------------------------------------------------------------- |
| `bootstrap.sh`                  | Installs Ansible (via [uv](https://docs.astral.sh/uv/)) and Galaxy dependencies |
| `setup-macos.yml`               | Main playbook, imports the task files from `tasks/`                             |
| `tasks/`                        | One task file per area (packages, git, shell, ...)                              |
| `inventory.yml`                 | Single `localhost-macos` host in the `macos` group                              |
| `host_vars/localhost-macos.yml` | Local connection settings                                                       |
| `requirements.yml`              | Ansible Galaxy collections and roles                                            |

## Set up guide

> Note: all commands below are run from this `macos` directory.

1. Install Ansible and its dependencies using `./bootstrap.sh` (run as your user, not with sudo).
   - macOS only ships Python 3.9 which is too old for current Ansible, so the script installs [uv](https://docs.astral.sh/uv/), which downloads a recent Python and installs `ansible-core` into `~/.local`.
   - Re-open the shell afterwards so that `~/.local/bin` is in `PATH`.
1. Apply the playbook using `ansible-playbook -i inventory.yml setup-macos.yml`
   - The playbook asks for your password, it is used for `sudo` (e.g. creating `/opt/homebrew` or apps installed via `.pkg`). Do not pass `-K`.
   - The first steps install Xcode Command Line Tools and Homebrew (to `/opt/homebrew`, Apple Silicon only).
   - Use `--tags <tag>` to apply only a subset of the steps.
1. Open the apps one by one and give them system level permissions they require
   - Rectangle
   - OpenLogi
   - Karabiner
