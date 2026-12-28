set -eu
export LC_ALL=C
marker=$1
owner=$2
duration=$3
require_ac=${4:-0}
state() { /usr/bin/pmset -g | /usr/bin/awk '$1=="SleepDisabled"{print $2}'; }
safe() {
  [ -d "$marker" ] && kill -0 "$owner" 2>/dev/null &&
  /usr/bin/pmset -g batt | /usr/bin/awk -v ac="$require_ac" '
  NR==1 && /AC Power/ { ok=1 }
  !ac && /InternalBattery/ && match($0,/[0-9]+%/) { if(substr($0,RSTART,RLENGTH-1)+0>20) ok=1 }
  END {exit !ok}'
}
[ "$(state)" = 0 ] || exit 2
safe || exit 3
restore() {
  trap - EXIT HUP INT TERM
  /usr/bin/pmset -a disablesleep 0
  [ "$(state)" = 0 ] || exit 4
}
trap restore EXIT
trap 'exit 1' HUP INT TERM
/usr/bin/pmset -a disablesleep 1
[ "$(state)" = 1 ] || exit 5
end=$((SECONDS + duration))
while [ "$SECONDS" -lt "$end" ] && safe && [ "$(state)" = 1 ]; do
  /bin/sleep 3
done
