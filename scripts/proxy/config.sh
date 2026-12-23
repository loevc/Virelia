# Sourced by manage.sh and the isolated configuration tests.
valid_endpoint() {
  local ip port n
  [[ $1 =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}:[1-9][0-9]{0,4}$ ]] || return 1
  ip=${1%:*}
  port=${1##*:}
  (( port <= 65535 )) || return 1
  for n in ${ip//./ }; do
    [[ $n == 0 || $n != 0* ]] && (( 10#$n <= 255 )) || return 1
  done
}

read_settings() {
  # Never execute the data file as shell code.
  local -a lines
  mapfile -t lines < "$1"
  [[ ${#lines[@]} == 2 && ${lines[0]%$'\r'} =~ ^ENABLED=[01]$ && ${lines[1]} == ENDPOINT=* ]] || return 1
  enabled=${lines[0]%$'\r'}
  enabled=${enabled#*=}
  endpoint=${lines[1]%$'\r'}
  endpoint=${endpoint#*=}
  valid_endpoint "$endpoint"
}

render() {
  local out=$1 key
  valid_endpoint "$endpoint" || return 1
  [[ $enabled == 0 || $enabled == 1 ]] || return 1
  url="http://$endpoint"
  # Keep Docker's existing bypass list so onboarding requires no daemon restart.
  bypass=localhost,127.0.0.1
  local direct="$bypass,::1,ollama,open-webui,vllm,host.docker.internal"
  printf 'ENABLED=%s\nENDPOINT=%s\n' "$enabled" "$endpoint" > "$out/proxy.env"
  printf '[Service]\n' > "$out/http-proxy.conf"
  : > "$out/80proxy"
  : > "$out/git.conf"
  : > "$out/containers.env"
  if [[ $enabled == 1 ]]; then
    for key in http https; do
      printf 'Acquire::%s::Proxy "%s/";\n' "$key" "$url" >> "$out/80proxy"
      printf 'Environment="%s_PROXY=%s"\n' "${key^^}" "$url" >> "$out/http-proxy.conf"
    done
    printf 'Environment="NO_PROXY=%s"\n' "$bypass" >> "$out/http-proxy.conf"
    printf '[http]\n\tproxy = %s\n' "$url" > "$out/git.conf"
    for key in HTTP_PROXY HTTPS_PROXY ALL_PROXY http_proxy https_proxy all_proxy; do
      printf '%s=%s\n' "$key" "$url" >> "$out/containers.env"
    done
    printf 'NO_PROXY=%s\nno_proxy=%s\n' "$direct" "$direct" >> "$out/containers.env"
    sed 's/^/export /' "$out/containers.env" > "$out/shell.sh"
  else
    url=
    bypass=
    echo 'unset HTTP_PROXY HTTPS_PROXY ALL_PROXY NO_PROXY http_proxy https_proxy all_proxy no_proxy' > "$out/shell.sh"
  fi
}
