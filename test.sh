#!/bin/bash
set -eu
cd "$(dirname "$0")"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
export d
sed 's|/usr/bin/pmset|"$d/mock"|g' guard.sh > "$d/test"
! grep -q /usr/bin/pmset "$d/test" || exit 1
cat > "$d/mock" <<'MOCK'
#!/bin/bash
case "$1" in
-g) if [ "$2" = batt ]; then echo "InternalBattery $(cat "$d/batt")%;"; else echo "SleepDisabled $(cat "$d/state")"; fi ;;
-a) echo "$3" > "$d/state"; echo "$3" >> "$d/log";;
esac
MOCK
chmod +x "$d/mock"
echo 0 > "$d/state"
echo 20 > "$d/batt"
if bash "$d/test" "$d" $$ 1; then exit 1; fi
echo 80 > "$d/batt"
echo 1 > "$d/state"
if bash "$d/test" "$d" $$ 1; then exit 1; fi
[ ! -e "$d/log" ]
for mode in timeout battery stop crash; do
  echo 0 > "$d/state"
  echo 80 > "$d/batt"
  mkdir "$d/live"
  sleep 30 & owner=$!
  seconds=10
  if [ "$mode" = timeout ]; then seconds=1; fi
  bash "$d/test" "$d/live" "$owner" "$seconds" & job=$!
  sleep 0.5
  [ "$(cat "$d/state")" = 1 ]
  case "$mode" in
    battery) echo 19 > "$d/batt";;
    stop) rmdir "$d/live";;
    crash) kill "$owner"; wait "$owner" 2>/dev/null || true;;
  esac
  wait "$job"
  [ "$SECONDS" -lt 30 ] && [ "$(cat "$d/state")" = 0 ] || exit 1
  kill "$owner" 2>/dev/null || true
  wait "$owner" 2>/dev/null || true
  rmdir "$d/live" 2>/dev/null || true
  echo "$mode passed"
done
