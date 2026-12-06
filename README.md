# Wizard Game 🧙‍♂️🔥

A goofy, dark fantasy, low-poly wizard game made in Godot. Right now it's a first playable
prototype: you run around a spooky little test map as a wizard and yeet fireballs at goblins.

Everything is built from Godot's own shapes (no downloaded art), so it's tiny and light on performance.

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
  world/test_map.tscn    The test map: ground, ruined tower, stone circle, graveyard, boss gate
  world/boss_gate.gd     A gate that stays locked until a story flag is set (boss gating!)
  world/props/           Reusable map pieces (spooky tree)
  player/                The wizard: movement, camera, health, casting
  spells/                The fireball (copy it to make new spells)
  enemies/               The goblin: chase, slap, die funny
  ui/                    HUD: health, goblin counter, crosshair, trash talk
scripts/autoload/
  game_state.gd          Global progress: story flags, upgrades, goblin count, controls
```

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
- Low-poly shapes, one shadowed light (the moon), fog to hide the far stuff.
- The map is made of CSG shapes, which are great for blocking out levels. Once the real map
  layout is decided, they can be converted to regular meshes (select a CSG node, then
  **CSG > Bake Mesh Instance**) for better performance.
