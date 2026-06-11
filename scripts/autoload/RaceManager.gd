extends Node

func _ready():
	TimeManager.day_passed.connect(_on_day_passed)

func get_available_events() -> Array:
	var events := []
	for event in DataManager.championships.values():
		if _is_event_open(event):
			events.append(event)
	return events

func register_event(event_id:String):
	var event = DataManager.championships.get(event_id)
	if event == null: return
	if not _is_event_open(event):
		GameState.add_log("Event belum buka: %s" % event.name)
		return
	if _is_registered(event_id):
		GameState.add_log("Sudah daftar: %s" % event.name)
		return
	if not _car_meets_requirements(event):
		GameState.add_log("Mobil belum memenuhi syarat: %s" % event.name)
		return
	if not GameState.spend_cash(event.entry_fee): return
	GameState.registered_races.append({"id": event_id, "year": GameState.year})
	GameState.add_log("Daftar event: %s. Balapan berjalan di latar belakang." % event.name)
	GameState.emit_signal("stats_changed")

func install_player_part(part_id:String):
	var part = DataManager.parts.get(part_id)
	if part == null: return
	var required_research = part.get("required_research", "")
	if required_research != "" and not GameState.unlocked_parts.has(part_id):
		GameState.add_log("Research belum selesai untuk %s." % part.name)
		return
	var slot = part.get("slot", part.category.to_lower())
	if GameState.player_car_installed_parts.get(slot, "") == part_id:
		GameState.add_log("Part already installed on race car.")
		return
	var old_part_id = GameState.player_car_installed_parts.get(slot, "")
	GameState.player_car_installed_parts[slot] = part_id
	if old_part_id != "" and DataManager.parts.has(old_part_id):
		GameState.add_log("Race car: replaced %s with %s" % [DataManager.parts[old_part_id].name, part.name])
	else:
		GameState.add_log("Race car installed part: %s" % part.name)
	GameState.emit_signal("stats_changed")

func enter_local_rally() -> Dictionary:
	var event = DataManager.championships.get("local_rally")
	if event == null: return {}
	var car = DataManager.cars.get(GameState.selected_player_car_id)
	if car == null: return {}
	var stats = calculate_car_stats_with_parts(car, GameState.player_car_installed_parts.values())
	var score := _calculate_weighted_score(stats, event.get("result_weights", {}))
	var result := "Lose"
	var cash_reward := 500
	var rp_reward := 3
	var reputation_reward := 0
	if score >= 75:
		result = "Win"
		cash_reward = 5000
		rp_reward = 20
		reputation_reward = 5
	elif score >= 55:
		result = "Podium"
		cash_reward = 2500
		rp_reward = 10
		reputation_reward = 2
	GameState.add_cash(cash_reward)
	GameState.add_rp(rp_reward)
	if reputation_reward > 0:
		GameState.add_rep(reputation_reward)
	GameState.add_log("Local Rally result: %s score %.1f" % [result, score])
	return {"car_name": car.name, "score": score, "result": result, "cash_reward": cash_reward, "rp_reward": rp_reward, "reputation_reward": reputation_reward}

func get_registered_event_names() -> Array:
	var names := []
	for entry in GameState.registered_races:
		var event = DataManager.championships.get(entry.id)
		if event != null:
			names.append("%s selesai bulan %s" % [event.name, event.end_month])
	return names

func _on_day_passed():
	if GameState.day != 1:
		return
	var finished := []
	for entry in GameState.registered_races:
		var event = DataManager.championships.get(entry.id)
		if event == null:
			finished.append(entry)
			continue
		if GameState.year > entry.get("year", GameState.year) or GameState.month > event.end_month:
			_resolve_event(event)
			finished.append(entry)
	for entry in finished:
		GameState.registered_races.erase(entry)
	if finished.size() > 0:
		GameState.emit_signal("stats_changed")

func _resolve_event(event:Dictionary):
	var score := calculate_event_score(event)
	if score >= event.get("win_score", 55):
		GameState.add_cash(event.reward_cash)
		GameState.add_rp(event.reward_rp)
		GameState.add_rep(event.reward_rep)
		GameState.add_log("MENANG %s! Score %.1f" % [event.name, score])
	else:
		GameState.add_log("Kalah di %s. Score %.1f. Build belum cocok." % [event.name, score])

func calculate_event_score(event:Dictionary) -> float:
	var car = DataManager.cars.get(GameState.selected_car)
	if car == null:
		return 0.0
	var stats = calculate_car_stats(car)
	var weights = event.get("result_weights", event.get("stat_weights", {}))
	return _calculate_weighted_score(stats, weights) + randf_range(-5, 5)

func _calculate_weighted_score(stats:Dictionary, weights:Dictionary) -> float:
	var score := 0.0
	for key in weights.keys():
		if key == "weight":
			score += max(0, 100 - ((stats.get("weight", 1000) - 800) / 10.0)) * weights[key]
		else:
			score += stats.get(key, 0) * weights[key]
	return score

func calculate_car_stats(car:Dictionary) -> Dictionary:
	return calculate_car_stats_with_parts(car, GameState.installed_parts.values())

func calculate_car_stats_with_parts(car:Dictionary, part_ids:Array) -> Dictionary:
	var stats:Dictionary = car.base_stats.duplicate(true)
	for part_id in part_ids:
		if not DataManager.parts.has(part_id): continue
		var part = DataManager.parts[part_id]
		for key in part.stat_modifiers.keys():
			stats[key] = stats.get(key, 0) + part.stat_modifiers[key]
	return stats

func _car_meets_requirements(event:Dictionary) -> bool:
	var car = DataManager.cars.get(GameState.selected_car)
	if car == null:
		return false
	var stats = calculate_car_stats(car)
	for key in event.get("required_stats", {}).keys():
		if stats.get(key, 0) < event.required_stats[key]:
			return false
	for category in event.get("required_part_categories", []):
		if not GameState.installed_parts.has(category):
			return false
	return true

func _is_event_open(event:Dictionary) -> bool:
	return GameState.month >= event.start_month and GameState.month <= event.end_month

func _is_registered(event_id:String) -> bool:
	for entry in GameState.registered_races:
		if entry.id == event_id and entry.get("year", GameState.year) == GameState.year:
			return true
	return false
