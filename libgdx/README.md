# CoinQuest

Мини-платформер **Capybara CoinQuest** на **LibGDX 1.14.2 + Kotlin**, созданный для практики «День 5». Десктопный запуск — LWJGL3; игровой код находится в `core`, картинки и звук — в `assets`.

## Цель

Соберите все 10 монет в двух уровнях, избегайте патрульного врага и не теряйте всё здоровье (3 единицы). Второй уровень вертикальный: камера следует за игроком вверх.

## Управление

- **A / D** или **← / →** — движение;
- **Space / W / ↑** — прыжок;
- **Esc** или кнопка **Пауза** — меню паузы;
- **F12** — сохранить скриншот текущего кадра в `screenshots/coinquest-gameplay.png`;
- в меню можно продолжить игру, начать заново или выйти.

## Скриншот и демо

![Capybara CoinQuest](screenshots/coinquest-gameplay.png)

В записи демо (30 секунд, со звуком): [screenshots/CoinQuest-demo.mp4](screenshots/CoinQuest-demo.mp4).

## Запуск и сборка

Нужна Java 17 или новее. Используйте Gradle Wrapper из корня проекта:

```bash
./gradlew lwjgl3:run
./gradlew lwjgl3:jar
java -jar lwjgl3/build/libs/CoinQuest-1.0.0.jar
./gradlew lwjgl3:packageLinuxX64
```

Windows: `gradlew.bat lwjgl3:run`. JAR требует установленную Java; ZIP Construo для Linux включает собственную минимальную JVM. Результат упаковки появится в `lwjgl3/build/construo/dist/`.

Для Windows без установленной Java в корне лежит готовый `CoinQuest.exe` (около 40 МБ) — один самораспаковывающийся файл: при запуске он распаковывает игру с собственной JVM во временную папку и открывает окно игры. Собирается он задачей `./gradlew lwjgl3:packageWinX64` с JDK 21 в `JAVA_HOME` (архив `CoinQuest-winX64.zip` в `lwjgl3/build/construo/dist/`) и упаковкой этого образа в 7-Zip SFX.

Для автоматического демо с покадровой записью запустите `java -Dcoinquest.capture=true -jar lwjgl3/build/libs/CoinQuest-1.0.0.jar`; этот режим демонстрирует движение/прыжки/паузу и сохраняет PNG-кадры в `screenshots/frames/`.

## Что применено

- Kotlin: `sealed interface GameState` (`Playing`, `Paused`, `Won`, `Lost`), `data class RunStats`, null-safety;
- `SpriteBatch`, `OrthographicCamera`, `FitViewport` и delta time;
- атлас `game.png`/`game.atlas`, собранный TexturePacker: спрайты капибары, врага, монеты, частицы и белый пиксель для платформ;
- анимация игрока idle / run / jump из атласа (`Animation<TextureRegion>`), переключение по скорости и состоянию на земле;
- Object Pool (`Pool<Spark>`) для искр, которые появляются при сборе монеты и получении урона;
- увеличенные реалистичные прозрачные спрайты капибары и врага из 3D-рендера, фотореалистичная кучка золотых монет;
- фотореалистичный речной пейзаж Пантанала вместо однотонного фона; платформы оформлены как мшистые речные берега и рисуются тем же `SpriteBatch`;
- невысокий прыжок (около 1,7 мировых метра) с небольшим буфером ввода и коротким coyote-time; платформы односторонние — сквозь них можно запрыгнуть снизу;
- `AssetManager`, звуки, циклическая музыка и освобождение ресурсов;
- Box2D: фиксированный шаг 1/60 с, сенсорные монеты, отложенное удаление тел;
- Scene2D: HUD, здоровье, счёт, пауза, победа/поражение и рестарт;
- два уровня, invulnerability после столкновения, камера с вертикальным follow;
- счётчик FPS/draw calls в логе раз в секунду.

## Структура

```text
core/src/main/kotlin/ru/practice/coinquest/  игровая логика
lwjgl3/src/main/kotlin/.../Lwjgl3Launcher.kt desktop launcher
assets/images/                               атлас, иконка и фотореалистичный фон
assets/audio/                                музыка и SFX
assets/fonts/                                шрифт и лицензия
assets/source/                               исходные спрайты и оригинал фоновой фотографии
screenshots/                                 скриншот и демо-видео (30 секунд)
CoinQuest.exe                                готовый самораспаковывающийся билд для Windows x64
README.md, reflexy.md, Assets/CREDITS.md     описание, рефлексия и лицензии ассетов
```

## Проверка

- `java -jar lwjgl3/build/libs/CoinQuest-1.0.0.jar` — запускается без IntelliJ, около 60 FPS, 2 вызова отрисовки на кадр (фон и атлас).
- Linux-пакет Construo запускался с `PATH=/nonexistent`, то есть без системной Java: окно открывается, игра держит около 60 FPS.
- В автоматическом демо проверены движение, прыжки, анимация idle/run/jump, сбор монет, урон от врага и пауза; второй уровень и камера по Y проверялись отдельным тестовым запуском.
- Видео записано с реального запуска игры: 30 секунд, 1280×720, H.264 + AAC.

## Лицензии

Реалистичный рендер модели капибары Mint и фото золотых монет PurePNG распространяются по CC0/free-use условиям. Фон — кадр реки в Пантанале Джованны Коломби, лицензия CC BY-SA 4.0; он обрезан и затемнён для игры. Источники и лицензии указаны в `Assets/CREDITS.md`. Звуковые эффекты и музыка созданы для этой работы. В проект включена копия шрифта DejaVu Sans Condensed Bold; текст лицензии находится в `assets/fonts/DEJAVU-LICENSE.txt`.
