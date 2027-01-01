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

# одновременно не больше проверок, чем ядер: иначе они мешают друг другу и не успевают
slot() { while [ "$(jobs -rp | wc -l)" -ge "$(nproc)" ]; do wait -n; done; }

# бот, проверка механик и проверка города идут одновременно, у каждого своя папка сохранений
TMP=$(mktemp -d)
mkdir -p "$TMP/bot" "$TMP/scn" "$TMP/city" "$TMP/kok"
slot; XDG_DATA_HOME="$TMP/bot" timeout 150 "$GODOT" --headless --fixed-fps 60 --path . -- --autotest >"$TMP/bot.log" 2>&1 &
slot; XDG_DATA_HOME="$TMP/scn" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn >"$TMP/scn.log" 2>&1 &
slot; XDG_DATA_HOME="$TMP/city" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=city_test >"$TMP/city.log" 2>&1 &
slot; XDG_DATA_HOME="$TMP/kok" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=koksaray_test >"$TMP/kok.log" 2>&1 &
mkdir -p "$TMP/smithy"
slot; XDG_DATA_HOME="$TMP/smithy" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=smithy_test >"$TMP/smithy.log" 2>&1 &
mkdir -p "$TMP/runes"
slot; XDG_DATA_HOME="$TMP/runes" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=runes_test >"$TMP/runes.log" 2>&1 &
mkdir -p "$TMP/pets"
slot; XDG_DATA_HOME="$TMP/pets" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=pets_test >"$TMP/pets.log" 2>&1 &
mkdir -p "$TMP/hero3d"
slot; XDG_DATA_HOME="$TMP/hero3d" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=hero3d_test >"$TMP/hero3d.log" 2>&1 &
mkdir -p "$TMP/deep"
slot; XDG_DATA_HOME="$TMP/deep" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=deep_test >"$TMP/deep.log" 2>&1 &
slot; XDG_DATA_HOME="$TMP/mend" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=mend_test >"$TMP/mend.log" 2>&1 &
slot; XDG_DATA_HOME="$TMP/bag" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=bag_test >"$TMP/bag.log" 2>&1 &
slot; XDG_DATA_HOME="$TMP/gorge" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=gorge_test >"$TMP/gorge.log" 2>&1 &
mkdir -p "$TMP/jinn"
slot; XDG_DATA_HOME="$TMP/jinn" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=jinn_test >"$TMP/jinn.log" 2>&1 &
mkdir -p "$TMP/strangers"
slot; XDG_DATA_HOME="$TMP/strangers" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=strangers_test >"$TMP/strangers.log" 2>&1 &
mkdir -p "$TMP/leaps" "$TMP/brand" "$TMP/walls" "$TMP/parkour"
slot; XDG_DATA_HOME="$TMP/leaps" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=leaps_test >"$TMP/leaps.log" 2>&1 &
slot; XDG_DATA_HOME="$TMP/walls" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=walls_test >"$TMP/walls.log" 2>&1 &
slot; XDG_DATA_HOME="$TMP/parkour" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=parkour_test >"$TMP/parkour.log" 2>&1 &
slot; XDG_DATA_HOME="$TMP/brand" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=brand_test >"$TMP/brand.log" 2>&1 &
mkdir -p "$TMP/bounty" "$TMP/convoy" "$TMP/museum"
slot; XDG_DATA_HOME="$TMP/bounty" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --district=city --only=bounty_test >"$TMP/bounty.log" 2>&1 &
slot; XDG_DATA_HOME="$TMP/convoy" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --district=city --only=convoy_test >"$TMP/convoy.log" 2>&1 &
slot; XDG_DATA_HOME="$TMP/museum" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=museum_test >"$TMP/museum.log" 2>&1 &
mkdir -p "$TMP/dress"
mkdir -p "$TMP/oldsave" "$TMP/zoo" "$TMP/zinda" "$TMP/kitob" "$TMP/mozaika" "$TMP/gilam" "$TMP/mahalla" "$TMP/kishlak" "$TMP/karvon" "$TMP/kuznya" "$TMP/copper" "$TMP/chill" "$TMP/grapple" "$TMP/lavka" "$TMP/nigora" "$TMP/knight" "$TMP/ajdaha" "$TMP/dev" "$TMP/tale" "$TMP/weight" "$TMP/belt" "$TMP/shard" "$TMP/water" "$TMP/bone" "$TMP/tightrope" "$TMP/barrack" "$TMP/rings" "$TMP/moon" "$TMP/tray" "$TMP/lamps" "$TMP/stage" "$TMP/under" "$TMP/nab" "$TMP/chores" "$TMP/rails" "$TMP/foundry" "$TMP/smelt" "$TMP/hoard" "$TMP/depot" "$TMP/gears" "$TMP/winter" "$TMP/trifles" "$TMP/lair" "$TMP/travel" "$TMP/stacks" "$TMP/tiers" "$TMP/strip" "$TMP/pouch" "$TMP/cosy" "$TMP/newarms" "$TMP/sentry" "$TMP/stall" "$TMP/furnish" "$TMP/skills" "$TMP/spent" "$TMP/steed" "$TMP/mourn" "$TMP/acro" "$TMP/hides" "$TMP/korvon" "$TMP/herd" "$TMP/garden" "$TMP/orchard" "$TMP/depths" "$TMP/doves" "$TMP/hush" "$TMP/prank" "$TMP/taken" "$TMP/coffer" "$TMP/guests" "$TMP/plates" "$TMP/small" "$TMP/siab" "$TMP/qa116" "$TMP/power" "$TMP/purse" "$TMP/haul" "$TMP/bulk" "$TMP/relight" "$TMP/stamp" "$TMP/sneaks" "$TMP/road" "$TMP/supply" "$TMP/kin" "$TMP/bench" "$TMP/estate" "$TMP/crew" "$TMP/talents" "$TMP/burrow" "$TMP/deep_map" "$TMP/goals" "$TMP/lines" "$TMP/ward" "$TMP/hints" "$TMP/stroll" "$TMP/witness" "$TMP/band" "$TMP/fest" "$TMP/dwellers" "$TMP/foes" "$TMP/forge" "$TMP/yard" "$TMP/works" "$TMP/guild" "$TMP/vaults" "$TMP/bosses" "$TMP/suits" "$TMP/plain" "$TMP/robe" "$TMP/ropes" "$TMP/tents" "$TMP/tips" "$TMP/sochki" "$TMP/price" "$TMP/needs" "$TMP/dishes" "$TMP/bath" "$TMP/meals" "$TMP/scandal" "$TMP/javelin" "$TMP/sofra" "$TMP/arms" "$TMP/stead" "$TMP/land" "$TMP/made" "$TMP/svoe" "$TMP/relics" "$TMP/feet" "$TMP/sleep" "$TMP/skies" "$TMP/nest" "$TMP/oils" "$TMP/turns" "$TMP/lounge" "$TMP/hub" "$TMP/moves" "$TMP/tableware" "$TMP/farm" "$TMP/ferma" "$TMP/packed" "$TMP/glide" "$TMP/chapter" "$TMP/guides" "$TMP/cart" "$TMP/unlock" "$TMP/pointer" "$TMP/boss_crew" "$TMP/gear_path" "$TMP/lair_school"
for one in ost oldsave zoo zinda kitob mozaika gilam mahalla kishlak karvon kuznya copper chill grapple lavka nigora knight ajdaha dev tale weight belt shard water bone tightrope barrack rings moon tray lamps stage stamp relight bulk haul purse under nab chores rails foundry smelt depot hoard gears winter trifles lair travel stacks tiers strip pouch cosy newarms sentry stall furnish skills spent steed mourn acro hides korvon herd garden orchard depths doves hush prank taken coffer guests plates small siab qa116 power sneaks road supply kin bench estate crew talents burrow deep_map goals lines ward hints stroll witness band fest dwellers foes forge yard works guild vaults bosses suits plain needs dishes bath meals scandal javelin sofra arms stead land robe price sochki ropes tents tips made svoe relics feet sleep skies nest oils turns lounge hub moves tableware farm ferma packed glide chapter guides cart unlock pointer boss_crew gear_path lair_school; do
  slot; XDG_DATA_HOME="$TMP/$one" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --district=city --only=${one}_test >"$TMP/$one.log" 2>&1 &
