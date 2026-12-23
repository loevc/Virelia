#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $# == 0 ]] || { echo "Usage: bash scripts/setup.sh" >&2; exit 2; }
legacy=${VIRELIA_WSL_ROOT:-/home/loevc/workspace/Virelia}
nproc
free -h
systemctl is-active docker containerd
systemctl --failed --no-legend
docker version --format 'Docker {{.Server.Version}}'
docker compose version
docker network inspect ai-network --format 'Network {{.Name}} ({{.Driver}})'
for file in docker/{ollama,open-webui}/compose.yml docker/vllm/docker-compose.yml; do
  docker compose -f "$file" config --quiet
  echo "OK $file"
  if [[ -f "$legacy/$file" ]] && ! diff -q --strip-trailing-cr "$file" "$legacy/$file" >/dev/null; then
    echo "Warning: $file differs between Windows and WSL" >&2
  fi
done
for name in ollama open-webui vllm; do
  if docker container inspect "$name" >/dev/null 2>&1; then
    actual=$(docker inspect -f '{{range .Mounts}}{{println .Source}}{{end}}' "$name")
    if grep -Fxq "$legacy/data/$name" <<<"$actual"; then
      echo "$name: WSL data in $legacy/data/$name (Windows copy is independent)"
    elif grep -Fxq "$(pwd -P)/data/$name" <<<"$actual"; then
      echo "$name: using current project data"
    else
      echo "Unexpected mount for $name" >&2
      exit 1
    fi
    docker inspect -f '{{.Name}} {{.State.Status}}' "$name"
  else
    echo "$name: no container"
  fi
done
df -h / . /mnt/c
docker ps --format '{{.Names}} {{.Status}} {{.Ports}}'
docker system df
