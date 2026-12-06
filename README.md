# Wizard Game 🧙‍♂️🔥

A goofy, dark fantasy wizard game made in Godot. Right now it's a playable prototype: you run
around a moonlit valley as a wizard and yeet fireballs at goblins.

No downloaded art: the characters, rocks and trees are sculpted with code (see `tools/`), and
everything else is Godot shapes and shaders, so it stays tiny and light on performance.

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
| Left click | Cast your spell (Fireball: hold to spam. Arcane Bolt: hold to charge, let go to fire) |
| Right click | Throw an empty bottle |
| 1 / 2 | Pick spell: Fireball / Arcane Bolt (once you learn it) |
| 4 / 5 / 6 | Drink a potion: Weed / Eagle Eye / Moon Hop |
| 7 | Drink Witches Brew 🍺 (stacks, you get more drunk each time) |
| 8 | Drink Water 💧 (sobers you up one level) |
| E | Use stuff: cauldron, bottle crate, hammock, lift runes |
| Space | Jump (jump again mid air with Moon Hop active) |
| Shift | Sprint |
| Esc | Free the mouse (click the game to grab it again) |

Close the game window (or press F8 in the editor) to stop.

## How brewing works 🧪

1. You start outside your wizard tower up in the mountains. Grab empty bottles from the crate
   (it never runs out). The cauldron is at the very top: walk the spiral ramp, or step on the
   glowing **lift rune** on the ground floor and press E to teleport up (there's one up top to get back down).
2. Hunt **special goblins**: they glow and dress funny. Each one drops a rare ingredient.
3. Press **E** at the cauldron and brew. Every potion = 2 ingredients + 1 empty bottle.

| Special goblin | Drops |
| --- | --- |
| Shroom Goblin (mushroom hat, pink glow) | Glowcap Spore |
| Bog Goblin (lily pad hat, slimy) | Bog Slime |
| Frost Goblin (ice crown) | Frost Fang |
| Shadow Goblin (dark hood) | Shadow Ear |
| Ember Goblin (flame hair) | Ember Heart |
| Golden Goblin (crown, shiny) | Gold Tooth |

| Potion | Recipe | Does |
| --- | --- | --- |
| Weed Potion | Glowcap Spore + Bog Slime | you get geeked for a minute |
| Eagle Eye Elixir | Frost Fang + Shadow Ear | teaches Arcane Bolt: charged sniper shot that bounces off walls twice |
| Moon Hop Tonic | Ember Heart + Gold Tooth | 2 minutes of a huge double jump |

**Water** is the free recipe: just an empty bottle, no ingredients. Brew it at the cauldron
on the top floor of the tower.

Recipes, ingredients and potions all live in `scripts/data/items.gd`, so adding a new one is easy.

## Witches 🧹

Every now and then (rarely, first one after about 45 seconds, then every 1.5 to 2.5 minutes) a
witch flies across the sky cackling. She drops a bottle of **Witches Brew** near you. Grab it.
Drink it with **7**. Each one makes you more drunk (double vision, wobbly walking, hiccups,
up to 6 levels). It does NOT wear off by itself: you have to drink **Water** (key **8**), one
bottle per level. You can also shoot witches down (3 hits).

## What's in here

```
project.godot            Project settings (Godot opens this)
scenes/
  world/test_map.tscn    The test map: ruined tower, stone circle, graveyard, boss gate
  world/wizard_tower/    YOUR tower: 30m tall, jail cell, spiral ramps, lift runes, open-arch cauldron top
  world/terrain/         Generates the land: hills, mountains, grass, rocks, mushrooms, flowers, forest
  world/boss_gate.gd     A gate that stays locked until a story flag is set (boss gating!)
  world/props/           Reusable map pieces (spooky tree)
  world/secrets/         nothing to see here
  player/                The wizard: movement, camera, health, casting, wizard_rig.gd = his animations
  spells/                The fireball (copy it to make new spells)
  enemies/               Goblins (chase, smash, die funny) and witches on brooms + their rigs
  items/                 The falling Witches Brew pickup
  ui/                    HUD: health, goblin counter, crosshair, trash talk
scripts/autoload/
  game_state.gd          Global progress: story flags, upgrades, goblin count, controls
  music.gd               Background music player
  sfx.gd                 Sound effects player (Sfx.play("name"))
scripts/data/items.gd    Ingredients, potions and recipes
scripts/interactable.gd  Base for anything you press E on
scripts/rig/             Shared procedural animation helpers (springs, bone posing)
models/                  The sculpted characters and nature models (.glb)
shaders/characters/      Skin, velvet cloth, hair and prop shaders for the characters
tools/                   Python scripts that sculpt the models and build the big scenes (Godot ignores this folder)
shaders/                 The night sky, terrain colors, swaying grass, glowing mushrooms, flowers
audio/music/             Put your background song here
audio/sfx/               Sound effects (swap any .wav to change a sound)
```

## Adding background music 🎵

Drop your song into `audio/music/` and name it `background.ogg` (`.mp3` or `.wav` work too).
That's it: it plays on loop when the game starts. Change the volume in
`scripts/autoload/music.gd` (`volume_db`).

## Sound effects 🔊

The sounds in `audio/sfx/` were made with code (no downloads), so they're simple placeholders.
To swap one, drop in your own `.wav` with the same name (like `fireball_cast.wav`).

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

## Regenerating the models (optional)

The `.glb` files in `models/` are already built, so you don't need this to play. If you want to
tweak a character's shape, edit the Python file and rebuild (needs Python 3 with
`numpy scikit-image fast-simplification`):

```
cd tools/model_gen
python3 wizard.py 1.0 ../../models/characters/wizard.glb
python3 goblin.py 1.0 ../../models/characters/goblin.glb
python3 witch.py 1.0 ../../models/characters/witch.glb
python3 nature.py
```

`tools/scene_gen/tower.py` rebuilds `wizard_tower.tscn` and `map.py` rebuilds `test_map.tscn`
(run them from anywhere). Heads up: they overwrite hand edits to those scenes.

## Performance notes

- Uses Godot's **Mobile** renderer, which is lighter than the default and runs fine on desktop.
- One shadowed light (the moon), fog to hide the far stuff.
- The Mobile renderer allows 8 lights per mesh, which is why the tower walls are split into stacked sections.
- Characters are ~15k to 40k triangles each, with the detail (pores, velvet, bark) done in shaders.
- Grass, flowers, mushrooms and the forest use MultiMesh (thousands of copies drawn in one go),
  and grass stops drawing past ~55m.
- If it runs slow on your PC, click `Terrain` and turn up `grass_spacing` (fewer grass clumps).
- The map is made of CSG shapes, which are great for blocking out levels. Once the real map
  layout is decided, they can be converted to regular meshes (select a CSG node, then
  **CSG > Bake Mesh Instance**) for better performance.