done
# сеть ходов под городом: каждый ход целиком, по кускам, чтобы не ждать один длинный
WAYS="observatory,slums caravan,village rich,koksaray palace,net"
for w in $WAYS; do
  mkdir -p "$TMP/ways_$w"
  slot; XDG_DATA_HOME="$TMP/ways_$w" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --district=city --only=ways_test --way=$w >"$TMP/ways_$w.log" 2>&1 &
done
slot; XDG_DATA_HOME="$TMP/dress" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=dress_test >"$TMP/dress.log" 2>&1 &
mkdir -p "$TMP/torch"
slot; XDG_DATA_HOME="$TMP/torch" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=torch_test >"$TMP/torch.log" 2>&1 &
mkdir -p "$TMP/fool"
slot; XDG_DATA_HOME="$TMP/fool" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=fool_test >"$TMP/fool.log" 2>&1 &
mkdir -p "$TMP/props"
slot; XDG_DATA_HOME="$TMP/props" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=props_test >"$TMP/props.log" 2>&1 &
mkdir -p "$TMP/fx"
slot; XDG_DATA_HOME="$TMP/fx" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=fx_test >"$TMP/fx.log" 2>&1 &
mkdir -p "$TMP/sound"
slot; XDG_DATA_HOME="$TMP/sound" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=sound_test >"$TMP/sound.log" 2>&1 &
mkdir -p "$TMP/golem"
slot; XDG_DATA_HOME="$TMP/golem" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=golem_test >"$TMP/golem.log" 2>&1 &
mkdir -p "$TMP/ride"
slot; XDG_DATA_HOME="$TMP/ride" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=ride_test >"$TMP/ride.log" 2>&1 &
for part in doors life; do
  mkdir -p "$TMP/h_$part"
  slot; XDG_DATA_HOME="$TMP/h_$part" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=houses_test --part=$part >"$TMP/h_$part.log" 2>&1 &
