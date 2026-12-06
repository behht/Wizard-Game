class_name Items
## Every ingredient, potion and recipe in the game lives here.
## Add a new potion: add it to POTIONS, add a recipe to RECIPES, then make it
## do something in GameState.drink_potion().

## Rare drops from special goblins. "goblin" is the special goblin that drops it.
const INGREDIENTS := {
	&"glowcap_spore": {"name": "Glowcap Spore", "color": Color(1.0, 0.3, 0.8), "goblin": "Shroom Goblin"},
	&"bog_slime": {"name": "Bog Slime", "color": Color(0.4, 0.9, 0.2), "goblin": "Bog Goblin"},
	&"frost_fang": {"name": "Frost Fang", "color": Color(0.5, 0.85, 1.0), "goblin": "Frost Goblin"},
	&"shadow_ear": {"name": "Shadow Ear", "color": Color(0.55, 0.3, 0.9), "goblin": "Shadow Goblin"},
	&"ember_heart": {"name": "Ember Heart", "color": Color(1.0, 0.45, 0.1), "goblin": "Ember Goblin"},
	&"gold_tooth": {"name": "Gold Tooth", "color": Color(1.0, 0.85, 0.3), "goblin": "Golden Goblin"},
}

const POTIONS := {
	&"weed": {
		"name": "Weed Potion",
		"color": Color(0.35, 0.9, 0.3),
		"description": "you will be geeked. for a minute.",
		"duration": 60.0,
		"key": "4",
	},
	&"arcane_bolt": {
		"name": "Eagle Eye Elixir",
		"color": Color(0.2, 1.0, 0.5),
		"description": "teaches you Arcane Bolt: hold click to charge a sniper shot that bounces off walls.",
		"duration": 0.0, # permanent
		"key": "5",
	},
	&"moon_hop": {
		"name": "Moon Hop Tonic",
		"color": Color(0.55, 0.6, 1.0),
		"description": "jump again in mid air for a huge moon jump. lasts 2 minutes.",
		"duration": 120.0,
		"key": "6",
	},
	&"witches_brew": {
		"name": "Witch's Brew",
		"color": Color(0.6, 0.2, 0.9),
		"description": "dropped by witches on brooms. every bottle gets you drunker. only water sobers you up.",
		"duration": 0.0,
		"key": "7",
	},
	&"water": {
		"name": "Water",
		"color": Color(0.55, 0.8, 1.0),
		"description": "plain water. each bottle sobers you up one level.",
		"duration": 0.0,
		"key": "8",
	},
}

## Each recipe: its ingredients + 1 empty bottle. Witch's Brew can't be brewed,
## only caught from witches.
const RECIPES := [
	{"potion": &"weed", "ingredients": [&"glowcap_spore", &"bog_slime"]},
	{"potion": &"arcane_bolt", "ingredients": [&"frost_fang", &"shadow_ear"]},
	{"potion": &"moon_hop", "ingredients": [&"ember_heart", &"gold_tooth"]},
	# Water is just an empty bottle dunked in the cauldron.
	{"potion": &"water", "ingredients": []},
]
