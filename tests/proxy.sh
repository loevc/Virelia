#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/proxy/config.sh
out=$(mktemp -d)
trap 'rm -f -- "$out"/{proxy.env,80proxy,git.conf,http-proxy.conf,containers.env,shell.sh}; rmdir "$out"' EXIT
read_settings configs/proxy/proxy.env.example
render "$out"
test "$url" = http://192.168.1.12:7890
for invalid in '127.0.0.1:0' '1.2.3.4:65536' '10.1.1.256:80' '1.2.3.4:80;false' 'user@1.1.1.1:80' '01.2.3.4:80'; do
  if valid_endpoint "$invalid"; then exit 1; fi
done
endpoint=127.0.0.1:3128
render "$out"
source "$out/shell.sh"
test "$http_proxy" = http://127.0.0.1:3128
test "$HTTPS_PROXY" = "$http_proxy"
test "$(git config -f "$out/git.conf" --get http.proxy)" = "$http_proxy"
grep -Fq "$http_proxy/" "$out/80proxy"
grep -Fq "HTTP_PROXY=$http_proxy" "$out/http-proxy.conf"
grep -Fq 'ollama,open-webui,vllm' "$out/containers.env"
enabled=0
render "$out"
source "$out/shell.sh"
test -z "${http_proxy-}${HTTPS_PROXY-}${ALL_PROXY-}${no_proxy-}"
for file in git.conf 80proxy containers.env; do test ! -s "$out/$file"; done
test "$(cat "$out/http-proxy.conf")" = '[Service]'
read_settings "$out/proxy.env"
test "$enabled:$endpoint" = 0:127.0.0.1:3128
echo 'Proxy render tests passed'
