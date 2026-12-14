# مسیر و تاس (Dice Square / Flame)

## اجرا

`/customer-dashboard/dice-board-mobile` یا از میدان بازی.

## پشته

- **Flame** `^1.38.2` — صحنه، حلقه فریم، لایه زمین
- **Flutter HUD** — عنوان، دکمه تاس، آمار، اورلی برد/باخت
- **بک‌اند** — `GET board` / `POST play` (عدد تاس فقط از سرور)

## دارایی

`assets/games/dice/` — die_3d, pawn, gem, throne, chest, gift, stage_bg, coin_star, tile_chance, win_panel, lose_panel

صدا: `assets/sounds/games/*.wav`

## وضعیت‌ها

`DiceBoardPhase`: ready → diceRolling → movingToken → resolvingTile → waiting / won / lost / expired
