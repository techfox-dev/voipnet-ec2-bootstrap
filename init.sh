#!/usr/bin/env bash
set -Eeuo pipefail

readonly TARGET="/opt/voipnet-online-messaging-api"

if [[ "${EUID}" -eq 0 ]]; then
  printf '%s\n' 'Run this script as your normal Debian user, not as root.' >&2
  exit 1
fi

if [[ "$(. /etc/os-release && printf '%s' "$ID")" != debian || "$(. /etc/os-release && printf '%s' "$VERSION_ID")" != 13 ]]; then
  printf '%s\n' 'This bootstrap supports Debian 13 only.' >&2
  exit 1
fi

sudo -v
sudo apt-get update
sudo apt-get install -y ca-certificates curl git openssh-client
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
printf 'Types: deb\nURIs: https://download.docker.com/linux/debian\nSuites: trixie\nComponents: stable\nArchitectures: %s\nSigned-By: /etc/apt/keyrings/docker.asc\n' "$(dpkg --print-architecture)" | sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo systemctl enable --now docker
sudo install -d -o "$USER" -g "$(id -gn)" "$TARGET"

printf '\n%s\n' 'Bootstrap complete.' 'Clone the private repository manually with your SSH access:' "git clone git@github.com:techfox-dev/voipnet-online-messaging-api.git $TARGET" 'Then copy .env.example to .env, fill in the values, and run ./init.sh.'
