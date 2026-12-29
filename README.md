# Mafia Empire

Стратегия про мафию 1930-х на Defold 1.14: ходишь и ездишь по городу, покупаешь и захватываешь заведения, собираешь банду,
отбиваешь налёты трёх соперников. Русский и английский, компьютер и телефон, лёжа и стоя.

- [Диздок и что из него сделано](docs/GDD.md)
- [Как устроена игра](docs/ARCHITECTURE.md)
- [Звуки и шрифт: источники](art/CREDITS.md)

## Управление

| | Клавиатура | Телефон | Геймпад |
|---|---|---|---|
| Идти, ехать | WASD, стрелки | палец на левой половине | левый стик |
| Действие у двери | E, 1–3 | кнопки внизу | A |
| Сесть, выйти, подогнать машину | F | круглая кнопка | Y |
| Залп | Пробел | красная кнопка | X |
| Город, банда, гараж, настройки | M, C, G, Esc | кнопки вверху | Start, B |

Колесо мыши меняет высоту камеры.

## Команды

Из корня проекта. LuaJIT — `../_tools/luajit/luajit-64.exe`, Blender — `../_tools/blender-5.2.6-windows-x64`, ещё нужны Python 3, Node.js и ffmpeg.

```sh
luajit tools/check.lua                  # синтаксис, ключи языков, модули по кругу
luajit tools/tests/run.lua              # тесты правил
luajit tools/sim.lua 10 1 3             # бот играет 10 суток, партия номер 3: доход, расходы, захваты и потери
luajit tools/odds.lua 200 1             # 200 боёв: сбываются ли прогнозы «устоит» и «не устоит»
python tools/build.py bridge --debug    # отладочная сборка: dist/web/bridge_debug
python tools/build.py bridge --zip      # Яндекс Игры, CrazyGames, VK
python tools/build.py poki --zip        # Poki
node tools/web_smoke.js dist/web/bridge_debug captures/a --lang=ru --steps="until:window.__game&&__game.ready,20;wait:1;shot:start"
```

Проверка идёт в невидимом браузере. Команды для неё (`cmd:money:5000`, `cmd:go:bar`, `cmd:raid:moretti`) — в `src/game/test_commands.lua`,
работают только в сборках `--debug` и `--bench`.
