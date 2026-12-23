#!/usr/bin/env bash
# Хозяин и гость на одной машине: зашёл, увидели друг друга, места совпали, сохранения целы, мусор из сети не роняет.
# Запуск: bash tools/net_check.sh ПУТЬ_К_GODOT    Успех: «NET_CHECK ok».
cd "$(dirname "$0")/.."
G="$1"; T=$(mktemp -d); mkdir -p "$T/a" "$T/b" "$T/c"
XDG_DATA_HOME="$T/a" timeout 280 "$G" --headless --path . -s res://tools/net_test.gd -- --role=host >"$T/host.log" 2>&1 &
XDG_DATA_HOME="$T/b" timeout 280 "$G" --headless --path . -s res://tools/net_test.gd -- --role=guest >"$T/guest.log" 2>&1 &
guest=$!
# гость ушёл: теперь очередь вредителя
for k in $(seq 260); do grep -q "NET_ALONE\|NET_RESULT" "$T/host.log" && break; sleep 1; done
XDG_DATA_HOME="$T/c" timeout 60 "$G" --headless --path . -s res://tools/net_test.gd -- --role=junk >"$T/junk.log" 2>&1
wait
cat "$T/host.log" "$T/guest.log" "$T/junk.log" | grep -E "^NET|ПЛОХО|SCRIPT ERROR|Parse Error|^JUNK"
ok=1
grep -q "NET_RESULT host true" "$T/host.log" && grep -q "NET_RESULT guest true" "$T/guest.log" || ok=0
grep -qE "SCRIPT ERROR|Parse Error" "$T"/*.log && ok=0
# где хозяин видит себя, там его должен видеть гость, и наоборот (не дальше 2 точек)
awk '/^NET_AT/ {k=$2; a[k]=$5; b[k]=$6; c[k]=$8; d[k]=$9} function far(x,y){return x-y>2||y-x>2}
  END {exit (a["host"]==""||a["guest"]==""||far(a["host"],c["guest"])||far(b["host"],d["guest"])||far(a["guest"],c["host"])||far(b["guest"],d["host"]))}' "$T/host.log" "$T/guest.log" || { echo "NET места не совпали"; ok=0; }
[ "$(grep -h ^NET_SET "$T/host.log" | cut -d' ' -f3-)" = "$(grep -h ^NET_SET "$T/guest.log" | cut -d' ' -f3-)" ] || { echo "NET вещи в двух городах разные"; ok=0; }
[ "$ok" = 1 ] && echo "NET_CHECK ok" || echo "NET_CHECK ПЛОХО"
rm -rf "$T"
[ "$ok" = 1 ]