done
NIGHT="places clock tricks friend lost fuzz home truce"
for pl in $NIGHT; do
  mkdir -p "$TMP/n_$pl"
  slot; XDG_DATA_HOME="$TMP/n_$pl" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=night_test --place=$pl >"$TMP/n_$pl.log" 2>&1 &
done
PLACES="gur bibi observatory craft rich slums village oldgrave bazaar"
for pl in $PLACES; do
  mkdir -p "$TMP/p_$pl"
  slot; XDG_DATA_HOME="$TMP/p_$pl" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -- --scn --only=places_test --place=$pl >"$TMP/p_$pl.log" 2>&1 &
done
# настоящая игра клавишами: чистое сохранение, меню, пролог, уроки, логово, выход в город
mkdir -p "$TMP/keys"
slot; XDG_DATA_HOME="$TMP/keys" timeout 200 "$GODOT" --headless --fixed-fps 60 --path . -s res://tools/keys_test.gd >"$TMP/keys.log" 2>&1 &
# нажатие в окне жителя не становится ударом
mkdir -p "$TMP/click"
slot; XDG_DATA_HOME="$TMP/click" timeout 200 "$GODOT" --headless --fixed-fps 60 --path . -s res://tools/click_test.gd >"$TMP/click.log" 2>&1 &
# меню клавишами и мышью: настройки действуют и помнятся, новая игра поверх старой, выход посреди дела
mkdir -p "$TMP/menu"
slot; XDG_DATA_HOME="$TMP/menu" timeout 300 "$GODOT" --headless --fixed-fps 60 --path . -s res://tools/menu_test.gd >"$TMP/menu.log" 2>&1 &
# вещи и сохранение не теряются (находки QA 23.12)
mkdir -p "$TMP/qa"
slot; XDG_DATA_HOME="$TMP/qa" timeout 200 "$GODOT" --headless --fixed-fps 60 --path . -s res://tools/qa_test.gd >"$TMP/qa.log" 2>&1 &
wait
# две копии по сети живут в настоящем времени: им нужна свободная машина, поэтому после остальных
bash tools/net_check.sh "$GODOT" >"$TMP/net.log" 2>&1 || true
grep -E "^NET_|ПЛОХО|SCRIPT ERROR|Parse Error" "$TMP/net.log" || true
grep -q "^NET_CHECK ok" "$TMP/net.log" || { echo "ПЛОХО: игра с другом по сети"; fail=1; }

grep -E "^QA .*ПЛОХО|^QA_RESULT" "$TMP/qa.log" || true
grep -q "^QA_RESULT true" "$TMP/qa.log" || { echo "ПЛОХО: проверки по QA-отчёту"; fail=1; }

grep -E "^KEYS_RESULT|SCRIPT ERROR|Parse Error" "$TMP/keys.log" || true
grep -q "^KEYS_RESULT true" "$TMP/keys.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$TMP/keys.log" || { echo "ПЛОХО: новая игра с клавиатуры (меню, пролог, уроки, логово, город)"; fail=1; }
# проверка нарочно портит сохранение: чтение обрывается на этой строке, так и задумано
sed -i "/Nonexistent 'int' constructor/d" "$TMP/menu.log"
grep -E "^MENU_RESULT|SCRIPT ERROR|Parse Error" "$TMP/menu.log" || true
grep -q "^MENU_RESULT true" "$TMP/menu.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$TMP/menu.log" || { echo "ПЛОХО: меню (настройки, новая игра поверх старой, выход посреди вылазки, погони и обыска)"; fail=1; }
grep -E "^CLICK_RESULT|SCRIPT ERROR|Parse Error" "$TMP/click.log" || true
grep -q "^CLICK_RESULT true" "$TMP/click.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$TMP/click.log" || { echo "ПЛОХО: клик по окну жителя бьёт его"; fail=1; }
out=$(cat "$TMP/smithy.log")
echo "$out" | grep -E "^ONLY |SCRIPT ERROR|Parse Error" || true
echo "$out" | grep -qE "SCRIPT ERROR|Parse Error" && fail=1
grep -q "ONLY smithy ok=true" <<< "$out" || { echo "ПЛОХО: кузница в логове"; fail=1; }

out=$(cat "$TMP/leaps.log" "$TMP/brand.log" "$TMP/walls.log" "$TMP/parkour.log")
grep "ONLY" <<< "$out"
grep -q "ONLY leaps ok=true" <<< "$out" || { echo "ПЛОХО: рывок, сальто, прыжок от стены или шаг вора"; fail=1; }
grep -q "ONLY walls ok=true" <<< "$out" || { echo "ПЛОХО: бег по стене"; fail=1; }
grep -q "ONLY parkour ok=true" <<< "$out" || { echo "ПЛОХО: комнаты с провалом"; fail=1; }
grep -q "ONLY brand ok=true" <<< "$out" || { echo "ПЛОХО: факел в руке или темнота в подземелье"; fail=1; }

