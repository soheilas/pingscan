#!/usr/bin/env bash
# pingscan.sh - ping all usable hosts in a CIDR range in parallel
# usage: bash pingscan.sh 94.183.154.16/28 [-j 100] [-c 2] [-w 1] [-o out.txt]

set -u

JOBS=100
COUNT=2
WAIT=1
OUT=""

CIDR="${1:-}"
shift || true

while [ $# -gt 0 ]; do
  case "$1" in
    -j) JOBS="$2"; shift 2 ;;
    -c) COUNT="$2"; shift 2 ;;
    -w) WAIT="$2"; shift 2 ;;
    -o) OUT="$2"; shift 2 ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac
done

if [ -z "$CIDR" ]; then
  echo "usage: bash $0 <ip/prefix> [-j jobs] [-c count] [-w timeout] [-o file]" >&2
  exit 1
fi

IP="${CIDR%%/*}"
PFX="${CIDR#*/}"
[ "$IP" = "$CIDR" ] && PFX=32

if ! [[ "$IP" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || ! [[ "$PFX" =~ ^[0-9]+$ ]] || [ "$PFX" -gt 32 ]; then
  echo "invalid CIDR: $CIDR" >&2
  exit 1
fi

IFS=. read -r a b c d <<< "$IP"
for o in $a $b $c $d; do
  [ "$o" -le 255 ] || { echo "invalid IP: $IP" >&2; exit 1; }
done

ip2int() { local A B C D; IFS=. read -r A B C D <<< "$1"; echo $(( (A<<24)+(B<<16)+(C<<8)+D )); }
int2ip() { local n=$1; echo "$(( (n>>24)&255 )).$(( (n>>16)&255 )).$(( (n>>8)&255 )).$(( n&255 ))"; }

BASE=$(ip2int "$IP")
MASK=$(( PFX == 0 ? 0 : (0xFFFFFFFF << (32-PFX)) & 0xFFFFFFFF ))
NET=$(( BASE & MASK ))
BC=$(( NET | (~MASK & 0xFFFFFFFF) ))

# subnet & broadcast are not usable hosts
if [ "$PFX" -ge 31 ]; then
  FIRST=$NET; LAST=$BC
else
  FIRST=$(( NET + 1 )); LAST=$(( BC - 1 ))
fi

[ -z "$OUT" ] && OUT="pingscan_$(echo "$CIDR" | tr '/.' '_-')_$(date +%Y%m%d-%H%M%S).txt"

TOTAL=$(( LAST - FIRST + 1 ))
echo "Range   : $CIDR"
echo "Network : $(int2ip $NET)   Broadcast: $(int2ip $BC)"
echo "Hosts   : $(int2ip $FIRST) - $(int2ip $LAST)  ($TOTAL)"
echo "Output  : $OUT"
echo "-------------------------------------------"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

probe() {
  local ip="$1" tmp="$2" cnt="$3" wt="$4"
  if ping -c "$cnt" -W "$wt" -q "$ip" >/dev/null 2>&1; then
    printf 'UP\t%s\n' "$ip" > "$tmp/$ip"
  else
    printf 'DOWN\t%s\n' "$ip" > "$tmp/$ip"
  fi
}
export -f probe

running=0
for (( n=FIRST; n<=LAST; n++ )); do
  ip=$(int2ip "$n")
  probe "$ip" "$TMP" "$COUNT" "$WAIT" &
  running=$(( running + 1 ))
  if [ "$running" -ge "$JOBS" ]; then
    wait -n 2>/dev/null || wait
    running=$(( running - 1 ))
  fi
done
wait

UP=0; DOWN=0
{
  echo "# ping scan $CIDR  -  $(date '+%Y-%m-%d %H:%M:%S')"
  echo "# usable hosts: $(int2ip $FIRST) - $(int2ip $LAST)"
} > "$OUT"

for (( n=FIRST; n<=LAST; n++ )); do
  ip=$(int2ip "$n")
  line=$(cat "$TMP/$ip" 2>/dev/null || printf 'DOWN\t%s\n' "$ip")
  st="${line%%	*}"
  if [ "$st" = "UP" ]; then
    printf '  ✅ %-15s  UP\n' "$ip"
    printf '✅ %-15s  UP\n' "$ip" >> "$OUT"
    UP=$(( UP + 1 ))
  else
    printf '  ❌ %-15s  DOWN\n' "$ip"
    printf '❌ %-15s  DOWN\n' "$ip" >> "$OUT"
    DOWN=$(( DOWN + 1 ))
  fi
done

echo "-------------------------------------------"
echo "UP: $UP    DOWN: $DOWN    TOTAL: $TOTAL"
{
  echo
  echo "# UP: $UP  DOWN: $DOWN  TOTAL: $TOTAL"
} >> "$OUT"
echo "saved -> $OUT"
