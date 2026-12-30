#!/usr/bin/env bash
# Install / start Jellyfin. Safe to re-run; an existing .env keeps its settings.
# Usage: ./scripts/install.sh [--cpu|--nvidia]   (default: detect the GPU)
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail
cd "$(dirname "$0")/.."

die() { echo "!!! $*" >&2; exit 1; }

gpu=auto
case "${1:-}" in
  "") ;;
  --cpu) gpu=cpu ;;
  --nvidia) gpu=nvidia ;;
  -h|--help) sed -n '2,3p' "$0"; exit 0 ;;
  *) die "Unknown option: $1" ;;
esac

docker compose version >/dev/null 2>&1 || die "Docker with the Compose plugin is required."
docker info >/dev/null 2>&1 || die "Cannot reach Docker as $(id -un). Is it running, and are you in the docker group?"

# get_env KEY: read a value from .env; set_env KEY VALUE: replace or append it
get_env() { sed -n "s/^$1=//p" .env | tail -n1; }
set_env() {
  if grep -q "^$1=" .env; then
    sed -i "s|^$1=.*|$1=$2|" .env
  else
    printf '%s=%s\n' "$1" "$2" >> .env
  fi
}

if [ ! -f .env ]; then
  cp .env.example .env
  # Run as the invoking user, unless that is root
  if [ "$(id -u)" != 0 ]; then
    set_env PUID "$(id -u)"
    set_env PGID "$(id -g)"
  fi
  tz=$(timedatectl show -p Timezone --value 2>/dev/null || cat /etc/timezone 2>/dev/null || true)
  [ -z "$tz" ] || set_env TZ "$tz"
  echo ">>> created .env"
fi

media=$(get_env MEDIA_DIR)
media=${media:-\~/media}
media=${media/#\~/$HOME}
if [ ! -d "$media" ]; then
  mkdir -p "$media/movies" "$media/shows"
  echo ">>> created $media"
fi

if [ "$gpu" = auto ]; then
  gpu=cpu
  if nvidia-smi -L >/dev/null 2>&1; then gpu=nvidia; fi
fi
files=docker-compose.yml
if [ "$gpu" = nvidia ]; then
  docker info --format '{{json .Runtimes}}' | grep -q nvidia ||
    die "nvidia-container-toolkit is not set up (see README). Use --cpu to run without the GPU."
  files+=:docker-compose.nvidia.yml
fi
# Saved so plain `docker compose ...` uses the same files
set_env COMPOSE_FILE "$files"
echo ">>> transcoding: $gpu"

docker compose up -d --wait --wait-timeout 180 || die "Jellyfin did not start. See: docker compose logs jellyfin"

port=$(get_env JELLYFIN_PORT)
echo ">>> Jellyfin is running: http://$(hostname -I 2>/dev/null | awk '{print $1}'):${port:-8096}"
echo "    On a new install, open it now and create the admin account."