out=$(cat "$TMP/torch.log")
echo "$out" | grep -E "^ONLY |TORCH|SCRIPT ERROR|Parse Error" || true
echo "$out" | grep -qE "SCRIPT ERROR|Parse Error" && fail=1
grep -q "ONLY torch ok=true" <<< "$out" || { echo "ПЛОХО: факел на двери или окне, либо палитры мест"; fail=1; }

out=$(cat "$TMP/runes.log")
echo "$out" | grep -E "^ONLY |SCRIPT ERROR|Parse Error" || true
echo "$out" | grep -qE "SCRIPT ERROR|Parse Error" && fail=1
grep -q "ONLY runes ok=true" <<< "$out" || { echo "ПЛОХО: руны"; fail=1; }

out=$(cat "$TMP/pets.log")
echo "$out" | grep -E "^ONLY |SCRIPT ERROR|Parse Error" || true
echo "$out" | grep -qE "SCRIPT ERROR|Parse Error" && fail=1
grep -q "ONLY pets ok=true" <<< "$out" || { echo "ПЛОХО: питомцы"; fail=1; }
out=$(cat "$TMP/hero3d.log")
echo "$out" | grep -E "^ONLY |SCRIPT ERROR|Parse Error" || true
echo "$out" | grep -qE "SCRIPT ERROR|Parse Error" && fail=1
grep -q "ONLY hero3d ok=true" <<< "$out" || { echo "ПЛОХО: вор из Blender"; fail=1; }

out=$(cat "$TMP/bag.log")
grep -q "ONLY bag ok=true" <<< "$out" || { echo "ПЛОХО: сумка"; echo "$out" | tail -5; fail=1; }
out=$(cat "$TMP/gorge.log")
grep -q "ONLY gorge ok=true" <<< "$out" || { echo "ПЛОХО: ущелье дэва"; echo "$out" | tail -5; fail=1; }
out=$(cat "$TMP/mend.log")
grep -q "ONLY mend ok=true" <<< "$out" || { echo "ПЛОХО: починки"; echo "$out" | tail -5; fail=1; }
out=$(cat "$TMP/deep.log")
echo "$out" | grep -E "^ONLY |SCRIPT ERROR|Parse Error" || true
echo "$out" | grep -qE "SCRIPT ERROR|Parse Error" && fail=1
grep -q "ONLY deep ok=true" <<< "$out" || { echo "ПЛОХО: подземелье"; fail=1; }

out=$(cat "$TMP/jinn.log")
echo "$out" | grep -E "^ONLY |SCRIPT ERROR|Parse Error" || true
echo "$out" | grep -qE "SCRIPT ERROR|Parse Error" && fail=1
grep -q "ONLY jinn ok=true" <<< "$out" || { echo "ПЛОХО: джинны и загадки"; fail=1; }

out=$(cat "$TMP/strangers.log")
echo "$out" | grep -E "^ONLY |SCRIPT ERROR|Parse Error" || true
echo "$out" | grep -qE "SCRIPT ERROR|Parse Error" && fail=1
grep -q "ONLY strangers ok=true" <<< "$out" || { echo "ПЛОХО: люди с улицы"; fail=1; }

