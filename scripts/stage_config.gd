class_name StageConfig
extends RefCounted

enum StageId {
	CORPORATE = 0,
	RETRO_90S = 1,
	BACKROOMS = 2,
}

static var selected_stage: int = 0
static var skip_menu_on_load: bool = false


static func get_stage_count() -> int:
	return 5


static func get_stage_info(stage_id: int) -> Dictionary:
	match stage_id:
		1:
			return {
				"id": 1,
				"visual_theme": StageId.CORPORATE,
				"title": "TRACK 2: DRIFT APEX",
				"short_title": "DRIFT APEX",
				"traits": "CURVES • HAIRPINS • GRIND RAILS",
				"trait_color": Color(0.22, 0.88, 1.0, 1.0),
				"subtitle": "90°/135° Sweepers & Dual Rail Corners",
				"fog_color": Color(0.28, 0.36, 0.44, 1.0),
				"ambient_energy": 0.17,
				"speed_mult": 1.06,
				"hazard_rate": 0.22,
				"deadline_start": 120.0,
				"ceiling_y": 4.2,
			}
		2:
			return {
				"id": 2,
				"visual_theme": StageId.CORPORATE,
				"title": "TRACK 3: SKYLINE STUNTS",
				"short_title": "SKYLINE STUNTS",
				"traits": "MEGA JUMPS • GLASS • RAMPS",
				"trait_color": Color(0.98, 0.72, 0.16, 1.0),
				"subtitle": "Double Sky Jumps, Mezzanines & Boardroom",
				"fog_color": Color(0.36, 0.39, 0.45, 1.0),
				"ambient_energy": 0.18,
				"speed_mult": 1.08,
				"hazard_rate": 0.18,
				"deadline_start": 120.0,
				"ceiling_y": 4.2,
			}
		3:
			return {
				"id": 3,
				"visual_theme": StageId.RETRO_90S,
				"title": "TRACK 4: HAZARD GAUNTLET",
				"short_title": "HAZARD GAUNTLET",
				"traits": "OBSTACLES • SLIDES • WASHROOM",
				"trait_color": Color(0.98, 0.42, 0.32, 1.0),
				"subtitle": "90s IT Obstacles, Narrow Chokes & Leaks",
				"fog_color": Color(0.38, 0.37, 0.34, 1.0),
				"ambient_energy": 0.16,
				"speed_mult": 1.12,
				"hazard_rate": 0.95,
				"deadline_start": 120.0,
				"ceiling_y": 4.2,
			}
		4:
			return {
				"id": 4,
				"visual_theme": StageId.BACKROOMS,
				"title": "TRACK 5: COASTER ARCHIVE",
				"short_title": "COASTER ARCHIVE",
				"traits": "STEEP DROPS • VALLEYS • 360° VENT",
				"trait_color": Color(0.35, 0.94, 0.52, 1.0),
				"subtitle": "Double Roller-Coaster Slopes & HVAC Shaft",
				"fog_color": Color(0.42, 0.39, 0.28, 1.0),
				"ambient_energy": 0.15,
				"speed_mult": 1.18,
				"hazard_rate": 0.45,
				"deadline_start": 120.0,
				"ceiling_y": 3.8,
			}
		_:
			return {
				"id": 0,
				"visual_theme": StageId.CORPORATE,
				"title": "TRACK 1: CORPORATE GP",
				"short_title": "CORPORATE GP",
				"traits": "ALL SECTIONS • BALANCED TOUR",
				"trait_color": Color(0.55, 0.88, 1.0, 1.0),
				"subtitle": "Every Section in One Complete Circuit",
				"fog_color": Color(0.33, 0.36, 0.40, 1.0),
				"ambient_energy": 0.16,
				"speed_mult": 1.0,
				"hazard_rate": 0.34,
				"deadline_start": 120.0,
				"ceiling_y": 4.2,
			}
