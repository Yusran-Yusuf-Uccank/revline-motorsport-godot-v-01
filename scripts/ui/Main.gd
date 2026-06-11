extends Control

@onready var stats = $Root/Sidebar/Stats
@onready var job_list = $Root/Tabs/Workshop/JobList
@onready var research_list = $Root/Tabs/Research/ResearchList
@onready var active_research = $Root/Tabs/Research/ActiveResearch
@onready var car_stats = $Root/Tabs/"Car Build"/CarStats
@onready var part_list = $Root/Tabs/"Car Build"/PartList
@onready var race_list = $Root/Tabs/Race/RaceList
@onready var log_box = $Root/Log

var workshop_scroll_position := 0

func _ready():
	_apply_temp_style()
	GameState.stats_changed.connect(refresh_all)
	GameState.log_added.connect(add_log)
	$Root/Sidebar/SpeedRow/X1.pressed.connect(func(): TimeManager.set_speed(1))
	$Root/Sidebar/SpeedRow/X2.pressed.connect(func(): TimeManager.set_speed(2))
	$Root/Sidebar/SpeedRow/X4.pressed.connect(func(): TimeManager.set_speed(4))
	$Root/Sidebar/SpeedRow/X8.pressed.connect(func(): TimeManager.set_speed(8))
	$Root/Sidebar/Save.pressed.connect(SaveManager.save_game)
	$Root/Sidebar/Load.pressed.connect(SaveManager.load_game)
	_build_job_buttons()
	_build_research_buttons()
	_build_race_buttons()
	refresh_all()
	add_log("Prototype siap. Mulai dari bengkel kecil.")

func _apply_temp_style():
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.067, 0.067, 0.067, 0.80)
	panel_style.corner_radius_top_left = 14
	panel_style.corner_radius_top_right = 14
	panel_style.corner_radius_bottom_left = 14
	panel_style.corner_radius_bottom_right = 14
	panel_style.content_margin_left = 10
	panel_style.content_margin_top = 10
	panel_style.content_margin_right = 10
	panel_style.content_margin_bottom = 10
	var button_style := StyleBoxFlat.new()
	button_style.bg_color = Color(0.85, 0.60, 0.13, 1.0)
	button_style.corner_radius_top_left = 10
	button_style.corner_radius_top_right = 10
	button_style.corner_radius_bottom_left = 10
	button_style.corner_radius_bottom_right = 10
	var button_hover := button_style.duplicate()
	button_hover.bg_color = Color(0.94, 0.72, 0.23, 1.0)
	var button_pressed := button_style.duplicate()
	button_pressed.bg_color = Color(0.62, 0.38, 0.08, 1.0)
	stats.add_theme_stylebox_override("normal", panel_style)
	log_box.add_theme_stylebox_override("normal", panel_style)
	$Root/Tabs.add_theme_stylebox_override("panel", panel_style)
	_apply_temp_style_recursive(self, button_style, button_hover, button_pressed)

func _apply_temp_style_recursive(node:Node, button_style:StyleBoxFlat, button_hover:StyleBoxFlat, button_pressed:StyleBoxFlat):
	if node is Button:
		node.add_theme_stylebox_override("normal", button_style)
		node.add_theme_stylebox_override("hover", button_hover)
		node.add_theme_stylebox_override("pressed", button_pressed)
		node.add_theme_color_override("font_color", Color(0.05, 0.05, 0.05, 1.0))
		node.add_theme_color_override("font_hover_color", Color(0.02, 0.02, 0.02, 1.0))
	elif node is Label:
		node.add_theme_color_override("font_color", Color(0.96, 0.96, 0.96, 1.0))
	for child in node.get_children():
		_apply_temp_style_recursive(child, button_style, button_hover, button_pressed)

