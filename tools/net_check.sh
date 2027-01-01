#!/usr/bin/env bash
# Игра вдвоём: пары «хозяин и гость» на одной машине, у каждой части своя пара портов и папок.
#   meet   вход, видят друг друга, места совпали, сохранения целы, хозяин закрыл город, мусор из сети не роняет
#   things кражи, двери, разбитое, выпавшее, дома     men  стража: погоня, удары, тела, шум
#   yard   дворы, общие и порознь, чужая лавка днём и ночью, поимка
#   again  халат и земля разом, гость ушёл и вернулся: всё взятое и уроненное на месте
#   den    общий сундук и покупки, кошелёк свой, зиндан и спасение     deep, halt, boss  подземелье: ярус, комнаты, привал, дэв, голем
#   cart   вагонетка: друг садится и правит, вдвоём в одной, сняли рельсы, хозяин в городе, обрыв на ходу
#   show   движения друга, еда и вещи в его руках
#   fight  бой друга: серии, супер-удары, выстрелы, пинок, боль
#   peace  мирное: еда за столом, скандал с людьми, копьё, баня
#   coins  горсть монет: толпа друга и стража в ней
#   hall   один босс на двоих: шаги, отметки, люди, удары гостя, победа, ведущий ушёл
#   under  ход под городом: друг едет мимо в вагонетке, решётка открывается и второму
#   ways   все остальные ходы: друг дёрнул рычаг, второй на улице, в логове, в другом ходе; потом едет следом. back то же наоборот
#   rope   канаты: друг наверху, стража лезет за ним, пинок и обрубленный канат
#   hook   крюк: друг бросает, лезет на крышу и прыгает, гость видит верёвку и высоту
#   chill  друг простыл: гость видит капли, движение чиха и слышит его; стража у обоих одна
#   oils   смазки: друг мажет клинок, страж у хозяина вязнет, травится и горит
#   ferma  обустройство огорода: видно обоим, в чужом нельзя; чай и посуда гостя видны хозяину
#   bad    вход по адресу и стража через плохой провод     cut, gone  у друга или у хозяина выключили компьютер
# Запуск: bash tools/net_check.sh ПУТЬ_К_GODOT [часть...]    Успех: «NET_CHECK ok».
cd "$(dirname "$0")/.."
G="$1"; shift
PARTS="${*:-meet show fight peace coins things men den cart yard again deep halt boss hall under ways back rope hook chill oils ferma trees bad cut gone}"
T=$(mktemp -d); port=${NET_PORT:-27460}; ok=1
pair() {
  local p=$1 n=$2 d="$T/$1"
  mkdir -p "$d/a" "$d/b" "$d/c"
  XDG_DATA_HOME="$d/a" timeout 200 "$G" --headless --path . -s res://tools/net_test.gd -- --role=host --part=$p --port=$n >"$d/host.log" 2>&1 &
  XDG_DATA_HOME="$d/b" timeout 200 "$G" --headless --path . -s res://tools/net_test.gd -- --role=guest --part=$p --port=$n >"$d/guest.log" 2>&1 &
  if [ "$p" = bad ]; then
    timeout 200 "$G" --headless --path . -s res://tools/net_test.gd -- --role=wire --port=$n >"$d/wire.log" 2>&1 &
  fi
  if [ "$p" = meet ]; then      # гость ушёл: очередь вредителя
    for k in $(seq 190); do grep -q "NET_ALONE\|NET_RESULT" "$d/host.log" && break; sleep 1; done
    XDG_DATA_HOME="$d/c" timeout 60 "$G" --headless --path . -s res://tools/net_test.gd -- --role=junk --port=$n >"$d/junk.log" 2>&1
  fi
  wait
}
# не больше пары на два ядра: копии живут в настоящем времени
for p in $PARTS; do
  while [ "$(jobs -rp | wc -l)" -ge "$(( ($(nproc) + 1) / 2 ))" ]; do wait -n; done
  port=$((port + 10)); pair $p $port &
done
wait
for p in $PARTS; do
  d="$T/$p"
  cat "$d"/*.log | grep -E "^NET|ПЛОХО|SCRIPT ERROR|Parse Error|^JUNK"
  grep -q "NET_RESULT host true" "$d/host.log" && grep -q "NET_RESULT guest true" "$d/guest.log" || { echo "NET $p ПЛОХО"; ok=0; }
  grep -qE "SCRIPT ERROR|Parse Error" "$d"/*.log && { echo "NET ПЛОХО $p: ошибка в скрипте"; ok=0; }
  # одинаковые вещи и стража в двух городах
  [ "$(grep -h ^NET_SET "$d/host.log" | cut -d' ' -f3-)" = "$(grep -h ^NET_SET "$d/guest.log" | cut -d' ' -f3-)" ] || { echo "NET ПЛОХО $p: города разные"; ok=0; }
done
# где хозяин видит себя, там его должен видеть гость, и наоборот (не дальше 2 точек)
if [ -d "$T/meet" ]; then
  awk '/^NET_AT/ {k=$2; a[k]=$5; b[k]=$6; c[k]=$8; d[k]=$9} function far(x,y){return x-y>2||y-x>2}
    END {exit (a["host"]==""||a["guest"]==""||far(a["host"],c["guest"])||far(b["host"],d["guest"])||far(a["guest"],c["host"])||far(b["guest"],d["host"]))}' "$T/meet/host.log" "$T/meet/guest.log" || { echo "NET ПЛОХО места не совпали"; ok=0; }
fi
[ "$ok" = 1 ] && echo "NET_CHECK ok" || echo "NET_CHECK ПЛОХО"
rm -rf "$T"
[ "$ok" = 1 ]
