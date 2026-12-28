extends Node
## Autoload GameSession — carries player's 3D garage / menu selections into main_world.tscn

var selected_vehicle_index: int = 0
var selected_vehicle_path: String = "res://assets/cars/lc300.glb"
var selected_vehicle_color: Color = Color("#ffffff")
var selected_character_index: int = 0
var selected_character_path: String = "res://assets/chars/driver.glb"
var selected_weapon_index: int = 0
var selected_map_index: int = 0
var selected_map_path: String = "res://assets/maps/arena.glb"
var selected_zone_index: int = 0
var menu_style_id: String = "auto_garage_showroom"

var vehicles: Array = [
	{"name": "Tata Tiago", "path": "res://assets/cars/lc300.glb"},
	{"name": "2016 Suzuki Ciaz", "path": "res://assets/cars/shas.glb"},
	{"name": "Nissan Juke 2023 Red SUV | High-Detail 3D Model", "path": "res://assets/cars/patrol.glb"},
	{"name": "SUV-style vehicle with roof equipment", "path": "res://assets/cars/hilux.glb"}
]

var characters: Array = [
	{"name": "Sci-Fi Character - Dragon Warrior (Futuristic)", "path": "res://assets/chars/driver.glb"},
	{"name": "Animated Female Fighter 3D Model – Rigged & Game", "path": "res://assets/models/characters/npc_civilian_f1_2.glb"},
	{"name": "THREE EYES MAN", "path": "res://assets/models/characters/npc_civilian_m2_3.glb"},
	{"name": "Creepy Village Man - Horror Character", "path": "res://assets/models/characters/npc_merchant_4.glb"},
	{"name": "A black stone grenade launcher (Alan Wake)", "path": "res://assets/models/characters/npc_soldier_5.glb"}
]

var maps: Array = [
	{"name": "PS1 Axe", "path": "res://assets/maps/arena.glb"},
	{"name": "Futuristic city", "path": "res://assets/maps/city.glb"},
	{"name": "Car Garage | Desert Garage Environment", "path": "res://assets/maps/dunes.glb"},
	{"name": "American vintage house ( with interior )", "path": "res://assets/models/world_building.glb"}
]

var zones: Array = [
	{"id": "dunes_zone", "name": "صحراء النفود الكبرى", "x": 0.0, "z": 0.0},
	{"id": "physics_arena", "name": "ساحة تجارب القوة", "x": 3000.0, "z": -2000.0},
	{"id": "urban_city", "name": "وسط المدينة الحديثة", "x": -4000.0, "z": 3000.0},
	{"id": "mountain_pass", "name": "جبال السروات الوعرة", "x": 6000.0, "z": 6000.0}
]

var weapons: Array = [

]

var paint_presets: Array = [
	Color("#ffffff"),
	Color("#000000"),
	Color("#c0c0c0"),
	Color("#8b0000"),
	Color("#004080"),
	Color("#228b22")
]

func _ready() -> void:
	_refresh_from_models_index()

func _refresh_from_models_index() -> void:
	if not FileAccess.file_exists("res://assets/models_index.json"):
		return
	var raw := FileAccess.get_file_as_string("res://assets/models_index.json")
	var parsed = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	var models: Array = parsed.get("models", [])
	for m in models:
		if not (m is Dictionary):
			continue
		var rp := str(m.get("resPath", ""))
		if rp.is_empty():
			continue
		var low := rp.to_lower()
		if ("car" in low or "suv" in low or "truck" in low or "vehicle" in low) and not _has_path(vehicles, rp):
			vehicles.append({"name": str(m.get("name", rp.get_file())), "path": rp})
		elif ("map" in low or "city" in low or "desert" in low or "terrain" in low or "landscape" in low or "arena" in low) and not _has_path(maps, rp):
			maps.append({"name": str(m.get("name", rp.get_file())), "path": rp})
		elif ("char" in low or "hero" in low or "soldier" in low or "player" in low or "fighter" in low) and not _has_path(characters, rp):
			characters.append({"name": str(m.get("name", rp.get_file())), "path": rp})
	if selected_vehicle_path.is_empty() and vehicles.size() > 0:
		selected_vehicle_path = vehicles[0]["path"]
	if selected_character_path.is_empty() and characters.size() > 0:
		selected_character_path = characters[0]["path"]
	if selected_map_path.is_empty() and maps.size() > 0:
		selected_map_path = maps[0]["path"]

func _has_path(arr: Array, rp: String) -> bool:
	for item in arr:
		if item is Dictionary and str(item.get("path", "")) == rp:
			return true
	return false

func get_spawn_position() -> Vector3:
	if zones.size() > 0:
		var z: Dictionary = zones[selected_zone_index % zones.size()]
		return Vector3(float(z.get("x", 0.0)), 0.0, float(z.get("z", 0.0)))
	return Vector3.ZERO
