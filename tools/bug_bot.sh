#!/usr/bin/env bash
# Бот-проверщик: все части сразу, по очереди не больше числа ядер. bash tools/bug_bot.sh [секунд] [зёрен]
cd "$(dirname "$0")/.."
G="${GODOT:-${GODOT_DIR:-$HOME/godot48}/Godot_v4.8-stable_linux.x86_64}"
SECS=${1:-120}; N=${2:-2}; OUT=$(mktemp -d); CPU=$(nproc)
slot() { while [ "$(jobs -rp | wc -l)" -ge "$CPU" ]; do wait -n; done; }
for s in $(seq 1 "$N"); do for p in ${3:-bag city walk house yard vault boss life den deep school fresh map start}; do
  slot; mkdir -p "$OUT/$p$s"
  XDG_DATA_HOME="$OUT/$p$s" timeout 600 "$G" --headless --fixed-fps 60 --path . -s res://tools/bug_bot.gd -- --part=$p --seed=$s --secs=$SECS >"$OUT/$p$s.log" 2>&1 || echo "БОТ $p$s: код $?" >>"$OUT/$p$s.log" &
done; done; wait
grep -hE '^БАГ|^БОТ' "$OUT"/*.log | sort | uniq -c | sort -rn
echo "--- ошибки скриптов ---"
grep -hA2 -E 'SCRIPT ERROR|Parse Error' "$OUT"/*.log | grep -v '^--' | sort | uniq -c | sort -rn | head -40
echo "журналы: $OUT"
