#!/usr/bin/env bash
# Проверка игры в облаке или на Linux: скачивает Godot 4.8 и гонит автотесты без окна.
# Запуск из папки проекта:  bash check.sh
# Успех: в конце "ВСЁ ОК" и код выхода 0.
set -u
cd "$(dirname "$0")"
GODOT_DIR="${GODOT_DIR:-$HOME/godot48}"
GODOT="$GODOT_DIR/Godot_v4.8-stable_linux.x86_64"
if [ ! -x "$GODOT" ]; then
  mkdir -p "$GODOT_DIR"
  curl -L -o "$GODOT_DIR/godot.zip" "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip"
  (cd "$GODOT_DIR" && unzip -o -q godot.zip)
  chmod +x "$GODOT"
fi

# первый запуск: Godot строит кэш ресурсов
"$GODOT" --headless --path . --import >/dev/null 2>&1

fail=0

out=$(timeout 150 "$GODOT" --headless --fixed-fps 60 --path . -- --autotest 2>&1)
echo "$out" | grep -E "AUTOTEST_RESULT|SCRIPT ERROR|Parse Error" || true
echo "$out" | grep -q "AUTOTEST_RESULT mode=win" || { echo "ПЛОХО: бот не прошёл уровень"; fail=1; }
echo "$out" | grep -q "AUTOTEST_RESULT mode=win .*district=registan" || { echo "ПЛОХО: бот не дошёл до конца Регистана"; fail=1; }
echo "$out" | grep -qE "SCRIPT ERROR|Parse Error" && { echo "ПЛОХО: ошибки в скриптах"; fail=1; }

out=$(timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn 2>&1)
echo "$out" | grep -E "^SCN |SCRIPT ERROR|Parse Error" || true
echo "$out" | grep -qE "SCRIPT ERROR|Parse Error" && { echo "ПЛОХО: ошибки в скриптах"; fail=1; }
echo "$out" | grep -q "SCN 2 backstab dead=true" || { echo "ПЛОХО: удар в спину не работает"; fail=1; }
echo "$out" | grep -q "SCN 6 .*max_step=[0-4]\.[0-9] flips=0 " || { echo "ПЛОХО: рывки у лавок"; fail=1; }
echo "$out" | grep -q "SCN 7 screen_x uneven dt: max_abs_step=[01]\.0" || { echo "ПЛОХО: дрожание картинки"; fail=1; }
echo "$out" | grep -q "SCN 8 bank .*ok=true" || { echo "ПЛОХО: добыча не сдаётся в логово"; fail=1; }
echo "$out" | grep -q "SCN 8 buy .*ok=true" || { echo "ПЛОХО: улучшения не покупаются или не работают"; fail=1; }
echo "$out" | grep -q "SCN 8 save .*ok=true" || { echo "ПЛОХО: прогресс не сохраняется"; fail=1; }
echo "$out" | grep -q "SCN 9 transit .*ok=true" || { echo "ПЛОХО: ворота Базара не ведут в Регистан"; fail=1; }
echo "$out" | grep -q "SCN 9 lantern .*ok=true" || { echo "ПЛОХО: фонарь дозорного не светит"; fail=1; }
echo "$out" | grep -q "SCN 9 registan_win .*ok=true" || { echo "ПЛОХО: победа с астролябией не засчитывается"; fail=1; }
echo "$out" | grep -q "SCN 9 registan_hatch .*ok=true" || { echo "ПЛОХО: люк Регистана не сдаёт добычу"; fail=1; }
echo "$out" | grep -q "SCN 10 day .*ok=true" || { echo "ПЛОХО: днём нет ярмарки (торговцы, прохожие, свет, кошелёк) или ночью торговцев не меньше"; fail=1; }
echo "$out" | grep -q "SCN 10 trade .*ok=true" || { echo "ПЛОХО: торговля или торг не работают"; fail=1; }
echo "$out" | grep -q "SCN 10 steal .*ok=true" || { echo "ПЛОХО: кража с прилавка, пока торговец отвернулся, не работает"; fail=1; }
echo "$out" | grep -q "SCN 10 caught .*ok=true" || { echo "ПЛОХО: торговец не замечает кражу или стража не бежит"; fail=1; }
echo "$out" | grep -q "SCN 10 grab .*ok=true" || { echo "ПЛОХО: торговец без стражи не отнимает товар"; fail=1; }
echo "$out" | grep -q "SCN 10 guard .*ok=true" || { echo "ПЛОХО: днём стража хватает прохожего или не видит кражу"; fail=1; }

