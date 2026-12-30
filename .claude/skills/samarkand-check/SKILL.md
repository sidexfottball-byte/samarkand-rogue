---
name: samarkand-check
description: Use to test «Тень Самарканда» after changing its code or art, or before pushing it to git - quick test of one mechanic, full test run, two-player network check, reading failures, safe commit and push.
---

# Проверка и отправка «Тени Самарканда»

Скрипты лежат рядом: `.claude/skills/samarkand-check/` в проекте (`D:\GodotProjects\SamarkandRogue`).
Godot берётся из `$env:GODOT`, иначе с компьютера хозяина. В облаке и на Linux: `bash check.sh` и `bash tools/net_check.sh ПУТЬ_К_GODOT`.

## Что гонять
| Когда | Команда из корня проекта | Сколько |
|---|---|---|
| поменял одну механику | `.claude\skills\samarkand-check\quick.ps1 -Tests имя1,имя2` (имя без `_test`) | до минуты |
| перед отправкой | `.claude\skills\samarkand-check\check_all.ps1` | около 11 минут, в фоне |
| менял общее, сеть, город | `.claude\skills\samarkand-check\check_net.ps1 -Pairs 4` (или `-Parts meet,den`) | несколько минут |

Успех: `bad: 0` и `NET_CHECK ok=True`. Логи в `%TEMP%\samarkand-check`.
Пока идёт полная проверка, не менять файлы проекта и не мерить скорость.

## Если упало
1. Открой лог этой проверки, найди `ok=false`, `SCRIPT ERROR`, `Parse Error`.
2. Прогони эту одну проверку отдельно 3–4 раза. Падает не всегда: это случайность или нагрузка, скажи об этом, а не прячь.
3. Падает всегда: реши, ошибка в игре или тест устарел. Тест менять только если новое поведение задумано.
4. Не выключай и не ослабляй проверку, чтобы она прошла.

## Правила проекта
- Новое в отдельных файлах, у каждой новинки свой тест.
- Поменял рисунок пола или план города: подними `VERSION` в `town.gd`.
- После новых картинок: `--headless --path . --import`.
- Не ломать старые сохранения, сюжет и смену дня и ночи.

## Отправка
Только когда хозяин попросил.
1. `git fetch`, потом `git pull --ff-only`: другие нейросети тоже пишут в этот репозиторий.
2. Проверки выше, всё чисто.
3. `git status`: добавляй только своё. Коммит с понятным сообщением по-русски.
4. `git push origin main`. Без force push.
5. Сверь `git rev-parse HEAD` и `git ls-remote origin refs/heads/main`.