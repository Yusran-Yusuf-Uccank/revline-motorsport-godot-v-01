extends Node

signal hour_passed
signal day_passed

var speed:int = 1
var timer:float = 0.0
var paused:bool = false

func _process(delta):
	if paused: return
	timer += delta * speed
	while timer >= 1.0:
		timer -= 1.0
		pass_hour()

func pass_hour():
	GameState.game_hour += 1
	emit_signal("hour_passed")
	if GameState.game_hour >= 24:
		GameState.game_hour = 0
		GameState.day += 1
		if GameState.day > 30:
			GameState.day = 1
			GameState.month += 1
		if GameState.month > 12:
			GameState.month = 1
			GameState.year += 1
		emit_signal("day_passed")
	GameState.emit_signal("stats_changed")

func set_speed(v:int):
	speed = v
