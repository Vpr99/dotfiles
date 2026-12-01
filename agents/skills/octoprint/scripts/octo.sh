#!/usr/bin/env bash
# OctoPrint CLI for the Prusa MINI+ at http://octoprint. The API key comes from the 1Password
# Agents vault via op-agent and is never printed or written to disk.
#   octo.sh status | ports | diag [N] | connect [PORT] | files [N] | info NAME | upload FILE [--select] | snapshot OUT.jpg
#   octo.sh print NAME --confirm | cancel --confirm | pause | resume
set -euo pipefail
set +x

OCTO_URL="${OCTO_URL:-http://octoprint}"
OP_REF="op://Agents/octoprint/credential"

# op-agent (~/.local/bin) reads via the agents-mac service account: no Touch ID, no tmux.
KEY="$(op-agent read "$OP_REF")"
api() { curl -sS -m "${TIMEOUT:-15}" -H "X-Api-Key: $KEY" "$@"; }
need_confirm() { [ "${1:-}" = --confirm ] || { echo "refusing: pass --confirm only after the user explicitly asked for this" >&2; exit 2; }; }
job() { api -H "Content-Type: application/json" -X POST -d "$1" -o /dev/null -w "http:%{http_code}\n" "$OCTO_URL/api/job"; }

cmd="${1:-status}"
shift || true
case "$cmd" in
  status)
    api "$OCTO_URL/api/connection" | jq -c '{connection: .current.state, port: .current.port}'
    # /api/printer is 409 while the printer is disconnected
    p="$(api -w '\n%{http_code}' "$OCTO_URL/api/printer?exclude=sd")"
    if [ "$(tail -n1 <<<"$p")" = 200 ]; then
      sed '$d' <<<"$p" | jq -c '{state: .state.text, hotend: .temperature.tool0, bed: .temperature.bed}'
    else
      echo "printer: not operational (http $(tail -n1 <<<"$p"))"
    fi
    api "$OCTO_URL/api/job" | jq -c '{job: .job.file.name, state, progress: .progress.completion, elapsed_s: .progress.printTime, left_s: .progress.printTimeLeft}'
    ;;
  ports)
    # what OctoPrint can see: available serial ports, last-used port, and the current state
    api "$OCTO_URL/api/connection" | jq -c '{state: .current.state, port: .current.port, ports: .options.ports, preferred: .options.portPreference, baud: .options.baudratePreference}'
    ;;
  diag)
    # read-only health: Pi throttle/undervoltage (Pi Support plugin) and the tail of octoprint.log
    api "$OCTO_URL/api/plugin/pi_support" | jq -c '{model, throttle_state, octopi_version}' 2>/dev/null || echo "pi_support: unavailable"
    api -f "$OCTO_URL/plugin/logging/logs/octoprint.log" | grep -a -i -E 'serial|tty|port|usb|undervolt|error|connect' | tail -n "${1:-40}" || echo "log: unavailable"
    ;;
  connect)
    # reconnect to the printer (auto port/baud unless given): connect [PORT]
    body="$(jq -nc --arg p "${1:-AUTO}" '{command:"connect", port:$p, baudrate:0, autoconnect:true}')"
    api -H "Content-Type: application/json" -X POST -d "$body" -o /dev/null -w "http:%{http_code}\n" "$OCTO_URL/api/connection"
    ;;
  files)
    api "$OCTO_URL/api/files/local?recursive=true" | jq -r --argjson n "${1:-15}" \
      '[.files[] | select(.type == "machinecode")] | sort_by(-.date) | .[:$n][] | [.path, .size, (.date | todate), (.gcodeAnalysis.estimatedPrintTime // "?" | tostring)] | @tsv'
    ;;
  info)
    api "$OCTO_URL/api/files/local/${1:?NAME}" | jq '{path, size, date: (.date | todate), est_s: .gcodeAnalysis.estimatedPrintTime, filament_mm: .gcodeAnalysis.filament.tool0.length, prints}'
    ;;
  upload)
    f="${1:?FILE}"
    sel=false; [ "${2:-}" = --select ] && sel=true
    TIMEOUT=300 api -F "file=@$f" -F "select=$sel" -F "print=false" "$OCTO_URL/api/files/local" | jq -c '{done, path: .files.local.path}'
    remote="$(api "$OCTO_URL/api/files/local/$(basename "$f")" | jq -r .size)"
    local_size="$(wc -c <"$f" | tr -d ' ')"
    [ "$remote" = "$local_size" ] && echo "verified: $remote bytes" || { echo "size mismatch: local $local_size remote $remote" >&2; exit 1; }
    ;;
  print)
    name="${1:?NAME}"; need_confirm "${2:-}"
    api -H "Content-Type: application/json" -X POST -d '{"command":"select","print":true}' -o /dev/null -w "http:%{http_code}\n" "$OCTO_URL/api/files/local/$name"
    ;;
  cancel) need_confirm "${1:-}"; job '{"command":"cancel"}' ;;
  pause) job '{"command":"pause","action":"pause"}' ;;
  resume) job '{"command":"pause","action":"resume"}' ;;
  snapshot)
    o="${1:?OUT.jpg}"
    ct="$(api -o "$o" -w '%{http_code} %{content_type}' "$OCTO_URL/webcam/?action=snapshot")"
    case "$ct" in 200\ image/*) echo "saved $o" ;; *) rm -f "$o"; echo "no webcam image ($ct)" >&2; exit 1 ;; esac
    ;;
  *) sed -n '2,5p' "$0"; exit 2 ;;
esac
