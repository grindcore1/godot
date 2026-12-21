# RobloxQuest
## Что это
Прототип игры: площадка Level с платформами и лестницей, два цветных блока с анти-спамом (0,5 сек), leaderstats (Coins, Score, Time), 15 монет - 10 обычных и 5 труднодоступных (на платформах, за прыжками), раунд с обратным отсчётом 120 секунд (по истечении покупки блокируются), сохранение в DataStore, HUD с тост-уведомлениями. NPC-капибара патрулирует две точки и преследует игрока через PathfindingService (CHASE < 40, PATROL > 50).

## Как запустить
1. Открыть Place1 в Roblox Studio.
2. Play (F5) - одиночный тест / Test → Clients and Servers - двухклиентский.
3. Для DataStore: Game Settings → Security → **Studio Access to API Services** + публикация.

## Управление и механики
- **E** - сменить цвет ColorBlock (+ рывок, если куплен; кулдаун 3 сек)
- **F** - сменить цвет ColorBlock2
- Кнопка **"Купить рывок (10 монет)"** - заблокирована после конца раунда
- Монеты: +1 монета, +10 очков;**** респавн через 10 сек
- Обратный отсчёт 120 сек → тост "Время вышло" → покупки заблокированы
- NPC-капибара: PATROL (2 точки) ↔ CHASE по расстоянию до игрока

## Структура
| Расположение | Скрипт | Назначение |
|---|---|---|
| ServerScriptService | ColorServer | привязка RemoteEvent'ов к блокам |
| ServerScriptService | ColorLogic | смена цвета + анти-спам 0,5 сек |
| ServerScriptService | MainGame | leaderstats, монеты, отсчёт, DataStore, рывок |
| ServerScriptService | CapybaraNPC | конечный автомат PATROL/CHASE |
| StarterPlayerScripts | ColorClient | клавиши E/F (UserInputService) |
| StarterGui → HUD | HUDScript | HUD, тосты, кнопка покупки |
| ReplicatedStorage | GameConfig | конфиг (позиции монет, время раунда) |
| ReplicatedStorage | Remotes | ChangeColor, ChangeColor2, Toast, BuyDash, Dash |

## Известные ограничения
- DataStore не работает без публикации места и включённого API
- Кулдаун смены цвета общий на игрока (0,5 сек)
- Текстуры капибары могут не загрузиться из-за лимита загрузок (косметика)

## Скриншоты
![[Pasted image 20261222000319.png]]
![[Pasted image 20261222000138.png]]