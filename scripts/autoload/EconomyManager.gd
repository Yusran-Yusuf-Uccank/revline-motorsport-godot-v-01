extends Node

func accept_order(order_id:String):
	if GameState.active_order.size() > 0:
		GameState.add_log("Selesaikan order aktif dulu.")
		return
	var order = DataManager.jobs.get(order_id)
	if order == null: return
	var customer = _pick_customer_for_order(order_id)
	if customer.size() == 0:
		GameState.add_log("No customer available for %s." % order.name)
		return
	GameState.active_order = {"id": order_id}
	GameState.active_customer_id = customer.id
	if not GameState.known_customers.has(customer.id):
		GameState.known_customers[customer.id] = {"loyalty": customer.workshop_loyalty}
	GameState.active_order_installed_parts = {}
	GameState.add_log("Order accepted from %s (%s)." % [customer.name, order.name])
	GameState.emit_signal("stats_changed")

func _pick_customer_for_order(order_id:String) -> Dictionary:
	var matches := []
	for customer in DataManager.customers.values():
		if customer.get("customer_type", "") == order_id:
			matches.append(customer)
	if matches.size() == 0:
		return {}
	return matches.pick_random()

func install_part(part_id:String):
	if GameState.active_order.size() == 0:
		GameState.add_log("No active order.")
		return
	var part = DataManager.parts.get(part_id)
	if part == null: return
	var required_research = part.get("required_research", "")
	if required_research != "" and not GameState.unlocked_parts.has(part_id):
		GameState.add_log("Research belum selesai untuk %s." % part.name)
		return
	var slot = part.get("slot", part.category.to_lower())
	if GameState.active_order_installed_parts.get(slot, "") == part_id:
		GameState.add_log("Part already installed.")
		return
	var old_part_id = GameState.active_order_installed_parts.get(slot, "")
	GameState.active_order_installed_parts[slot] = part_id
	if old_part_id != "" and DataManager.parts.has(old_part_id):
		GameState.add_log("Replaced %s with %s" % [DataManager.parts[old_part_id].name, part.name])
	else:
		GameState.add_log("Installed part: %s" % part.name)
	GameState.emit_signal("stats_changed")

func process_regular_customers_daily():
	var income = GameState.regular_customer_income_per_day + (GameState.reputation * 5)
	var rp_gain = GameState.regular_customer_rp_per_day
	GameState.total_regular_customers_served += GameState.regular_customer_level
	GameState.add_cash(income)
	GameState.add_rp(rp_gain)
	GameState.add_log("Regular customers served automatically: +Rp %s, +%s RP" % [income, rp_gain])

func complete_order():
	if GameState.active_order.size() == 0:
		GameState.add_log("Belum ada order aktif.")
		return {}
	var order = DataManager.jobs.get(GameState.active_order.id)
	if order == null: return {}
	var rating = calculate_order_rating(order)
	var cash_reward = int(order.cash_reward * rating / 5.0)
	var rp_reward = int(order.rp_reward * rating / 5.0)
	var reputation_reward = int(rating)
	var feedback_tier = get_feedback_tier(rating)
	var customer = DataManager.customers.get(GameState.active_customer_id, {})
	var loyalty_change = _get_loyalty_change(rating)
	var customer_dialogue = get_customer_dialogue(customer, order, rating)
	GameState.add_cash(cash_reward)
	GameState.add_rp(rp_reward)
	GameState.add_rep(reputation_reward)
	_apply_customer_loyalty(customer, loyalty_change)
	for k in order.get("knowledge_reward", {}).keys():
		GameState.add_knowledge(k, order.knowledge_reward[k])
	if not GameState.completed_orders.has(order.id):
		GameState.completed_orders.append(order.id)
	GameState.add_log("Order completed: Rating %.1f, +Rp %s, +%s RP" % [rating, cash_reward, rp_reward])
	GameState.active_order = {}
	GameState.active_order_installed_parts = {}
	GameState.active_customer_id = ""
	GameState.emit_signal("stats_changed")
	return {
		"order_name": order.name,
		"customer_name": customer.get("name", order.name),
		"customer_personality": customer.get("personality", "unknown"),
		"driving_style": customer.get("driving_style", "unknown"),
		"customer_dialogue": customer_dialogue,
		"feedback_tier": feedback_tier,
		"rating": rating,
		"cash_reward": cash_reward,
		"rp_reward": rp_reward,
		"reputation_reward": reputation_reward,
		"loyalty_change": loyalty_change
	}

func get_feedback_tier(rating:float) -> String:
	if rating >= 4.5:
		return "perfect"
	if rating >= 3.5:
		return "good"
	if rating >= 2.5:
		return "average"
	if rating >= 1.5:
		return "bad"
	return "terrible"

