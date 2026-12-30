# Tooth or Dare 🐊

![Tooth or Dare](images/thumbnail-1920x1080.png)

A Roblox party game where players take turns pulling a crocodile's teeth. Pull the wrong one and you're out. Last player left wins.

## How it plays

- **Tables:** 12 crocodile tables on grass islands in a lake: three each for 2, 3, 4 and 5 players. Sit on a tree-stump chair; when every chair at a table is full, the match starts in 5 seconds.
- **Turns:** tap or click a tooth on your turn (15 seconds, or a tooth is pulled for you). The screen shows whose turn it is, with a chime and a countdown tick.
- **Elimination:** one hidden tooth bites. Whoever pulls it is out, and play goes on until one player is left. The winner gets a party popper with confetti and cheers.
- **VIP Dragon Island:** two dragon heads with 20 teeth, across the bridge. The host picks 2 to 7 players and 1, 3 or 5 rounds, using VIP matches bought as Developer Products (1, 3 or 10 matches).
- **Help Niku Grow:** a donation board by spawn (10, 50, 100 or 500 Robux) with a Top Helpers list.
- **One server:** everyone plays in the same server; if it's full, new players are told to come back later.
- **Phones and tablets:** landscape only, with a close-up camera on the mouth during a match.

## Files

Scripts are exported from the Roblox place. `.server.lua` = Script, `.client.lua` = LocalScript, plain `.lua` = ModuleScript.

| Path | What it is |
|---|---|
| `src/ReplicatedStorage/GameConfig.lua` | Sound ids, VIP and donation product ids, VIP choices |
| `src/ServerScriptService/CrocGame.server.lua` | Table logic: seats, countdown, turns, bite, elimination, rounds, celebrations |
| `src/ServerScriptService/VipService.lua` | VIP match credits, purchases (ProcessReceipt) and the host menu |
| `src/ServerScriptService/DonateService.server.lua` | Donations, saved totals and the Top Helpers board |
| `src/ServerScriptService/SingleServer.server.lua` | Keeps the game to one live server |
| `src/StarterPlayerScripts/*.client.lua` | Tooth picking, turn HUD, match camera, VIP menu, music, win confetti, donate buttons |
| `images/` | Game icon and thumbnail |

The map itself (islands, tables, crocodiles and dragons) lives in the Roblox place, not in this repository.