func refresh_all():
	stats.text = "[b]Cash:[/b] Rp %s\n[b]RP:[/b] %s\n[b]Reputation:[/b] %s\n[b]Date:[/b] %02d/%02d/%d %02d:00\n[b]Speed:[/b] x%s\n[b]Country:[/b] %s\n[b]Focus:[/b] %s\n[b]Workshop Lv:[/b] %s\n[b]Research Slots:[/b] %s/%s\n[b]Regular Service Income/day:[/b] Rp %s\n[b]Regular RP/day:[/b] %s\n[b]Total Regular Customers Served:[/b] %s" % [GameState.cash, GameState.rp, GameState.reputation, GameState.day, GameState.month, GameState.year, GameState.game_hour, TimeManager.speed, GameState.country, GameState.workshop_focus, GameState.workshop_level, GameState.active_research.size(), GameState.get_research_slots(), GameState.regular_customer_income_per_day + (GameState.reputation * 5), GameState.regular_customer_rp_per_day, GameState.total_regular_customers_served]
	if GameState.active_research.size() > 0:
		var lines := []
		for active in GameState.active_research:
			var r = DataManager.research.get(active.id)
			if r != null:
				lines.append("%s (%s hours left)" % [r.name, active.remaining])
		active_research.text = "Active:\n" + "\n".join(lines)
	else:
		active_research.text = "No active research"
	_refresh_car()
	_build_job_buttons()
	_build_research_buttons()
	_build_race_buttons()
	_apply_temp_style()

func _build_job_buttons():
	_store_workshop_scroll_position()
	_clear_container(job_list)
	if GameState.active_order.size() > 0:
		var preview = EconomyManager.get_active_order_preview()
		if preview.size() > 0:
			var scroll := ScrollContainer.new()
			scroll.custom_minimum_size = Vector2(0, 360)
			scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
			job_list.add_child(scroll)
			scroll.set_deferred("scroll_vertical", workshop_scroll_position)

			var content := VBoxContainer.new()
			content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll.add_child(content)

			var label := Label.new()
			label.text = _format_order_preview(preview)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			content.add_child(label)

			var parts_label := Label.new()
			parts_label.text = "Available Parts for Customer Car:"
			content.add_child(parts_label)
			for part in DataManager.get_unlocked_parts():
				var install := Button.new()
				install.text = "Install to Customer Car: %s" % part.name
				install.pressed.connect(func(pid=part.id): EconomyManager.install_part(pid))
				content.add_child(install)

			var complete := Button.new()
			complete.text = "Complete Order (%.1f/5)" % preview.estimated_rating
			complete.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			complete.pressed.connect(_complete_active_order)
			job_list.add_child(complete)
		return
	workshop_scroll_position = 0
	for job in DataManager.jobs.values():
		var b := Button.new()
		b.text = "%s | %s | Reward Rp%s +%s RP" % [job.name, DataManager.cars[job.car_id].name, job.cash_reward, job.rp_reward]
		b.pressed.connect(func(jid=job.id): EconomyManager.accept_order(jid))
		job_list.add_child(b)

func _store_workshop_scroll_position():
	for child in job_list.get_children():
		if child is ScrollContainer:
			workshop_scroll_position = child.scroll_vertical
			return

func _clear_container(container:Container):
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _format_order_preview(preview:Dictionary) -> String:
	var text := "Customer:\n%s\n\nPersonality:\n%s\n\nDriving Style:\n%s\n\nLoyalty:\n%s / 100\n\nOrder:\n%s\n\nCustomer Car:\n%s\n\nTarget Stats:\n" % [preview.customer_name, preview.customer_personality.capitalize(), preview.driving_style.capitalize(), preview.workshop_loyalty, preview.order_name, preview.car_name]
	for key in preview.target_stats.keys():
		text += "- %s: %s / %s\n" % [key.capitalize(), int(preview.current_stats.get(key, 0)), preview.target_stats[key]]
	text += "\nRecommended Parts:\n"
	for part_id in preview.recommended_parts:
		text += "- %s\n" % _get_part_name(part_id)
	text += "\nInstalled Customer Parts (%s):\n" % preview.installed_parts.size()
	if preview.installed_parts.size() == 0:
		text += "- None\n"
	else:
		for slot in preview.installed_parts.keys():
			text += "%s: %s\n" % [str(slot).capitalize(), _get_part_name(preview.installed_parts[slot])]
	text += "\nEstimated Rating: %.1f / 5" % preview.estimated_rating
	return text

func _get_part_name(part_id) -> String:
	var part = DataManager.parts.get(part_id)
	if part == null:
		return part_id
	return part.name

func _complete_active_order():
	var result = EconomyManager.complete_order()
	if result.size() == 0:
		return
	_show_order_result(result)