out=$(cat "$TMP/fool.log")
echo "$out" | grep -E "^ONLY |SCRIPT ERROR|Parse Error" || true
echo "$out" | grep -qE "SCRIPT ERROR|Parse Error" && fail=1
grep -q "ONLY fool ok=true" <<< "$out" || { echo "ПЛОХО: обмануть дэва (вино, яма, стравить со стражей)"; fail=1; }
grep -E "^ONLY |SCRIPT ERROR|Parse Error" "$TMP/props.log" || true
grep -q "ONLY props ok=true" "$TMP/props.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$TMP/props.log" || { echo "ПЛОХО: предметы из Blender"; fail=1; }
grep -E "^ONLY |SCRIPT ERROR|Parse Error" "$TMP/fx.log" || true
grep -q "ONLY fx ok=true" "$TMP/fx.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$TMP/fx.log" || { echo "ПЛОХО: прыжок дэва и эффекты боя"; fail=1; }
grep -E "^ONLY |SCRIPT ERROR|Parse Error" "$TMP/ride.log" || true
grep -q "ONLY ride ok=true" "$TMP/ride.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$TMP/ride.log" || { echo "ПЛОХО: езда на големе (влезть, удержаться, вести, спрыгнуть)"; fail=1; }
grep -E "^ONLY |SCRIPT ERROR|Parse Error" "$TMP/sound.log" || true
grep -q "ONLY sound ok=true" "$TMP/sound.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$TMP/sound.log" || { echo "ПЛОХО: звуки (имя без файла, шаги стражи, замах дэва, стороны)"; fail=1; }
grep -E "^ONLY |SCRIPT ERROR|Parse Error" "$TMP/golem.log" || true
grep -q "ONLY golem ok=true" "$TMP/golem.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$TMP/golem.log" || { echo "ПЛОХО: кирпичный голем (сон, удар, кирпич в спине)"; fail=1; }
for one in "oldsave сохранение прошлой сборки открывается и ничего не теряет" "zoo другие звери в комнате животных: место, польза, верхом, дикие" "zinda побочка: мальчик и пчак" "kitob побочка: книга смотрителя" "mozaika побочка: узор мастера" "gilam побочка: мамин ковёр" "mahalla побочка: семья домой" "kishlak побочка: кишлак, заслонки" "karvon побочка: караван Сардора" "kuznya побочка: крюк у кузнеца" "copper медь: ковка, приёмы, инструменты" "chill промок, простыл, чихает" "grapple крюк: бросок, качание, крыши" "lavka побочка: своя лавка" "nigora Нигора: хвост, нити, копии, сердце" "knight Рыцарь: щит, спина, цепь" "ajdaha Аждаха: приёмы, верхом по спине, хватка" "dev Дэв и Марид: новые удары и ярость" "tale сюжетные сценки включаются сами" "weight Базар: подмена гири" "belt Базар: ключ на поясе" "shard Базар: Дом менялы и кусок скрижали" "water Трущобы: водонос подслушивает" "bone Трущобы: пёс и сторожа" "tightrope Регистан: канаты и толпа" "barrack Регистан: спящая стража" "rings Обсерватория: звёздные круги" "moon Обсерватория: зеркала и лунный луч" "tray Дворец: поднос на пиру" "lamps Дворец: ночные светильники" "under ходы под городом: комнаты, рычаги, вагонетка, карта, награды" "nab кража ламп, полок и посуды" "chores помощники: поливалка, точило, мельница, кормушка, подъёмник, сигналка" "rails рельсы, вагонетка, лебёдка, большой казан и мешалка" "foundry железный двор: толчея, чан, вентилятор, печь, паровая машина" "smelt руда и плавка: жила, лоток, горн, уголь, медь" "depot автосклад: загрузчик, сортировщик, выгрузчик" "hoard вещи логова только из крафта и кражи" "gears механизмы: валы, пила, бур, ток, котёл" "winter зима: холод, порча еды, ледник, торг" "lair логово: большой сундук, перестановка, верстак, ванная, рост комнат" "trifles еда лечит, кошка, атака и прочность, броня с наковальни" "plates окна-плашки: ответы помещаются, стрелки и картинки" "travel выход из логова, своё оружие на прилавке, земля и стройка за монеты, сокол" "stacks стопки, места, еда сама, закалка, уклон боссов" "tiers отмычки, дерево, камень и железо" "strip сундуки не в воде, привал реже, один значок, кузнец и оружие в руке" "pouch всё поднятое в сумке и сундук логова" "cosy мебель под рукой и своя комната мышью" "newarms новое оружие" "sentry стража с разным оружием и зрение толпы" "stall своя лавка: лоток и продажа только в ней" "furnish мебель, ковры, перестановка и комнаты логова" "skills древо навыков, опыт и уровни" "spent украденное не вырастает до утра" "steed верхом, звери у входа в лаз и подсказка что дальше" "mourn убитый торговец, траур и родня" "acro перекладина, столб и прыжки от стены к стене" "hides батут из натянутой кожи" "korvon караван на улицах" "herd скотный двор и живность в городе" "garden огород, семена, полив, кухня" "orchard плодовые деревья" "depths глубины, привал и навыки" "doves голубятня" "hush тихие убийства и тела" "prank смешные убийства" "taken одежда с тел" "coffer сундук и прилавок" "guests покупатели, богачи и воры в лавке, спрос и продажа всего" "small ласка, спуск по верёвке и указатели" "siab ущелье Сиаб и рыбалка" "qa116 баги отчёта из 116 пунктов" "bench сетка верстака и казана" "estate готовые постройки участка" "crew люди лавки" "talents очки талантов" "burrow логово-база: копать и строить" "deep_map карта подземелья" "kin важные люди города" "supply добыча и огород" "road места по сюжету" "sneaks пир у бека и сад дворца" "power страница Сила" "purse кошелёк на выход и монеты дома" "relight светильник гаснет без заминки" "stamp людная площадь без тормозов" "bulk большие стопки в горне, на верстаке и в казане" "haul из дома в свою лавку и на прилавок" "goals цели и добыча подземелья" "lines канаты над провалом, поворот и указатели" "ward блок и бег по стене" "hints подсказки у сундуков" "stroll прогулки стражи и жителей" "witness свидетели и стража" "ropes канаты между крышами" "tents навесы лавок" "tips советы в городе" "bounty награда за голову и плакаты" "robe халат с бельевой верёвки" "price торг без лёгкой прибыли" "sochki горсть монет и толпа" "convoy караван между районами" "museum коллекция редкостей дома" "dress наряды по сюжету" "band музыка районов и чайхана" "fest праздники" "dwellers жители и гид" "foes слабые места, злая ночь и джинн" "forge питомцы, ковка, руны и потери при поимке" "yard свой двор, лавка, работник и разбой" "works материал, стройки, чужие дома, скупщик и платок" "guild гильдия, бой за кубок и побег по крышам" "vaults тайники с ловушками" "bosses пять боссов" "suits броня" "plain простая одежда" "needs голод, жажда и бурдюк" "dishes блюда с пользой" "bath чистота и баня" "meals еда в руках и с чужого стола" "scandal скандал из-за еды" "javelin бросок копья" "sofra еда на столике, а не на полу" "arms приёмы и супер-удары оружия" "stead хозяйство на своём участке" "land земля участка: куски, межа, поле, хауз, работник" "made качество ковки, железо в городе, первая сабля" "svoe своё оружие из частей" "feet кто идёт, тот шагает" "sleep спящие в домах лежат на постели" "turns разворот вещей" "lounge посиделки на диване" "hub окно на Tab с вкладками" "moves приёмы боя" "tableware посуда на столах, чай и уют" "farm огород: кетмень, кумган, сезоны, качество, пугало" "ferma обустройство огорода и хлева своими руками" "packed картинки в сборке для друга читаются без видеокарты" "glide обход угла: не встаёт намертво о вещи" "chapter первая глава: восемь заданий настоящими кнопками" "guides вторая глава и подсказки в окнах: щелчки по подсвеченному" "cart арба до цели и окошки после побочных" "unlock открытие оружия по шагам, уроки меди и закалки" "pointer стрелка-указатель: над целью и у края экрана" "boss_crew свита боссов, камни и перегрызенная праща" "gear_path к боссу только со своей экипировкой: мастера по городу" "lair_school урок в логове: стена, верстак, стройка, навык, руна"; do
  name=${one%% *}
  grep -E "^ONLY |SCRIPT ERROR|Parse Error" "$TMP/$name.log" || true
  grep -q "ONLY $name ok=true" "$TMP/$name.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$TMP/$name.log" || { echo "ПЛОХО: ${one#* }"; fail=1; }
