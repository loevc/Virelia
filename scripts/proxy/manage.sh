#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
source scripts/proxy/config.sh
cfg=/srv/virelia/configs
apt=/etc/apt/apt.conf.d/80proxy
unit=/etc/systemd/system/docker.service.d/http-proxy.conf
profile=/etc/profile.d/virelia-proxy.sh
gitfile=/etc/virelia-git.conf
hook='[ ! -r /etc/profile.d/virelia-proxy.sh ] || . /etc/profile.d/virelia-proxy.sh'
fail() { echo "ERROR: $*" >&2; exit 1; }
[[ $EUID == 0 ]] || fail 'Run with sudo'
action=${1:-check}
case "$action" in
  setup|enable|disable|check) (( $# <= 1 )) || fail 'Unexpected argument' ;;
  set) [[ $# == 2 ]] && valid_endpoint "$2" || fail 'Expected set IPv4:port' ;;
  *) fail 'Use setup | enable | disable | set IPv4:port | check' ;;
esac
exec 9>/run/virelia-proxy.lock
flock -n 9 || fail 'Another proxy operation is running'
tmp=$(mktemp -d)
trap 'rm -f -- "$tmp"/{proxy.env,80proxy,git.conf,http-proxy.conf,containers.env,shell.sh}; rmdir "$tmp"' EXIT
if [[ -f $cfg/proxy.env ]]; then
  read_settings "$cfg/proxy.env" || fail 'Invalid proxy.env'
elif [[ $action == setup ]]; then
  read_settings configs/proxy/proxy.env.example || fail 'Invalid example'
else
  fail 'Run setup first'
fi
case "$action" in
  enable) enabled=1 ;;
  disable) enabled=0 ;;
  set) endpoint=$2 ;;
esac
render "$tmp"