func _show_order_result(result:Dictionary):
	var popup := AcceptDialog.new()
	popup.title = "Customer Feedback"
	popup.dialog_text = "%s — %s / %s\n\n\"%s\"\n\n---\n\nRating: %.1f / 5\nCash Reward: +Rp %s\nRP Reward: +%s\nReputation: +%s\nLoyalty: %s" % [result.customer_name, result.customer_personality.capitalize(), result.driving_style.capitalize(), result.customer_dialogue, result.rating, result.cash_reward, result.rp_reward, result.reputation_reward, _format_signed_int(result.loyalty_change)]
	var dialog_style := StyleBoxFlat.new()
	dialog_style.bg_color = Color(0.067, 0.067, 0.067, 0.94)
	dialog_style.border_color = Color(0.85, 0.60, 0.13, 1.0)
	dialog_style.border_width_left = 2
	dialog_style.border_width_top = 2
	dialog_style.border_width_right = 2
	dialog_style.border_width_bottom = 2
	dialog_style.corner_radius_top_left = 16
	dialog_style.corner_radius_top_right = 16
	dialog_style.corner_radius_bottom_left = 16
	dialog_style.corner_radius_bottom_right = 16
	popup.add_theme_stylebox_override("panel", dialog_style)
	popup.confirmed.connect(popup.queue_free)
	add_child(popup)
	popup.popup_centered(Vector2i(560, 360))

func _format_signed_int(value:int) -> String:
	if value >= 0:
		return "+%s" % value
	return str(value)

func _build_research_buttons():
	for child in research_list.get_children(): child.queue_free()
	for r in DataManager.research.values():
		var b := Button.new()
		var status = _get_research_status(r.id)
		if status == "Available" and GameState.rp < r.rp_cost:
			status = "Not Enough RP"
		b.text = "%s | %s RP | %sh | %s" % [r.name, r.rp_cost, r.duration_hours, status]
		b.disabled = status == "Completed" or status == "In Progress" or status == "Not Enough RP"
		b.pressed.connect(func(rid=r.id): EconomyManager.start_research(rid))
		research_list.add_child(b)

func _get_research_status(research_id:String) -> String:
	if GameState.unlocked_research.has(research_id):
		return "Completed"
	for active in GameState.active_research:
		if active.id == research_id:
			return "In Progress"
	return "Available"

func _build_race_buttons():
	for child in race_list.get_children(): child.queue_free()
	var b := Button.new()
	b.text = "Enter Local Rally"
	b.pressed.connect(_enter_local_rally)
	race_list.add_child(b)

func _refresh_car():
	var car = DataManager.cars[GameState.selected_player_car_id]
	var final_stats = RaceManager.calculate_car_stats_with_parts(car, GameState.player_car_installed_parts.values())
	var txt = "[b]Player Race Car Build[/b]\n[b]%s[/b] (%s, %s)\n" % [car.name, car.category, car.drivetrain]
	txt += "\nInstalled Player Parts:\n"
	if GameState.player_car_installed_parts.size() == 0:
		txt += "None\n"
	else:
		for slot in GameState.player_car_installed_parts.keys():
			txt += "%s: %s\n" % [str(slot).capitalize(), _get_part_name(GameState.player_car_installed_parts[slot])]
	txt += "\nFinal Stats:\n"
	for k in final_stats.keys():
		txt += "%s: %s\n" % [k.capitalize(), int(final_stats[k])]
	car_stats.text = txt
	for child in part_list.get_children(): child.queue_free()
	var note := Label.new()
	note.text = "Player Race Car Build\nCustomer order parts are installed from Workshop."
	part_list.add_child(note)
	for part in DataManager.get_unlocked_parts():
		var b := Button.new()
		b.text = "Install to Race Car: %s" % part.name
		b.pressed.connect(func(pid=part.id): RaceManager.install_player_part(pid))
		part_list.add_child(b)

func _calculate_car_stats(car:Dictionary) -> Dictionary:
	return RaceManager.calculate_car_stats(car)

func _enter_local_rally():
	var result = RaceManager.enter_local_rally()
	if result.size() == 0:
		return
	var popup := AcceptDialog.new()
	popup.title = "Local Rally Result"
	popup.dialog_text = "Car:\n%s\n\nScore:\n%.1f\n\nResult:\n%s\n\nRewards:\n+Rp %s\n+%s RP\n+%s Reputation" % [result.car_name, result.score, result.result, result.cash_reward, result.rp_reward, result.reputation_reward]
	popup.confirmed.connect(popup.queue_free)
	add_child(popup)
	popup.popup_centered(Vector2i(460, 320))

func add_log(text:String):
	log_box.text = "%s\n%s" % [text, log_box.text]
