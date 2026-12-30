extends Node

const SAVE_PATH: String = "user://save_data.cfg"
const SECTION: String = "customization"

const CHARACTER_ORDER: Array[String] = [
	"hardworking_employee",
	"boss",
	"manager",
	"hr",
	"chill_guy",
]

const CHAIR_ORDER: Array[String] = [
	"office_chair",
	"bean_bag",
	"plastic_stool",
	"short_chair",
	"gaming_chair",
]

const CHARACTERS: Dictionary = {
	"hardworking_employee": {
		"id": "hardworking_employee",
		"name": "Hardworking Employee",
		"description": "\"Hasn't seen sunlight since Q2. Runs purely on lukewarm espresso and looming deadlines.\"",
		"outfit_colors": {
			"shirt": Color(0.95, 0.96, 0.98, 1.0),
			"trousers": Color(0.14, 0.16, 0.21, 1.0),
			"tie": Color(0.18, 0.20, 0.26, 1.0),
			"hair": Color(0.16, 0.12, 0.10, 1.0),
			"skin": Color(0.92, 0.74, 0.62, 1.0),
			"shoes": Color(0.08, 0.08, 0.10, 1.0),
			"accent": Color(0.24, 0.28, 0.34, 1.0),
		},
		"accessory_type": "glasses",
	},
	"boss": {
		"id": "boss",
		"name": "The Boss",
		"description": "\"Calls a 2-hour meeting that could've been an email. Somehow always gets the best parking spot.\"",
		"outfit_colors": {
			"shirt": Color(0.16, 0.18, 0.22, 1.0),
			"trousers": Color(0.12, 0.13, 0.17, 1.0),
			"tie": Color(0.76, 0.12, 0.16, 1.0),
			"hair": Color(0.26, 0.26, 0.29, 1.0),
			"skin": Color(0.90, 0.71, 0.59, 1.0),
			"shoes": Color(0.06, 0.06, 0.07, 1.0),
			"accent": Color(0.88, 0.74, 0.24, 1.0),
		},
		"accessory_type": "sunglasses",
	},
	"manager": {
		"id": "manager",
		"name": "Manager",
		"description": "\"Loves saying 'let's circle back.' Micromanages your drift angle from the passenger seat.\"",
		"outfit_colors": {
			"shirt": Color(0.58, 0.76, 0.94, 1.0),
			"trousers": Color(0.22, 0.24, 0.29, 1.0),
			"tie": Color(0.14, 0.28, 0.52, 1.0),
			"hair": Color(0.28, 0.19, 0.13, 1.0),
			"skin": Color(0.88, 0.69, 0.57, 1.0),
			"shoes": Color(0.22, 0.14, 0.09, 1.0),
			"accent": Color(0.15, 0.68, 0.92, 1.0),
		},
		"accessory_type": "lanyard",
	},
	"hr": {
		"id": "hr",
		"name": "HR",
		"description": "\"Smiles warmly while scheduling a 'quick 5-minute chat' at 4:55 PM on a Friday.\"",
		"outfit_colors": {
			"shirt": Color(0.14, 0.50, 0.52, 1.0),
			"trousers": Color(0.18, 0.20, 0.26, 1.0),
			"tie": Color(0.62, 0.18, 0.28, 1.0),
			"hair": Color(0.36, 0.20, 0.12, 1.0),
			"skin": Color(0.93, 0.76, 0.64, 1.0),
			"shoes": Color(0.10, 0.10, 0.12, 1.0),
			"accent": Color(0.72, 0.22, 0.34, 1.0),
		},
		"accessory_type": "clipboard",
	},
	"chill_guy": {
		"id": "chill_guy",
		"name": "Chill Guy",
		"description": "\"Just a chill guy drifting through corporate chaos. Never checks Slack after 5:00 PM.\"",
		"outfit_colors": {
			"shirt": Color(0.34, 0.42, 0.34, 1.0),
			"trousers": Color(0.24, 0.30, 0.42, 1.0),
			"tie": Color(0.28, 0.34, 0.28, 1.0),
			"hair": Color(0.20, 0.15, 0.11, 1.0),
			"skin": Color(0.89, 0.70, 0.56, 1.0),
			"shoes": Color(0.92, 0.92, 0.94, 1.0),
			"accent": Color(0.92, 0.48, 0.18, 1.0),
		},
		"accessory_type": "headphones",
	},
}

const CHAIRS: Dictionary = {
	"office_chair": {
		"id": "office_chair",
		"name": "Office Chair",
		"description": "\"Standard issue corporate swivel. Reliable, squeaky, and battle-tested.\"",
		"speed_mult": 1.0,
		"drift_grip_mult": 1.0,
		"handling_mult": 1.0,
		"boost_charge_mult": 1.0,
		"seat_height_offset": 0.0,
	},
	"bean_bag": {
		"id": "bean_bag",
		"name": "Bean Bag",
		"description": "\"Zero lumbar support, maximum slide. Good luck steering.\"",
		"speed_mult": 0.92,
		"drift_grip_mult": 0.70,
		"handling_mult": 0.90,
		"boost_charge_mult": 1.15,
		"seat_height_offset": -0.14,
	},
	"plastic_stool": {
		"id": "plastic_stool",
		"name": "Plastic Stool",
		"description": "\"Borrowed from the office canteen. Weighs nothing, turns on a dime.\"",
		"speed_mult": 1.02,
		"drift_grip_mult": 0.85,
		"handling_mult": 1.20,
		"boost_charge_mult": 1.05,
		"seat_height_offset": 0.04,
	},
	"short_chair": {
		"id": "short_chair",
		"name": "Short Chair",
		"description": "\"Suspiciously tiny. Low center of gravity for surgical cornering.\"",
		"speed_mult": 0.98,
		"drift_grip_mult": 1.15,
		"handling_mult": 1.25,
		"boost_charge_mult": 1.0,
		"seat_height_offset": -0.18,
	},
	"gaming_chair": {
		"id": "gaming_chair",
		"name": "Gaming Chair",
		"description": "\"RGB strips scientifically proven to add +15% speed.\"",
		"speed_mult": 1.12,
		"drift_grip_mult": 0.95,
		"handling_mult": 1.05,
		"boost_charge_mult": 1.30,
		"seat_height_offset": 0.03,
	},
}

var selected_character_id: String = "hardworking_employee"
var selected_chair_id: String = "office_chair"


func _ready() -> void:
	load_selection()


func load_selection() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	var saved_char: String = str(config.get_value(SECTION, "selected_character_id", "hardworking_employee"))
	var saved_chair: String = str(config.get_value(SECTION, "selected_chair_id", "office_chair"))
	if CHARACTERS.has(saved_char):
		selected_character_id = saved_char
	if CHAIRS.has(saved_chair):
		selected_chair_id = saved_chair


func save_selection() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value(SECTION, "selected_character_id", selected_character_id)
	config.set_value(SECTION, "selected_chair_id", selected_chair_id)
	config.save(SAVE_PATH)


func select_character(char_id: String) -> void:
	if CHARACTERS.has(char_id):
		selected_character_id = char_id
		save_selection()


func select_chair(chair_id: String) -> void:
	if CHAIRS.has(chair_id):
		selected_chair_id = chair_id
		save_selection()


func get_character_data(char_id: String = "") -> Dictionary:
	var key: String = selected_character_id if char_id.is_empty() else char_id
	return CHARACTERS.get(key, CHARACTERS["hardworking_employee"])


func get_chair_data(chair_id: String = "") -> Dictionary:
	var key: String = selected_chair_id if chair_id.is_empty() else chair_id
	return CHAIRS.get(key, CHAIRS["office_chair"])
