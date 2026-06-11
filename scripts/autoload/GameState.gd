extends Node

signal stats_changed
signal log_added(text: String)

var cash: int = 25000
var rp: int = 20
var reputation: int = 0
var country: String = "Japan"
var workshop_focus: String = "Balanced"
var workshop_level: int = 1
var regular_customer_level: int = 1
var regular_customer_income_per_day: int = 500
var regular_customer_rp_per_day: int = 1
var regular_customer_rating: float = 3.5
var total_regular_customers_served: int = 0
var day: int = 1
var month: int = 1
var year: int = 2026
var game_hour: int = 8

var unlocked_research: Array[String] = []
var unlocked_parts: Array[String] = ["street_tire"]
var owned_cars: Array = ["falcon_e1"]
var selected_car: String = "falcon_e1"
var installed_parts := {}
var selected_player_car_id: String = "falcon_e1"
var player_car_installed_parts := {}
var knowledge := {"engine":0,"ecu":0,"rally":0,"gt":0,"drag":0,"drift":0,"touring":0,"suspension":0}
var active_research: Array = []
var registered_races: Array = []
var active_order: Dictionary = {}
var active_order_installed_parts := {}
var active_customer_id: String = ""
var known_customers := {}
var completed_orders: Array[String] = []

func get_research_slots() -> int:
	if workshop_level >= 3:
		return 3
	return 2

func add_cash(amount:int):
	cash += amount
	emit_signal("stats_changed")

func add_rp(amount:int):
	rp += amount
	emit_signal("stats_changed")

func add_rep(amount:int):
	reputation += amount
	emit_signal("stats_changed")

func add_knowledge(key:String, amount:int):
	knowledge[key] = knowledge.get(key, 0) + amount
	emit_signal("stats_changed")

func spend_cash(amount:int) -> bool:
	if cash < amount:
		add_log("Cash tidak cukup.")
		return false
	cash -= amount
	emit_signal("stats_changed")
	return true

func spend_rp(amount:int) -> bool:
	if rp < amount:
		add_log("RP tidak cukup.")
		return false
	rp -= amount
	emit_signal("stats_changed")
	return true

func add_log(text:String):
	emit_signal("log_added", text)

func reset_game():
	cash = 25000
	rp = 20
	reputation = 0
	workshop_level = 1
	regular_customer_level = 1
	regular_customer_income_per_day = 500
	regular_customer_rp_per_day = 1
	regular_customer_rating = 3.5
	total_regular_customers_served = 0
	day = 1
	month = 1
	year = 2026
	game_hour = 8
	unlocked_research.clear()
	unlocked_parts = ["street_tire"]
	owned_cars = ["falcon_e1"]
	selected_car = "falcon_e1"
	installed_parts = {}
	selected_player_car_id = "falcon_e1"
	player_car_installed_parts = {}
	active_research = []
	registered_races = []
	active_order = {}
	active_order_installed_parts = {}
	active_customer_id = ""
	known_customers = {}
	completed_orders = []
	knowledge = {"engine":0,"ecu":0,"rally":0,"gt":0,"drag":0,"drift":0,"touring":0,"suspension":0}
	emit_signal("stats_changed")
