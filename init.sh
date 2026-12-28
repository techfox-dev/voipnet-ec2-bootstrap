#!/usr/bin/env bash
set -Eeuo pipefail

readonly REPOSITORY="techfox-dev/voipnet-online-messaging-api"
readonly TARGET="/opt/voipnet-online-messaging-api"
readonly SSH_ALIAS="github.com-voipnet-messaging"
readonly DEPLOY_KEY="$HOME/.ssh/voipnet-online-messaging-api-deploy"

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
sudo apt-get install -y ca-certificates curl git gh openssh-client
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
printf 'Types: deb\nURIs: https://download.docker.com/linux/debian\nSuites: trixie\nComponents: stable\nArchitectures: %s\nSigned-By: /etc/apt/keyrings/docker.asc\n' "$(dpkg --print-architecture)" | sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo systemctl enable --now docker

export GH_CONFIG_DIR="$(mktemp -d)"
trap 'rm -rf "$GH_CONFIG_DIR"' EXIT

if ! gh auth status --hostname github.com >/dev/null 2>&1; then
  gh auth login --hostname github.com --git-protocol https --web
fi

install -d -m 0700 "$HOME/.ssh"
if [[ ! -f "$DEPLOY_KEY" && ! -f "$DEPLOY_KEY.pub" ]]; then
  ssh-keygen -q -t ed25519 -N '' -C "voipnet-online-messaging-api deploy key" -f "$DEPLOY_KEY"
elif [[ ! -f "$DEPLOY_KEY" || ! -f "$DEPLOY_KEY.pub" ]]; then
  printf '%s\n' 'Deploy key files are incomplete. Move them aside and rerun this script.' >&2
  exit 1
fi
chmod 0600 "$DEPLOY_KEY"
chmod 0644 "$DEPLOY_KEY.pub"

public_key="$(cat "$DEPLOY_KEY.pub")"
existing_keys="$(gh api "repos/$REPOSITORY/keys" --jq '.[].key')"
if ! grep -Fxq -- "$public_key" <<< "$existing_keys"; then
  if ! gh api --method POST "repos/$REPOSITORY/keys" \
    -f title="$(hostname)-read-only-deploy" \
    -f key="$public_key" \
    -F read_only=true >/dev/null; then
    printf '%s\n' 'GitHub rejected the deploy key (HTTP 422).' \
      'Common causes: deploy-key creation is disabled for techfox-dev, or this key is already used by another repository.' \
      'An organization owner can check Settings > Member privileges > Deploy keys. Enabling deploy keys lets repositories use repo-scoped keys; this key remains read-only and limited to the API repository.' >&2
    exit 1
  fi
fi

ssh_config="$HOME/.ssh/config"
if ! grep -Fqx "Host $SSH_ALIAS" "$ssh_config" 2>/dev/null; then
  temporary_config="$(mktemp)"
  {
    printf 'Host %s\n  HostName github.com\n  User git\n  IdentityFile %s\n  IdentitiesOnly yes\n  StrictHostKeyChecking accept-new\n' "$SSH_ALIAS" "$DEPLOY_KEY"
    if [[ -f "$ssh_config" ]]; then cat "$ssh_config"; fi
  } > "$temporary_config"
  install -m 0600 "$temporary_config" "$ssh_config"
  rm -f "$temporary_config"
fi

remote="git@$SSH_ALIAS:$REPOSITORY.git"
if [[ -d "$TARGET/.git" ]]; then
  if [[ "$(git -C "$TARGET" remote get-url origin)" != "$remote" ]]; then
    printf '%s\n' "Existing checkout at $TARGET has a different origin. Resolve it before rerunning." >&2
    exit 1
  fi
  git -C "$TARGET" pull --ff-only
elif [[ -e "$TARGET" ]]; then
  printf '%s\n' "$TARGET exists and is not a Git checkout. Move it before rerunning." >&2
  exit 1
else
  sudo install -d -o "$USER" -g "$(id -gn)" "$TARGET"
  git clone "$remote" "$TARGET"
fi

printf '\n%s\n' 'Bootstrap complete.' "Private repo: $TARGET" 'Next: cd to the repo, copy .env.example to .env, fill in the values, then run ./init.sh.'
