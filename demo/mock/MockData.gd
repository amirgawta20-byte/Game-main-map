extends RefCounted
class_name MockData
## DEMO ONLY. Delete this folder when copying res://ui into the game.
## Every record is marked mock=true so the UI can show a preview banner.

static func profile() -> Dictionary:
	return {
		"mock": true,
		"user_id": "demo-shadow",
		"name": "ShadowWarrior",
		"level": 12,
		"xp": 420,
		"xp_max": 1000,
		"kills": 248,
		"deaths": 132,
		"naira": 5420,
		"diamonds": 120,
		"history": [
			{"map": "Lagos Compound", "result": "Victory", "score": "50-42"},
			{"map": "Village Outskirts", "result": "Defeat", "score": "38-50"},
			{"map": "Lagos Compound", "result": "Victory", "score": "50-31"},
		],
	}

static func operators() -> Array:
	return [
		{
			"id": "ng_fade",
			"name": "Fade",
			"role": "Infiltrator",
			"motto": "Gone before they count the bodies.",
			"color": "#1c2418",
			"portrait": "res://ui/assets/operators/fade.jpg",
			"mock": true,
			"ability": {
				"id": "dust_veil",
				"name": "Dust Veil",
				"duration": 3.2,
				"cooldown": 80.0,
				"hp_below": 50,
				"enemies_more_than": 2,
				"range_m": 4.0,
				"summary": "Invisible for 3.2s when HP is under 50 and more than 2 enemies are within 4 m. Resets in 80s.",
			},
		},
		{"id": "ng_rifle", "name": "Nigerian Soldier", "role": "Assault", "motto": "Discipline builds victory.", "color": "#3d4f28", "mock": true},
		{"id": "ng_recon", "name": "Female Operative", "role": "Recon", "motto": "See them before they see you.", "color": "#2c4034", "mock": true},
		{"id": "ng_sniper", "name": "Sniper", "role": "Marksman", "motto": "One shot, one street.", "color": "#3a3424", "mock": true},
		{"id": "ng_eng", "name": "Engineer", "role": "Support", "motto": "Keep the lane open.", "color": "#24343a", "mock": true},
	]

static func loadout() -> Dictionary:
	return {
		"mock": true,
		"primary": "M4A1",
		"secondary": "P226",
		"grenade": "Frag",
		"equipment": "Medkit",
		"weapons": [
			{"id": "M4A1", "name": "M4A1", "slot": "primary", "damage": 62, "accuracy": 70, "range": 68, "fire_rate": 74, "mobility": 60, "mock": true},
			{"id": "AKM", "name": "AK Rifle", "slot": "primary", "damage": 74, "accuracy": 58, "range": 64, "fire_rate": 62, "mobility": 54, "mock": true},
			{"id": "P226", "name": "Sidearm", "slot": "secondary", "damage": 40, "accuracy": 66, "range": 28, "fire_rate": 50, "mobility": 80, "mock": true},
			{"id": "Frag", "name": "Frag", "slot": "grenade", "damage": 90, "accuracy": 30, "range": 40, "fire_rate": 10, "mobility": 50, "mock": true},
			{"id": "Medkit", "name": "Medkit", "slot": "equipment", "damage": 0, "accuracy": 0, "range": 0, "fire_rate": 0, "mobility": 40, "mock": true},
		],
	}

static func friends() -> Array:
	return [
		{"id": "f1", "name": "NaijaSniper", "level": 18, "status": "Ready", "role": "32 ms", "mock": true},
		{"id": "f2", "name": "LagosSniper", "level": 9, "status": "Ready", "role": "41 ms", "mock": true},
		{"id": "f3", "name": "Comrade_7", "level": 14, "status": "Offline", "role": "—", "mock": true},
	]

static func lobby() -> Dictionary:
	return {
		"mock": true,
		"open": true,
		"mode": "TEAM DEATHMATCH",
		"map": "Lagos Compound",
		"capacity": 10,
		"players": [
			{"name": "ShadowWarrior", "level": 12, "status": "Ready", "role": "You", "mock": true},
			{"name": "NaijaSniper", "level": 18, "status": "Ready", "role": "32 ms", "mock": true},
			{"name": "LagosSniper", "level": 9, "status": "Ready", "role": "41 ms", "mock": true},
			{"name": "BabaNaga", "level": 21, "status": "Ready", "role": "28 ms", "mock": true},
			{"name": "FireBoi", "level": 7, "status": "Ready", "role": "55 ms", "mock": true},
		],
		"chat": [
			{"name": "NaijaSniper", "text": "Let's go."},
			{"name": "LagosSniper", "text": "Cover me on the roof."},
		],
	}

static func hud() -> Dictionary:
	return {
		"mock": true,
		"in_match": true,
		"map": "Lagos Compound",
		"mode": "TDM",
		"ally": 32,
		"enemy": 28,
		"time": "04:18",
		"health": 86,
		"mag": 30,
		"reserve": 120,
		"objective": "Hold the compound",
		"feed": ["NaijaSniper eliminated Raptor", "You spotted an enemy"],
	}
