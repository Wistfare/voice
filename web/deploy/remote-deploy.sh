#!/usr/bin/env bash
set -Eeuo pipefail

image="${1:?usage: remote-deploy.sh <registry-image:tag>}"
cd /opt/voice-web

docker network inspect voice-edge >/dev/null 2>&1 || docker network create voice-edge >/dev/null

previous_image="$(docker inspect voice-web --format '{{.Config.Image}}' 2>/dev/null || true)"
export VOICE_WEB_IMAGE="$image"
if [[ "${VOICE_SKIP_PULL:-0}" != "1" ]]; then
  docker compose -f docker-compose.prod.yml pull
fi
docker compose -f docker-compose.prod.yml up -d --remove-orphans

healthy=false
for _ in $(seq 1 30); do
  status="$(docker inspect voice-web --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' 2>/dev/null || true)"
  if [[ "$status" == "healthy" ]]; then
    healthy=true
    break
  fi
  sleep 2
done

if [[ "$healthy" != true ]]; then
  docker compose -f docker-compose.prod.yml logs --tail=100 web >&2
  if [[ -n "$previous_image" && "$previous_image" != "$image" ]]; then
    echo "health check failed; rolling back to $previous_image" >&2
    export VOICE_WEB_IMAGE="$previous_image"
    docker compose -f docker-compose.prod.yml up -d --no-deps web
  fi
  exit 1
fi

printf '%s\n' "$image" > .deployed-image
docker image prune --force --filter 'until=168h' >/dev/null
echo "Voice website is healthy on the voice-edge network"