func get_customer_dialogue(customer:Dictionary, order:Dictionary, rating:float) -> String:
	var tier = get_feedback_tier(rating)
	var personality_dialogue = {
		"perfectionist": {
			"perfect": ["This is close to exactly what I wanted. Excellent attention to detail."],
			"good": ["Good work, but I can still feel a few areas that could be refined."],
			"average": ["It is acceptable, but I expected a more precise setup."],
			"bad": ["This setup is not refined enough for me."],
			"terrible": ["This build is far below the level of detail I expected."]
		},
		"technical": {
			"perfect": ["The setup changes are clearly working. The car feels much more balanced."],
			"good": ["The improvement is measurable. Good job."],
			"average": ["Some areas improved, but the setup is not fully optimized."],
			"bad": ["The setup does not match the performance targets."],
			"terrible": ["The build misses the technical requirements completely."]
		},
		"aggressive": {
			"perfect": ["Now that's what I'm talking about. This thing launches hard!"],
			"good": ["Nice. It feels faster and more alive now."],
			"average": ["It's better, but I still want more power."],
			"bad": ["This feels too tame. I expected something stronger."],
			"terrible": ["This is nowhere near aggressive enough for me."]
		},
		"friendly": {
			"perfect": ["Wow, this feels amazing! Thanks for taking care of my car."],
			"good": ["Great work. I'm happy with the improvement."],
			"average": ["It's okay. I appreciate the effort."],
			"bad": ["Sorry, but this doesn't feel quite right."],
			"terrible": ["Sorry, but this build did not meet my expectations."]
		}
	}
	var fallback = {
		"perfect": ["Excellent work. I'm very satisfied with the result."],
		"good": ["Good job. The car feels much better."],
		"average": ["The result is acceptable."],
		"bad": ["I'm not satisfied with this setup."],
		"terrible": ["This build did not meet my expectations."]
	}
	var personality = customer.get("personality", "")
	var dialogue = personality_dialogue.get(personality, order.get("dialogue_feedback", fallback))
	var lines = dialogue.get(tier, fallback[tier])
	if lines.size() == 0:
		lines = fallback[tier]
	return lines.pick_random()

func _get_loyalty_change(rating:float) -> int:
	if rating >= 4.5:
		return 10
	if rating >= 3.5:
		return 5
	if rating >= 2.5:
		return 1
	return -10

func _apply_customer_loyalty(customer:Dictionary, loyalty_change:int):
	if customer.size() == 0: return
	if not GameState.known_customers.has(customer.id):
		GameState.known_customers[customer.id] = {"loyalty": customer.workshop_loyalty}
	var current = GameState.known_customers[customer.id].get("loyalty", customer.workshop_loyalty)
	GameState.known_customers[customer.id]["loyalty"] = clamp(current + loyalty_change, 0, 100)

func get_active_order_preview() -> Dictionary:
	if GameState.active_order.size() == 0:
		return {}
	var order = DataManager.jobs.get(GameState.active_order.id)
	if order == null:
		return {}
	var car = DataManager.cars.get(order.car_id)
	if car == null:
		return {}
	var customer = DataManager.customers.get(GameState.active_customer_id, {})
	var loyalty = 0
	if customer.size() > 0:
		loyalty = GameState.known_customers.get(customer.id, {"loyalty": customer.workshop_loyalty}).get("loyalty", customer.workshop_loyalty)
	var current_stats = RaceManager.calculate_car_stats_with_parts(car, GameState.active_order_installed_parts.values())
	return {
		"order_name": order.name,
		"customer_name": customer.get("name", "Unknown Customer"),
		"customer_personality": customer.get("personality", "unknown"),
		"driving_style": customer.get("driving_style", "unknown"),
		"workshop_loyalty": loyalty,
		"car_name": car.name,
		"current_stats": current_stats,
		"target_stats": order.get("target_stats", {}),
		"recommended_parts": order.get("recommended_parts", []),
		"installed_parts": GameState.active_order_installed_parts,
		"estimated_rating": calculate_order_rating(order)
	}

func calculate_order_rating(order:Dictionary) -> float:
	var car = DataManager.cars.get(order.car_id)
	if car == null:
		return 1.0
	var stats = RaceManager.calculate_car_stats_with_parts(car, GameState.active_order_installed_parts.values())
	var score := 0.0
	var total := 0
	for key in order.get("target_stats", {}).keys():
		total += 1
		var target = max(1.0, float(order.target_stats[key]))
		score += clamp(float(stats.get(key, 0)) / target, 0.0, 1.0)
	for part_id in order.get("recommended_parts", []):
		total += 1
		if GameState.active_order_installed_parts.values().has(part_id):
			score += 1.0
	if total == 0:
		return 3.0
	return clamp(1.0 + (4.0 * score / total), 1.0, 5.0)

func start_research(research_id:String):
	if GameState.unlocked_research.has(research_id):
		GameState.add_log("Research already completed.")
		return
	for active in GameState.active_research:
		if active.id == research_id:
			GameState.add_log("Research sudah berjalan.")
			return
	if GameState.active_research.size() >= GameState.get_research_slots():
		GameState.add_log("Slot research penuh. Upgrade bengkel level 3 untuk 3 slot.")
		return
	var r = DataManager.research.get(research_id)
	if r == null: return
	if not GameState.spend_rp(r.rp_cost): return
	GameState.active_research.append({"id": research_id, "remaining": r.duration_hours})
	GameState.add_log("Research dimulai: %s" % r.name)
	GameState.emit_signal("stats_changed")

func _ready():
	TimeManager.hour_passed.connect(process_research_hour)
	TimeManager.day_passed.connect(process_regular_customers_daily)

func process_research_hour():
	var completed := []
	for active in GameState.active_research:
		active.remaining -= 1
		if active.remaining <= 0:
			completed.append(active)
	for active in completed:
		GameState.active_research.erase(active)
		var id = active.id
		if not GameState.unlocked_research.has(id):
			GameState.unlocked_research.append(id)
			_apply_research_effect(id)
			for part_id in DataManager.research[id].get("unlocks_parts", []):
				if not GameState.unlocked_parts.has(part_id):
					GameState.unlocked_parts.append(part_id)
			GameState.add_log("Research completed: %s" % DataManager.research[id].name)
	if completed.size() > 0:
		GameState.emit_signal("stats_changed")

func _apply_research_effect(research_id:String):
	var research = DataManager.research.get(research_id)
	if research == null: return
	var effects = research.get("effects", {})
	if effects.has("workshop_level"):
		GameState.workshop_level = max(GameState.workshop_level, int(effects.workshop_level))
		GameState.add_log("Workshop naik ke level %s." % GameState.workshop_level)
