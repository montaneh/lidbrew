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
-g) if [ "$2" = batt ]; then if [ -e "$d/ac" ]; then echo "AC Power"; fi; echo "InternalBattery $(cat "$d/batt")%;"; else echo "SleepDisabled $(cat "$d/state")"; fi ;;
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
for mode in timeout battery stop crash unplug infinite batteryUnlimited stale; do
  echo 0 > "$d/state"
  echo 80 > "$d/batt"
  mkdir "$d/live"
  sleep 30 & owner=$!
  seconds=10
  if [ "$mode" = timeout ]; then seconds=1; fi
  ac=0
  if [ "$mode" = unplug ]; then touch "$d/ac"; ac=1; fi
  if [ "$mode" = batteryUnlimited ]; then seconds=0; fi
  if [ "$mode" = infinite ] || [ "$mode" = stale ]; then
    seconds=0
    ac=1
    if bash "$d/test" "$d/live" "$owner" 0 1; then exit 1; fi
    touch "$d/ac"
  fi
  start=$SECONDS
  bash "$d/test" "$d/live" "$owner" "$seconds" "$ac" & job=$!
  sleep 0.5
  [ "$(cat "$d/state")" = 1 ]
  case "$mode" in
    infinite) sleep 3; [ "$(cat "$d/state")" = 1 ]; rm "$d/ac";;
    stale) touch -t 202001010000 "$d/live";;
    unplug) rm "$d/ac";;
    batteryUnlimited) sleep 3; [ "$(cat "$d/state")" = 1 ]; echo 20 > "$d/batt";;
    battery) echo 19 > "$d/batt";;
    stop) rmdir "$d/live";;
    crash) kill "$owner"; wait "$owner" 2>/dev/null || true;;
  esac
  wait "$job"
  [ "$((SECONDS-start))" -lt 8 ] && [ "$(cat "$d/state")" = 0 ] || exit 1
  kill "$owner" 2>/dev/null || true
  wait "$owner" 2>/dev/null || true
  rmdir "$d/live" 2>/dev/null || true
  echo "$mode passed"
done
