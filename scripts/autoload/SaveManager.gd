extends Node

const SAVE_PATH := "user://revline_save.json"

func save_game():
	var data := {
		"cash": GameState.cash,
		"rp": GameState.rp,
		"reputation": GameState.reputation,
		"country": GameState.country,
		"workshop_focus": GameState.workshop_focus,
		"workshop_level": GameState.workshop_level,
		"regular_customer_level": GameState.regular_customer_level,
		"regular_customer_income_per_day": GameState.regular_customer_income_per_day,
		"regular_customer_rp_per_day": GameState.regular_customer_rp_per_day,
		"regular_customer_rating": GameState.regular_customer_rating,
		"total_regular_customers_served": GameState.total_regular_customers_served,
		"day": GameState.day,
		"month": GameState.month,
		"year": GameState.year,
		"hour": GameState.game_hour,
		"unlocked_research": GameState.unlocked_research,
		"unlocked_parts": GameState.unlocked_parts,
		"owned_cars": GameState.owned_cars,
		"selected_car": GameState.selected_car,
		"installed_parts": GameState.installed_parts,
		"selected_player_car_id": GameState.selected_player_car_id,
		"player_car_installed_parts": GameState.player_car_installed_parts,
		"knowledge": GameState.knowledge,
		"active_research": GameState.active_research,
		"registered_races": GameState.registered_races,
		"active_order": GameState.active_order,
		"active_order_installed_parts": GameState.active_order_installed_parts,
		"active_customer_id": GameState.active_customer_id,
		"known_customers": GameState.known_customers,
		"completed_orders": GameState.completed_orders
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		GameState.add_log("Save gagal dibuka.")
		return
	f.store_string(JSON.stringify(data))
	GameState.add_log("Game tersimpan.")

func load_game():
	if not FileAccess.file_exists(SAVE_PATH):
		GameState.add_log("Save belum ada.")
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		GameState.add_log("Save gagal dibaca.")
		return
	var d = JSON.parse_string(f.get_as_text())
	if d == null: return
	GameState.cash = d.get("cash", GameState.cash)
	GameState.rp = d.get("rp", GameState.rp)
	GameState.reputation = d.get("reputation", GameState.reputation)
	GameState.country = d.get("country", GameState.country)
	GameState.workshop_focus = d.get("workshop_focus", GameState.workshop_focus)
	GameState.workshop_level = d.get("workshop_level", GameState.workshop_level)
	GameState.regular_customer_level = d.get("regular_customer_level", GameState.regular_customer_level)
	GameState.regular_customer_income_per_day = d.get("regular_customer_income_per_day", GameState.regular_customer_income_per_day)
	GameState.regular_customer_rp_per_day = d.get("regular_customer_rp_per_day", GameState.regular_customer_rp_per_day)
	GameState.regular_customer_rating = d.get("regular_customer_rating", GameState.regular_customer_rating)
	GameState.total_regular_customers_served = d.get("total_regular_customers_served", GameState.total_regular_customers_served)
	GameState.day = d.get("day", GameState.day)
	GameState.month = d.get("month", GameState.month)
	GameState.year = d.get("year", GameState.year)
	GameState.game_hour = d.get("hour", GameState.game_hour)
	GameState.unlocked_research = []
	for x in d.get("unlocked_research", []): GameState.unlocked_research.append(str(x))
	GameState.unlocked_parts = []
	for x in d.get("unlocked_parts", ["street_tire"]): GameState.unlocked_parts.append(str(x))
	GameState.owned_cars = d.get("owned_cars", GameState.owned_cars)
	GameState.selected_car = d.get("selected_car", GameState.selected_car)
	GameState.installed_parts = d.get("installed_parts", GameState.installed_parts)
	GameState.selected_player_car_id = d.get("selected_player_car_id", GameState.selected_player_car_id)
	GameState.player_car_installed_parts = d.get("player_car_installed_parts", {})
	GameState.knowledge = d.get("knowledge", GameState.knowledge)
	var loaded_research = d.get("active_research", [])
	if loaded_research is Dictionary:
		GameState.active_research = [loaded_research]
	else:
		GameState.active_research = loaded_research
	GameState.registered_races = d.get("registered_races", [])
	GameState.active_order = d.get("active_order", {})
	var loaded_order_parts = d.get("active_order_installed_parts", {})
	if loaded_order_parts is Array:
		GameState.active_order_installed_parts = {}
		for part_id in loaded_order_parts:
			var part = DataManager.parts.get(str(part_id))
			if part != null:
				GameState.active_order_installed_parts[part.get("slot", part.category.to_lower())] = str(part_id)
	else:
		GameState.active_order_installed_parts = loaded_order_parts
	GameState.active_customer_id = d.get("active_customer_id", "")
	GameState.known_customers = d.get("known_customers", {})
	GameState.completed_orders = []
	for x in d.get("completed_orders", []): GameState.completed_orders.append(str(x))
	GameState.emit_signal("stats_changed")
	GameState.add_log("Game dimuat.")
