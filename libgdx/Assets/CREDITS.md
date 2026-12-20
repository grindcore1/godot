# Ассеты и лицензии

- `source/realistic/capybara-cc0.png` — реалистичная прозрачная капибара, рендер модели [Mint Sitting Capybara](https://mint.gg/free-3d-models/sitting-capybara), CC0 1.0.
- `source/realistic/capybara-side.webp` — боковой рендер той же CC0-модели Mint; удалён однотонный фон для игрового спрайта врага.
- `source/realistic/gold-coin-cc0.png` — фотореалистичные золотые монеты [PurePNG · Gold Coin](https://purepng.com/photo/9928/objects-gold-coin), CC0/free-use по странице ассета, автор LPuo.
- `source/background/pantanal-river-original.jpg` — фото «River in the Parque Nacional do Pantanal Matogrossense» авторства Giovanna Colombi ([Wikimedia Commons](https://commons.wikimedia.org/wiki/File:River_in_the_Parque_Nacional_do_Pantanal_Matogrossense_-_Por_dentro_do_pantanal.jpg)), CC BY-SA 4.0 ([текст лицензии](https://creativecommons.org/licenses/by-sa/4.0/)). Для игры обрезано до 16:9 и затемнено; игровой вариант `images/pantanal-background.jpg` распространяется по той же лицензии CC BY-SA 4.0.
- `images/game.png` и `images/game.atlas` — атлас, собранный TexturePacker (gdx-tools 1.14.2) из перечисленных выше загруженных изображений. Кадры анимации `player_idle_*`, `player_run_*`, `player_jump_*` сделаны из того же CC0-рендера капибары лёгким наклоном, сжатием и сдвигом (исходник — `source/realistic/capybara-cc0.png`); `particle` (мягкая белая точка для пула искр) и `white` (белый пиксель для платформ) созданы для проекта. `images/icon.png` сделан из PNG-рендера капибары.
- `audio/coin.wav`, `audio/jump.wav`, `audio/theme.wav` — синтезированные звуковые эффекты и музыка, созданы для CoinQuest.
- `fonts/DejaVuSans-Bold.ttf` — DejaVu Sans Condensed Bold, распространяется по лицензии Bitstream Vera/DejaVu. Полный текст лицензии: `assets/fonts/DEJAVU-LICENSE.txt`.
- LibGDX, Kotlin, LWJGL, Box2D, FreeType и Construo — сторонние программные библиотеки; их лицензии поставляются вместе с соответствующими зависимостями.
