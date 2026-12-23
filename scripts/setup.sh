#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $# == 0 ]] || { echo "Usage: bash scripts/setup.sh" >&2; exit 2; }
data_dir=${VIRELIA_DATA_DIR:-/srv/virelia/data}
[[ $data_dir == /* ]] || { echo 'Expected an absolute data directory' >&2; exit 1; }
export VIRELIA_DATA_DIR="${data_dir%/}"
nproc
free -h
systemctl is-active docker containerd
systemctl --failed --no-legend
docker version --format 'Docker {{.Server.Version}}'
docker compose version
docker network inspect ai-network --format 'Network {{.Name}} ({{.Driver}})'
declare -A targets=([ollama]=/root/.ollama [open-webui]=/app/backend/data [vllm]=/root/.cache/huggingface)
for name in ollama open-webui vllm; do
  file="docker/$name/compose.yml"
  if [[ $name == vllm ]]; then file=docker/vllm/docker-compose.yml; fi
  expected="$VIRELIA_DATA_DIR/$name"
  if ! docker compose -f "$file" config | sed -n 's/^[[:space:]]*source: //p' | grep -Fx "$expected" >/dev/null; then
    echo "Check $file: expected source $expected" >&2
    exit 1
  fi
  if [[ ! -d $expected ]]; then
    echo "Missing data directory: $expected" >&2
    exit 1
  fi
  echo "OK $file ($expected)"
  if docker container inspect "$name" >/dev/null 2>&1; then
    actual=$(docker inspect -f '{{range .Mounts}}{{println .Type .Source .Destination .RW}}{{end}}' "$name")
    if ! grep -Fxq "bind $expected ${targets[$name]} true" <<<"$actual"; then
      echo "Unexpected mount for $name, expected $expected -> ${targets[$name]} (rw)" >&2
      exit 1
    fi
    docker inspect -f '{{.Name}} {{.State.Status}}' "$name"
  else
    echo "$name: no container"
  fi
done
df -h "$VIRELIA_DATA_DIR" . /mnt/c
docker ps --format '{{.Names}} {{.Status}} {{.Ports}}'
docker system df
