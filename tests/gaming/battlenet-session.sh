#!/usr/bin/env bash
set -euo pipefail
source "$1"
prefix=$(mktemp -d)
launcher_pid=''
game_pid=''
trap 'kill ${launcher_pid:-} ${game_pid:-} 2>/dev/null || true; rm -rf "$prefix"' EXIT
notify-send() { :; }
wine-prefix-dpi() { if [ "$1" = display ]; then echo 96; fi; }

# Exercise the same byte layout as /proc/PID/environ, including an early
# match followed by more data than fits in a pipe.
for key in WINEPREFIX STEAM_COMPAT_DATA_PATH; do
  for dir in "$prefix" "$prefix/pfx" "$prefix/pfx/"; do
    printf '%s=%s\0PADDING=%0131072d\0' "$key" "$dir" 0 > "$prefix/environ"
    matches_prefix "$prefix/environ"
  done
  printf 'OTHER=first line\n%s=%s\0%s=%s/other\0' "$key" "$prefix" "$key" "$prefix" > "$prefix/environ"
  if matches_prefix "$prefix/environ"; then echo "Mistook unrelated data for $key" >&2; exit 1; fi
done

wait_for_cmdline() {
  local pid=$1 expected=$2 cmd attempt
  for ((attempt=0; attempt<100; attempt++)); do
    cmd=''
    { IFS= read -r -d '' cmd < "/proc/$pid/cmdline"; } 2>/dev/null || true
    if [ "$cmd" = "$expected" ]; then return 0; fi
    sleep 0.05
  done
  echo "Timed out waiting for pid $pid cmdline '$expected' (saw '$cmd')" >&2
  return 1
}

env WINEPREFIX="$prefix/pfx" bash -c 'exec -a "C:\Program Files (x86)\Battle.net\Battle.net.exe" bash -c "sleep 60; :"' &
launcher_pid=$!
wait_for_cmdline "$launcher_pid" 'C:\Program Files (x86)\Battle.net\Battle.net.exe'
if prefix_has_game; then echo 'Launcher mistaken for a game' >&2; exit 1; fi

# An unfamiliar executable must block restart as reliably as Wow.exe does.
env WINEPREFIX="$prefix/pfx" bash -c 'exec -a "C:\Games\UnknownGame.exe" bash -c "sleep 60; :"' &
game_pid=$!
wait_for_cmdline "$game_pid" 'C:\Games\UnknownGame.exe'
prefix_has_game
if (follow_display 96 true); then echo 'Active game did not block relaunch' >&2; exit 1; fi
kill -0 "$game_pid"
kill -0 "$launcher_pid"
kill "$game_pid"
wait "$game_pid" || true
game_pid=''
stop_prefix
wait "$launcher_pid" || true
launcher_pid=''

# An immediately failing launcher must return its status, without a restart loop.
status=0
(follow_display 96 bash -c 'exit 7') || status=$?
[ "$status" = 7 ]
echo 'PASS: real prefix process detection, active-game protection, shutdown and launcher exit status'
