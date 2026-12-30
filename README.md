# Spawn Chunk Challenges 2

Rewrite of https://github.com/VanorFeadiel/SpawnChunkChallenges (that repo is untouched) for Project Zomboid 42.23, single player.
Version 0.2: chunk grid, invisible wall, ground border, map, progress panel and the three challenges.

## Install
Needs Build 42.22 or later. Choose Code > Download ZIP on GitHub, copy the folder `SpawnChunkChallenges2` into `%USERPROFILE%\Zomboid\mods`,
and enable the mod for your save. Do not enable it together with the original mod.

## The challenges
Chosen in the sandbox options; a character keeps the one he or she started with.

| Challenge | A chunk is completed by |
|---|---|
| Purge | Killing a ninth of the zombies loaded around you when it opens, scaled to the chunk size and the multiplier, at least 5. |
| Time | Spending 12 game hours (option) in it. |
| Zero to Hero | One skill level gained. Levels can be banked, but a new chunk takes an hour before one can be used. Level 10 of a skill gives none. All skills at 10: the wall disappears. |

Purge also keeps the chunk from running dry: with fewer zombies inside than the option asks for, noise attracts some; if none comes closer
for ten game minutes, one is added 20 tiles outside the border, and after three of those one inside, out of sight. New chunks get an hour of peace first.

### Different from the old mod
- Kill rules 2 to 4 work wherever you stand. Before, you had to be in an unfinished chunk for any kill to count.
- "Time in any chunk" now means that hours in completed chunks count for the one being played.
- Time spent outside the chunk is no longer added in one go when you come back.
- Zero to Hero can be won: skill headings such as "Agility" are no longer counted as skills. A level lost and gained again gives nothing.
- "All neighbouring chunks": they open when you walk in, not all at once.
- The reward is `Base.WaterBottle` (the old item no longer exists) and can be turned off.
- Left out: the one-area "classic" mode, the debug window, and the tracking of zombies stuck behind walls (replaced by the rule above).

## How it works
| File (source/lua) | What it does |
|---|---|
| shared/SpawnChunk2_Core.lua | The grid and its rules. One small table in the character's mod data; everything else is worked out from it. |
| client/SpawnChunk2_Wall.lua | The wall, and opening a chunk by walking into it. |
| client/SpawnChunk2_Challenges.lua | The three challenges and the zombie supply. Runs on kills, skill levels and game minutes, never every frame. |
| client/SpawnChunk2_Hud.lua | The progress panel (drag it; hide it from the right-click menu). |
| client/SpawnChunk2_Border.lua | Border on the ground: red = closed, green = you may go through. |
| client/SpawnChunk2_Map.lua | Chunks on the world map: yellow = being played, blue = done, green = available. |
| client/SpawnChunk2_TestMenu.lua | Right-click menu. With the option "Test entries", or in debug mode: complete a chunk, start any challenge over. |

- **Wall on foot.** The game adds each step to `nextX/nextY`, fires `OnPlayerUpdate`, and only then moves the player. The mod
  changes the next position in between. Nothing exists in the world, so nothing else can collide with it. Only the object
  `getSpecificPlayer(0)` is held: companions from other mods are `IsoPlayer`s too and are left alone.
- **Pushed or carried outside** (zombies, climbing, falling): pulled back to the border; after 60 updates, or when more than
  3 tiles out, put back at the last good place.
- **In a vehicle.** The physics engine moves it, so the mod brakes ahead of the wall and, at the wall, puts the vehicle back where
  it was the update before. Its centre stays 2 tiles inside, so that you get out on your side.
- **Border.** `addAreaHighlightForPlayer` lasts one frame, so there is nothing to clean up and nothing that can pile up.
- No-clip (debug) turns the wall off.

## Known limits
- Other mods that teleport the player out of the chunk (for example into an RV interior) are undone by the wall.
- The wall stops movement, not reach: containers just over the border can still be used.
- Any zombie death counts as a kill, also by a companion or by fire, as in the old mod.

## Commands
- Build: `python tools\pack.py` makes the folder `SpawnChunkChallenges2` from `source`. Change files in `source`, not in the built folder.
- Test (about 25 s, no graphics, own data folders): `test\run.ps1`. It runs only on the author's PC: it uses fixed paths and borrows its
  harness from two other projects that are not in this repository.
  Vehicle physics, the end of each player update, zombies, the clock and the screen are stand-ins there: look, feel and
  balance need a real game.