probe() {
  local code
  code=$(curl -q -fsS --max-time 12 --connect-timeout 5 --noproxy "" --proxy "http://$endpoint" \
    -o /dev/null -w '%{http_code}' https://deb.debian.org/) || return 1
  [[ $code == 2?? || $code == 3?? ]] || return 1
  echo "HTTPS via $endpoint: $code"
}

# Only switch the three local Compose projects, never unrelated containers.
declare -A files=([ollama]=docker/ollama/compose.yml [open-webui]=docker/open-webui/compose.yml [vllm]=docker/vllm/docker-compose.yml)
services=(ollama open-webui vllm)
container_env() {
  docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' "$1" |
    sed -nE '/^(HTTP|HTTPS|ALL|NO|http|https|all|no)_(PROXY|proxy)=/p' | sort
}
daemon_matches() {
  [[ $(docker info --format '{{.HTTPProxy}}|{{.HTTPSProxy}}|{{.NoProxy}}') == "$url|$url|$bypass" ]]
}
sync_container() {
  local name=$1 file=${files[$1]} running key= digest= new_digest
  docker container inspect "$name" >/dev/null 2>&1 || return 0
  [[ $(container_env "$name") != "$(sort "$tmp/containers.env")" ]] || return 0
  [[ $(docker inspect -f '{{index .Config.Labels "com.docker.compose.project"}}' "$name") == "$name" ]] || fail "Foreign container: $name"
  [[ $(docker inspect -f '{{range .Mounts}}{{.Source}}{{end}}' "$name") == "${VIRELIA_DATA_DIR:-/srv/virelia/data}/$name" ]] || fail "Check $name data mount"
  [[ $(docker inspect -f '{{.Image}}' "$name") == "$(docker image inspect -f '{{.Id}}' "$(docker compose -f "$file" config --images)")" ]] || fail "Image changed for $name"
  running=$(docker inspect -f '{{.State.Running}}' "$name")
  if [[ $name == open-webui ]] && docker diff "$name" | grep -Fx 'A /app/backend/.webui_secret_key' >/dev/null; then
    key=$(docker cp open-webui:/app/backend/.webui_secret_key - | base64 -w0)
    digest=$(printf %s "$key" | base64 -d | tar -xO | sha256sum)
  fi
  docker compose -f "$file" create --no-build --pull never --force-recreate
  if [[ -n $key ]]; then
    printf %s "$key" | base64 -d | docker cp - open-webui:/app/backend/
    new_digest=$(docker cp open-webui:/app/backend/.webui_secret_key - | tar -xO | sha256sum)
    [[ $digest == "$new_digest" ]] || fail 'WebUI key mismatch'
  fi
  if [[ $running == true ]]; then docker start "$name" >/dev/null; fi
}

put() {
  if ! cmp -s "$1" "$2"; then
    install -m 0644 -o root -g root "$1" "$2.new"
    mv -fT "$2.new" "$2"
  fi
}
onboard() {
  local backup=/srv/virelia/migration/proxy-original
  local rc=/home/loevc/.bashrc
  if [[ ! -d $backup ]]; then
    install -d -m 0700 "$backup"
    for f in "$apt" "$unit" "$rc" /etc/bash.bashrc /etc/gitconfig "$gitfile" "$profile"; do
      if [[ -f $f ]]; then cp -a --parents "$f" "$backup/"; fi
    done
  fi
  # Remove only the old exports verified on this Debian host, as their owner.
  if grep -qE '^export (https?|all)_proxy=(http|socks5)://192\.168\.1\.10:7897$' "$rc"; then
    runuser -u loevc -- sed -i -E '\#^export (https?|all)_proxy=(http|socks5)://192\.168\.1\.10:7897$#d' "$rc"
  fi
  put scripts/proxy/profile.sh "$profile"
  grep -Fxq "$hook" /etc/bash.bashrc || printf '\n%s\n' "$hook" >> /etc/bash.bashrc
  if ! git config --system --get-all include.path | grep -Fxq "$gitfile"; then
    git config --system --add include.path "$gitfile"
  fi
}

declare -A paths=([proxy.env]="$cfg/proxy.env" [shell.sh]="$cfg/shell.sh" [containers.env]="$cfg/containers.env"
                  [80proxy]="$apt" [git.conf]="$gitfile" [http-proxy.conf]="$unit")
if [[ $action != check ]]; then
  if [[ $enabled == 1 || $action == set ]]; then probe || fail 'Proxy test failed; configuration unchanged'; fi
  docker info >/dev/null
  for name in "${services[@]}"; do docker compose -f "${files[$name]}" config --quiet; done
  if [[ $action == setup ]]; then
    install -d -m 0755 "$cfg" "$(dirname "$unit")"
    onboard
  fi
  for item in shell.sh containers.env 80proxy git.conf http-proxy.conf proxy.env; do
    put "$tmp/$item" "${paths[$item]}"
  done
  if ! daemon_matches; then
    echo 'Docker daemon proxy changed. Restarting Docker.'
    systemctl daemon-reload
    systemctl restart docker
    daemon_matches || fail 'Docker proxy mismatch; check daemon.json'
  fi
  for name in "${services[@]}"; do sync_container "$name"; done
fi

echo "Proxy enabled=$enabled endpoint=$endpoint"
offline=0
if [[ $action == check && $enabled == 1 ]]; then probe || offline=1; fi
for item in "${!paths[@]}"; do
  cmp -s "$tmp/$item" "${paths[$item]}" || fail "Configuration drift: ${paths[$item]}"
done
for user in loevc root; do
  actual=$(runuser -u "$user" -- bash -ic 'printf "%s|%s|%s" "${http_proxy-}" "${https_proxy-}" "${all_proxy-}"' 2>/dev/null)
  [[ $actual == "$url|$url|$url" ]] || fail "$user Bash mismatch"
  actual=$(runuser -u "$user" -- git -c safe.directory="$PWD" config --get-urlmatch http.proxy https://github.com/loevc/Virelia.git || :)
  [[ $actual == "$url" ]] || fail "$user Git mismatch"
  echo "$user Bash + Git HTTPS OK"
done
for scheme in http https; do
  actual=$(apt-config shell P "Acquire::$scheme::Proxy")
  if [[ $enabled == 1 ]]; then
    [[ $actual == "P='$url/'" ]] || fail "APT $scheme mismatch"
  else
    [[ -z $actual ]] || fail "APT $scheme still enabled"
  fi
done
daemon_matches || fail 'Docker daemon mismatch'
echo 'APT + Docker daemon OK'
for name in "${services[@]}"; do
  file=${files[$name]}
  actual=$(docker compose -f "$file" config | sed -nE 's/^ +((HTTP|HTTPS|ALL|NO|http|https|all|no)_(PROXY|proxy)): (.*)$/\1=\4/p' | sort)
  [[ $actual == "$(sort "$tmp/containers.env")" ]] || fail "$name Compose mismatch"
  if docker container inspect "$name" >/dev/null 2>&1; then
    [[ $(container_env "$name") == "$actual" ]] || fail "$name container needs recreation"
    echo "$name Compose + container OK"
  else
    echo "$name Compose OK (not created)"
  fi
done
(( offline == 0 )) || fail 'Configuration matches, but the HTTPS proxy test failed'
