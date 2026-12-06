# Wizard Game 🧙‍♂️🔥

A goofy, dark fantasy wizard game made in Godot. Right now it's a playable prototype: you run
around a moonlit valley as a wizard and yeet fireballs at goblins.

Everything is built from Godot's own shapes and shaders (no downloaded art), so it's tiny and
light on performance.

## How to open and run it

1. **Get Godot 4.7** (the regular one, *not* the .NET/C# version): https://godotengine.org/download
   It's just one file, no installer. Unzip it and open it.
2. **Get this code onto your computer.** Easiest way: on the GitHub page, click the green
   **Code** button, then **Download ZIP**, and unzip it. (Or `git clone` it if you use git.)
3. In Godot's **Project Manager**, click **Import**, go into the unzipped folder and pick
   the `project.godot` file. Click **Import & Edit**.
   - The first open takes a few seconds while Godot builds its `.godot/` cache folder. That's normal.
4. Press **F5** (or the ▶ Play button, top right) to play.

## Controls

| Key | Does |
| --- | --- |
| W A S D | Move |
| Mouse | Look around |
| Left click | Fireball (hold to spam) |
| Space | Jump |
| Shift | Sprint |
| Esc | Free the mouse (click the game to grab it again) |

Close the game window (or press F8 in the editor) to stop.

## What's in here

```
project.godot            Project settings (Godot opens this)
scenes/
  world/test_map.tscn    The test map: ruined tower, stone circle, graveyard, boss gate
  world/terrain/         Generates the land: hills, mountains, grass, rocks, mushrooms, flowers, forest
  world/boss_gate.gd     A gate that stays locked until a story flag is set (boss gating!)
  world/props/           Reusable map pieces (spooky tree)
  world/secrets/         nothing to see here
  player/                The wizard: movement, camera, health, casting
  spells/                The fireball (copy it to make new spells)
  enemies/               The goblin: chase, slap, die funny
  ui/                    HUD: health, goblin counter, crosshair, trash talk
scripts/autoload/
  game_state.gd          Global progress: story flags, upgrades, goblin count, controls
  music.gd               Background music player
shaders/                 The night sky, terrain colors, swaying grass, glowing mushrooms, flowers
audio/music/             Put your background song here
```

## Adding background music 🎵

Drop your song into `audio/music/` and name it `background.ogg` (`.mp3` or `.wav` work too).
That's it: it plays on loop when the game starts. Change the volume in
`scripts/autoload/music.gd` (`volume_db`).

## Tweaking the sky and the land

- **Sky**: open `test_map.tscn`, click `WorldEnvironment`, then in the Inspector open
  Environment → Sky → Sky Material. Every color, the moon size, star brightness, cloud amount
  and shooting star rate are sliders there. The moon sits wherever the `Moon` light points
  from, so rotate that node to move it.
- **Land**: click the `Terrain` node. Change the numbers (grass amount, mountain height, seed...)
  and press **Regenerate** at the top of the Inspector. Same seed = same world.

Each scene (`.tscn`) has a script (`.gd`) next to it. Double click a `.tscn` in Godot's
FileSystem panel to open it, click a node, and change numbers in the Inspector on the right.
A lot of the tuning (speed, health, damage, cooldowns) is exposed there, no code needed.

## How it's set up to grow

The long-term plan is a small handcrafted open world with quests that give upgrades and
bosses that gate the story. The pieces for that are already sketched in:

- **Story flags**: `GameState.set_flag("boss_swamp_king_defeated")` marks something as done.
  Anything can check `GameState.has_flag(...)`.
- **Boss gates**: `boss_gate.gd` opens when its flag gets set. Put one in front of any area.
  The one in the test map is waiting on a boss that doesn't exist yet.
- **Upgrades**: `GameState.add_upgrade("fireball_damage")` makes fireballs hit harder. A quest
  reward is basically just calling that.

Good next steps: a quest giver NPC, a second spell, goblin pathfinding (NavigationAgent3D, so
they stop getting stuck on walls), sound effects, saving/loading, and the first boss.

## Performance notes

- Uses Godot's **Mobile** renderer, which is lighter than the default and runs fine on desktop.
- One shadowed light (the moon), fog to hide the far stuff.
- Grass, flowers, mushrooms and the forest use MultiMesh (thousands of copies drawn in one go),
  and grass stops drawing past ~55m.
- If it runs slow on your PC, click `Terrain` and turn up `grass_spacing` (fewer grass clumps).
- The map is made of CSG shapes, which are great for blocking out levels. Once the real map
  layout is decided, they can be converted to regular meshes (select a CSG node, then
  **CSG > Bake Mesh Instance**) for better performance.
