extends Node

var cars := {}
var parts := {}
var research := {}
var jobs := {}
var championships := {}
var customers := {}

func _ready():
	cars = _load_array_as_dict("res://data/cars.json")
	parts = _load_array_as_dict("res://data/parts.json")
	research = _load_array_as_dict("res://data/research.json")
	jobs = _load_array_as_dict("res://data/jobs.json")
	championships = _load_array_as_dict("res://data/championships.json")
	customers = _load_array_as_dict("res://data/customers.json")

func _load_array_as_dict(path:String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Missing data file: " + path)
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	var result := {}
	if parsed is Array:
		for item in parsed:
			if item is Dictionary and item.has("id"):
				result[item.id] = item
	return result

func get_unlocked_parts() -> Array:
	var arr := []
	for p in parts.values():
		if p.get("required_research", "") == "" or GameState.unlocked_parts.has(p.id):
			arr.append(p)
	return arr