echo "$out" | grep -q "SCN 11 barrel .*ok=true" || { echo "ПЛОХО: бочка не прячет вора от стражи или вор не вылезает сам, когда затекли ноги"; fail=1; }
echo "$out" | grep -q "SCN 11 fountain .*ok=true" || { echo "ПЛОХО: в фонтан не нырнуть, или воздух не кончается, или кашля не слышно"; fail=1; }
echo "$out" | grep -q "SCN 11 crowd .*ok=true" || { echo "ПЛОХО: днём толпа не прячет вора, удар не выдаёт или ночью толпа работает"; fail=1; }
echo "$out" | grep -q "SCN 11 sell .*ok=true" || { echo "ПЛОХО: продажа краденого, клеймо или оправдания не работают"; fail=1; }
echo "$out" | grep -q "SCN 11 blade .*ok=true" || { echo "ПЛОХО: клинок с вязью, чары, свиток-ключ или писец не работают"; fail=1; }
echo "$out" | grep -q "SCN 12 hunger .*ok=true" || { echo "ПЛОХО: голод не работает (слабость, обморок, тошнота, плов в логове, сохранение)"; fail=1; }
echo "$out" | grep -q "SCN 13 clock .*ok=true" || { echo "ПЛОХО: живые сутки или кровать в логове не работают"; fail=1; }
echo "$out" | grep -q "SCN 14 home .*ok=true" || { echo "ПЛОХО: дом в логове (комнаты, мебель и её польза) не работает"; fail=1; }
echo "$out" | grep -q "SCN 15 clothes .*ok=true" || { echo "ПЛОХО: одежда не работает (чапан, тюбетейка, форма стражника)"; fail=1; }
echo "$out" | grep -q "SCN 16 jail .*ok=true" || { echo "ПЛОХО: тайник под полом, обыск или зиндан не работают"; fail=1; }
echo "$out" | grep -q "SCN 17 garden .*ok=true" || { echo "ПЛОХО: огород не работает (полив, урожай, гниль, запасы)"; fail=1; }
echo "$out" | grep -q "SCN 18 pen .*ok=true" || { echo "ПЛОХО: загон не работает (кража животного, приметы, обыск, продажа)"; fail=1; }
echo "$out" | grep -q "SCN 19 mahalla .*ok=true" || { echo "ПЛОХО: махалля не работает (поле, арык, ворота гузара)"; fail=1; }
echo "$out" | grep -q "SCN 20 bosses .*ok=true" || { echo "ПЛОХО: боссы не работают (меняла, начальник стражи)"; fail=1; }
echo "$out" | grep -q "SCN 21 tree .*ok=true" || { echo "ПЛОХО: тутовник не работает (залезть, спрятаться, сорваться)"; fail=1; }
echo "$out" | grep -q "SCN 22 sound .*ok=true" || { echo "ПЛОХО: звук или эффекты не работают"; fail=1; }
echo "$out" | grep -q "SCN 23 balance .*ok=true" || { echo "ПЛОХО: баланс животных (люк, возврат, переход)"; fail=1; }
echo "$out" | grep -q "SCN 24 reach .*ok=true" || { echo "ПЛОХО: до какой-то добычи или ворот не дойти"; fail=1; }
echo "$out" | grep -q "SCN 25 fuzz .*ok=true" || { echo "ПЛОХО: случайная игра не дошла до конца"; fail=1; }
echo "$out" | grep -q "SCN 26 story .*ok=true" || { echo "ПЛОХО: сюжет не работает (имя, сцены, письма, выбор, Карим)"; fail=1; }
echo "$out" | grep -q "SCN 27 difficulty .*ok=true" || { echo "ПЛОХО: сложности не работают"; fail=1; }
echo "$out" | grep -q "SCN 28 combat .*ok=true" || { echo "ПЛОХО: бой (праща, сабля, тихие убийства, тела)"; fail=1; }
echo "$out" | grep -q "SCN 29 jitter .*ok=true" || { echo "ПЛОХО: что-то дёргается (стороны спрайтов, животные)"; fail=1; }
echo "$out" | grep -q "SCN 30 shahizinda .*ok=true" || { echo "ПЛОХО: Шахи-Зинда (открытие, люди, ловушки)"; fail=1; }
echo "$out" | grep -q "SCN 31 palace .*ok=true" || { echo "ПЛОХО: дворец и концовки"; fail=1; }
echo "$out" | grep -q "SCN 32 guards .*ok=true" || { echo "ПЛОХО: пёс, щитоносец, пинок"; fail=1; }
echo "$out" | grep -q "SCN 33 music .*ok=true" || { echo "ПЛОХО: музыка"; fail=1; }
echo "$out" | grep -q "SCN 34 coop .*ok=true" || { echo "ПЛОХО: кооп"; fail=1; }

[ "$fail" = 0 ] && echo "ВСЁ ОК" || echo "ЕСТЬ ОШИБКИ"
exit $fail