done
for w in $WAYS; do
  grep -E "^ONLY |SCRIPT ERROR|Parse Error" "$TMP/ways_$w.log" || true
  grep -q "ONLY ways $w ok=true" "$TMP/ways_$w.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$TMP/ways_$w.log" || { echo "ПЛОХО: ходы под городом ($w)"; fail=1; }
done
for part in doors life; do
  grep -E "^ONLY |^HOUSES |SCRIPT ERROR|Parse Error" "$TMP/h_$part.log" || true
  grep -q "ONLY houses $part ok=true" "$TMP/h_$part.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$TMP/h_$part.log" || { echo "ПЛОХО: дома изнутри ($part)"; fail=1; }
done

for pl in $NIGHT; do
  grep -E "^ONLY |SCRIPT ERROR|Parse Error" "$TMP/n_$pl.log" || true
  grep -q "ONLY night $pl ok=true" "$TMP/n_$pl.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$TMP/n_$pl.log" || { echo "ПЛОХО: ночь дэва ($pl)"; fail=1; }
done

for pl in $PLACES; do
  grep -E "^ONLY |SCRIPT ERROR|Parse Error" "$TMP/p_$pl.log" || true
  grep -q "ONLY place $pl ok=true" "$TMP/p_$pl.log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$TMP/p_$pl.log" || { echo "ПЛОХО: своя фишка места $pl"; fail=1; }
done

out=$(cat "$TMP/bot.log")
echo "$out" | grep -E "AUTOTEST_RESULT|SCRIPT ERROR|Parse Error" || true
grep -q "AUTOTEST_RESULT mode=win" <<< "$out" || { echo "ПЛОХО: бот не прошёл уровень"; fail=1; }
grep -q "AUTOTEST_RESULT mode=win .*district=registan" <<< "$out" || { echo "ПЛОХО: бот не дошёл до конца Регистана"; fail=1; }
grep -qE "SCRIPT ERROR|Parse Error" <<< "$out" && { echo "ПЛОХО: ошибки в скриптах"; fail=1; }

out=$(cat "$TMP/city.log")
echo "$out" | grep -E "^ONLY |^CITY_FRAME|SCRIPT ERROR|Parse Error" || true
grep -qE "SCRIPT ERROR|Parse Error" <<< "$out" && { echo "ПЛОХО: ошибки в скриптах города"; fail=1; }
grep -q "ONLY city ok=true" <<< "$out" || { echo "ПЛОХО: город (дойти до всего, красть, донести домой, сутки, сюжет, разбойники)"; fail=1; }

