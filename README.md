# The Chunkman Challenge

Inspired by Private Lime's Chunkman challenge.

Rewrite of https://github.com/VanorFeadiel/SpawnChunkChallenges (that repo is untouched; up to version 0.2 this mod was called Spawn Chunk Challenges 2) for Project Zomboid 42.23, single player.
Version 0.6.1: chunk grid, invisible wall, ground border, map, progress panel, the three challenges, and their entries in the Challenge menu.

## Install
Needs Build 42.22 or later. Choose Code > Download ZIP on GitHub, copy the folder `ChunkmanChallenge` into `%USERPROFILE%\Zomboid\mods`
and enable the mod in the main menu. Do not enable it together with the original mod. A save made with version 0.2 or older does not carry over.

Then New game > Challenges > **Chunkman: Purge**, **Time** or **Zero to Hero**. As in Sandbox, the game then asks for the map (with the maps added by
other mods, such as Raven Creek) and the name of the save, the sandbox options, with a page for the challenge on top, and the character.
In every other game mode the mod does nothing.

On islands and along rivers, set "After completing a chunk" to "All neighbouring chunks open": with one direction you can end up with only water ahead.

## The challenges
Chosen in the Challenge menu; a character keeps the one he or she started with.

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
| shared/Chunkman_Core.lua | The grid and its rules. One small table in the character's mod data; everything else is worked out from it. |
| client/Chunkman_Wall.lua | The wall, and opening a chunk by walking into it. |
| client/Chunkman_Challenges.lua | The three challenges and the zombie supply. Runs on kills, skill levels and game minutes, never every frame. |
| client/Chunkman_Hud.lua | The progress panel (drag it; hide it from the right-click menu). |
| client/Chunkman_Border.lua | Border on the ground: red = closed, green = the way to a new chunk, blue = between the chunk being played and the ones already unlocked. |
| client/Chunkman_Map.lua | Chunks on the world map: yellow = being played, blue = done, green = available. |
| client/Chunkman_Menu.lua | The three entries in the game's Challenge menu. |
| client/Chunkman_TestMenu.lua | Right-click menu. With the option "Test entries", or in debug mode: complete a chunk, start any challenge over. |

- **Wall on foot.** The game adds each step to `nextX/nextY`, fires `OnPlayerUpdate`, and only then moves the player. The mod
  changes the next position in between. Nothing exists in the world, so nothing else can collide with it. Only the object
  `getSpecificPlayer(0)` is held: companions from other mods are `IsoPlayer`s too and are left alone.
- **Pushed or carried outside** (zombies, climbing, falling): pulled back to the border; after 60 updates, or when more than
  3 tiles out, put back at the last good place.
- **In a vehicle.** The physics engine moves it, so the mod brakes ahead of the wall and, at the wall, puts the vehicle back where
  it was the update before. Its centre stays 2 tiles inside, so that you get out on your side.
- **Border.** `addAreaHighlightForPlayer` lasts one frame, so there is nothing to clean up and nothing that can pile up.
- **Challenge menu.** An entry goes on through the game's own Sandbox screens (`Chunkman_Menu.lua`), so maps, options, loading and a new character after
  a death work as in Sandbox. The save is a Sandbox save whose suggested name starts with `Chunkman_`.
- **Only from the Challenge menu.** `S.on` asks for the hidden setting `Started`, which only the three entries set and which is saved with the world.
  The page of settings is taken out of the sandbox options in any other game.
- **Worlds from versions 0.3 to 0.5** are saved under the game's mode "Challenges" and have the setting `Enabled` instead. They go on as before; a new
  character starts in a random house in Muldraugh, West Point, Riverside or Rosewood.
- No-clip (debug) turns the wall off.

## Known limits
- Other mods that teleport the player out of the chunk (for example into an RV interior) are undone by the wall.
- The wall stops movement, not reach: containers just over the border can still be used.
- Any zombie death counts as a kill, also by a companion or by fire, as in the old mod.

## Commands
- Build: `python tools\pack.py` makes the folder `ChunkmanChallenge` from `source`. Change files in `source`, not in the built folder.
- Pictures: `tools\pictures.ps1 -capture screenshot.png` makes the pictures for the Challenge menu and the mod list from a screenshot
  (`-menu -large -poster` choose the part shown in each), then build. Without `-capture` it makes a simple drawing. The pictures now: a
  screenshot of the mod in Project Zomboid, `-menu 690,290,1300 -large 690,478,1300 -poster 690,90,1085`.
- Test (about 25 s, no graphics, own data folders): `test\run.ps1`. It runs only on the author's PC: it uses fixed paths and borrows its
  harness from two other projects that are not in this repository.
  Vehicle physics, the end of each player update, zombies, the clock and the screen are stand-ins there: look, feel and
  balance need a real game.
