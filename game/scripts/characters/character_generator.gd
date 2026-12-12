class_name CharacterGenerator
extends RefCounted
## Puts a character together from the kit: an archetype (farmer, policeman ...) says
## which pieces and colours it may have, and a seed picks among them. The same
## archetype and seed always give the same character. The rules are data, in
## assets/characters/archetypes.json (docs/CHARACTERS.md explains the file).

const DATA_PATH: String = "res://assets/characters/archetypes.json"
## How much darker a zombie's clothes are than the villager's they were.
const ZOMBIE_GRIME: float = 0.75

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if parsed is Dictionary:
			_data = parsed
		else:
			push_error("The archetype file %s cannot be read." % DATA_PATH)
	return _data


## The archetypes a villager or a zombie can be. One marked "player" is left out.
static func archetypes() -> PackedStringArray:
	var all: Dictionary = data().get("archetypes", {})
	var names: PackedStringArray = PackedStringArray()
	for archetype: String in all:
		if not bool((all[archetype] as Dictionary).get("player", false)):
			names.append(archetype)
	names.sort()
	return names


## The colour role of a part: what kind of thing it is (skin, shirt, hat ...).
## Left and right parts share one role.
static func role_of(part: String) -> String:
	var roles: Dictionary = data().get("roles", {})
	return String(roles.get(part.trim_prefix("left_").trim_prefix("right_"), ""))


## A character's look: {"archetype", "seed", "zombie", "parts": the optional pieces it
## wears, "colours": a Color for every role}.
static func generate(archetype: String, seed: int, zombie: bool = false) -> Dictionary:
	var rules: Dictionary = (data().get("archetypes", {}) as Dictionary).get(archetype, {})
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("%s/%d" % [archetype, seed])
	var parts: PackedStringArray = PackedStringArray()
	var slots: Dictionary = rules.get("slots", {})
	var slot_names: Array = slots.keys()
	slot_names.sort()
	for slot: String in slot_names:
		for part: String in _pick(slots[slot] as Array, rng) as Array:
			parts.append(part)
	var colours: Dictionary[String, Color] = {}
	var own: Dictionary = rules.get("colours", {})
	var shared: Dictionary = data().get("colours", {})
	var role_names: Array = shared.keys()
	for role: String in own:
		if not role_names.has(role):
			role_names.append(role)
	role_names.sort()
	for role: String in role_names:
		var choices: Array = own.get(role, shared.get(role, []))
		colours[role] = _colour(_pick(choices, rng) as Array)
	if zombie:
		for role: String in colours:
			colours[role] = colours[role].darkened(1.0 - ZOMBIE_GRIME)
		colours["skin"] = _colour(_pick(data().get("zombie_skin", []) as Array, rng) as Array)
	# Sleeves: a jacket covers the whole arm; otherwise the shirt's sleeves are long or short.
	var long_sleeves: bool = String(_pick(rules.get("sleeves", ["long"]) as Array, rng)) == "long"
	var wears_jacket: bool = parts.has("chest__jacket")
	colours["upper_sleeve"] = colours["jacket"] if wears_jacket else colours["shirt"]
	colours["sleeve"] = colours["upper_sleeve"] if wears_jacket or long_sleeves else colours["skin"]
	return {"archetype": archetype, "seed": seed, "zombie": zombie, "parts": parts, "colours": colours}


static func _pick(choices: Array, rng: RandomNumberGenerator) -> Variant:
	if choices.is_empty():
		return []
	return choices[rng.randi_range(0, choices.size() - 1)]


static func _colour(rgb: Array) -> Color:
	if rgb.size() < 3:
		return Color.MAGENTA
	return Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))