out=$(cat "$TMP/kok.log")
echo "$out" | grep -E "^ONLY |SCRIPT ERROR|Parse Error" || true
grep -qE "SCRIPT ERROR|Parse Error" <<< "$out" && { echo "ПЛОХО: ошибки в скриптах Кок-Сарая"; fail=1; }
grep -q "ONLY koksaray ok=true" <<< "$out" || { echo "ПЛОХО: темница Кок-Сарая (ключи, камеры, помощь узников)"; fail=1; }
out=$(cat "$TMP/scn.log")
echo "$out" | grep -E "^SCN |SCRIPT ERROR|Parse Error" || true
grep -qE "SCRIPT ERROR|Parse Error" <<< "$out" && { echo "ПЛОХО: ошибки в скриптах"; fail=1; }
grep -q "SCN 2 backstab dead=true" <<< "$out" || { echo "ПЛОХО: удар в спину не работает"; fail=1; }
grep -q "SCN 6 .*max_step=[0-4]\.[0-9] flips=0 " <<< "$out" || { echo "ПЛОХО: рывки у лавок"; fail=1; }
grep -q "SCN 7 screen_x uneven dt: max_abs_step=[01]\.0" <<< "$out" || { echo "ПЛОХО: дрожание картинки"; fail=1; }
grep -q "SCN 8 bank .*ok=true" <<< "$out" || { echo "ПЛОХО: добыча не сдаётся в логово"; fail=1; }
grep -q "SCN 8 buy .*ok=true" <<< "$out" || { echo "ПЛОХО: улучшения не покупаются или не работают"; fail=1; }
grep -q "SCN 8 save .*ok=true" <<< "$out" || { echo "ПЛОХО: прогресс не сохраняется"; fail=1; }
grep -q "SCN 9 transit .*ok=true" <<< "$out" || { echo "ПЛОХО: ворота Базара не ведут в Регистан"; fail=1; }
grep -q "SCN 9 lantern .*ok=true" <<< "$out" || { echo "ПЛОХО: фонарь дозорного не светит"; fail=1; }
grep -q "SCN 9 registan_win .*ok=true" <<< "$out" || { echo "ПЛОХО: победа с астролябией не засчитывается"; fail=1; }
grep -q "SCN 9 registan_hatch .*ok=true" <<< "$out" || { echo "ПЛОХО: люк Регистана не сдаёт добычу"; fail=1; }
grep -q "SCN 10 day .*ok=true" <<< "$out" || { echo "ПЛОХО: днём нет ярмарки (торговцы, прохожие, свет, кошелёк) или ночью торговцев не меньше"; fail=1; }
grep -q "SCN 10 trade .*ok=true" <<< "$out" || { echo "ПЛОХО: торговля или торг не работают"; fail=1; }
grep -q "SCN 10 steal .*ok=true" <<< "$out" || { echo "ПЛОХО: кража с прилавка, пока торговец отвернулся, не работает"; fail=1; }
grep -q "SCN 10 caught .*ok=true" <<< "$out" || { echo "ПЛОХО: торговец не замечает кражу или стража не бежит"; fail=1; }
grep -q "SCN 10 grab .*ok=true" <<< "$out" || { echo "ПЛОХО: торговец без стражи не отнимает товар"; fail=1; }
grep -q "SCN 10 guard .*ok=true" <<< "$out" || { echo "ПЛОХО: днём стража хватает прохожего или не видит кражу"; fail=1; }

grep -q "SCN 11 barrel .*ok=true" <<< "$out" || { echo "ПЛОХО: бочка не прячет вора от стражи или вор не вылезает сам, когда затекли ноги"; fail=1; }
grep -q "SCN 11 fountain .*ok=true" <<< "$out" || { echo "ПЛОХО: в фонтан не нырнуть, или воздух не кончается, или кашля не слышно"; fail=1; }
grep -q "SCN 11 crowd .*ok=true" <<< "$out" || { echo "ПЛОХО: днём толпа не прячет вора, удар не выдаёт или ночью толпа работает"; fail=1; }
grep -q "SCN 11 sell .*ok=true" <<< "$out" || { echo "ПЛОХО: продажа краденого, клеймо или оправдания не работают"; fail=1; }
grep -q "SCN 11 blade .*ok=true" <<< "$out" || { echo "ПЛОХО: клинок с вязью, чары, свиток-ключ или писец не работают"; fail=1; }
grep -q "SCN 12 hunger .*ok=true" <<< "$out" || { echo "ПЛОХО: голод не работает (слабость, обморок, тошнота, плов в логове, сохранение)"; fail=1; }
grep -q "SCN 13 clock .*ok=true" <<< "$out" || { echo "ПЛОХО: живые сутки или кровать в логове не работают"; fail=1; }
grep -q "SCN 14 home .*ok=true" <<< "$out" || { echo "ПЛОХО: дом на участке (мебель, её польза, переезд старого логова) не работает"; fail=1; }
grep -q "SCN 15 clothes .*ok=true" <<< "$out" || { echo "ПЛОХО: одежда не работает (чапан, тюбетейка, форма стражника)"; fail=1; }
grep -q "SCN 16 jail .*ok=true" <<< "$out" || { echo "ПЛОХО: тайник под полом, обыск или зиндан не работают"; fail=1; }
grep -q "SCN 17 garden .*ok=true" <<< "$out" || { echo "ПЛОХО: огород не работает (полив, урожай, запасы)"; fail=1; }
grep -q "SCN 18 pen .*ok=true" <<< "$out" || { echo "ПЛОХО: загон не работает (кража животного, приметы, обыск, продажа)"; fail=1; }
grep -q "SCN 19 mahalla .*ok=true" <<< "$out" || { echo "ПЛОХО: махалля не работает (поле, арык, ворота гузара)"; fail=1; }
grep -q "SCN 20 bosses .*ok=true" <<< "$out" || { echo "ПЛОХО: боссы не работают (меняла, начальник стражи)"; fail=1; }
grep -q "SCN 21 tree .*ok=true" <<< "$out" || { echo "ПЛОХО: тутовник не работает (залезть, спрятаться, сорваться)"; fail=1; }
grep -q "SCN 22 sound .*ok=true" <<< "$out" || { echo "ПЛОХО: звук или эффекты не работают"; fail=1; }
grep -q "SCN 23 balance .*ok=true" <<< "$out" || { echo "ПЛОХО: баланс животных (люк, возврат, переход)"; fail=1; }
grep -q "SCN 24 reach .*ok=true" <<< "$out" || { echo "ПЛОХО: до какой-то добычи или ворот не дойти"; fail=1; }
grep -q "SCN 25 fuzz .*ok=true" <<< "$out" || { echo "ПЛОХО: случайная игра не дошла до конца"; fail=1; }
grep -q "SCN 26 story .*ok=true" <<< "$out" || { echo "ПЛОХО: сюжет не работает (имя, сцены, письма, выбор, Карим)"; fail=1; }
grep -q "SCN 27 difficulty .*ok=true" <<< "$out" || { echo "ПЛОХО: сложности не работают"; fail=1; }
grep -q "SCN 28 combat .*ok=true" <<< "$out" || { echo "ПЛОХО: бой (праща, сабля, тихие убийства, тела)"; fail=1; }
grep -q "SCN 29 jitter .*ok=true" <<< "$out" || { echo "ПЛОХО: что-то дёргается (стороны спрайтов, животные)"; fail=1; }
grep -q "SCN 30 shahizinda .*ok=true" <<< "$out" || { echo "ПЛОХО: Шахи-Зинда (открытие, люди, ловушки)"; fail=1; }
grep -q "SCN 31 palace .*ok=true" <<< "$out" || { echo "ПЛОХО: дворец и концовки"; fail=1; }
grep -q "SCN 32 guards .*ok=true" <<< "$out" || { echo "ПЛОХО: пёс, щитоносец, пинок"; fail=1; }
grep -q "SCN 33 music .*ok=true" <<< "$out" || { echo "ПЛОХО: музыка"; fail=1; }
grep -q "SCN 37 tutor steps=true done=true remembered=true" <<< "$out" || { echo "ПЛОХО: обучение сбивается с шагов"; fail=1; }
grep -q "SCN 34b lair walk=true small=true rug=true tunnel=true" <<< "$out" || { echo "ПЛОХО: в маленьком логове не ходится, не прячется под ковёр или не уйти туннелем"; fail=1; }
grep -q "SCN 34a karim_idle follows=true camera_on_hero=true" <<< "$out" || { echo "ПЛОХО: Карим без управления держит камеру или не идёт следом"; fail=1; }
grep -q "SCN 34 coop .*ok=true" <<< "$out" || { echo "ПЛОХО: кооп"; fail=1; }
grep -q "SCN 35 streets ok=true" <<< "$out" || { echo "ПЛОХО: улицы и заказы"; fail=1; }
grep -q "SCN 41 graphics ok=true" <<< "$out" || { echo "ПЛОХО: живая улица, бьющиеся вещи, сезоны, портреты"; fail=1; }
grep -q "SCN 36 atmosphere ok=true" <<< "$out" || { echo "ПЛОХО: тени, погода и анимация"; fail=1; }
grep -q "SCN 42 evasion ok=true" <<< "$out" || { echo "ПЛОХО: уклонения и оружие"; fail=1; }
grep -q "SCN 43 gear ok=true" <<< "$out" || { echo "ПЛОХО: броня, оружие и быстрый выбор"; fail=1; }
grep -q "SCN 44 school ok=true" <<< "$out" || { echo "ПЛОХО: бот не прошёл уроки Ходжи Салима, или уроки тронули сохранение"; fail=1; }
grep -q "SCN 40 footwork ok=true" <<< "$out" || { echo "ПЛОХО: шаги и боевые позы"; fail=1; }
grep -q "SCN 39 duel ok=true" <<< "$out" || { echo "ПЛОХО: парирование, серия и перезарядка"; fail=1; }
grep -q "SCN 38 workshop ok=true" <<< "$out" || { echo "ПЛОХО: кухня, расстановка, оружие"; fail=1; }

rm -rf "$TMP"
[ "$fail" = 0 ] && echo "ВСЁ ОК" || echo "ЕСТЬ ОШИБКИ"
exit $fail
