extends RefCounted
class_name DailyChallenge

const Rules := preload("res://scripts/game_rules.gd")

# The challenge is pure: local date -> same environment, AI style and seed all day.
static func for_date(date: String = "") -> Dictionary:
	if date.is_empty():
		var d := Time.get_date_dict_from_system()
		date = "%04d-%02d-%02d" % [d.year, d.month, d.day]
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash("magic-formation-daily|" + date))
	var environment: String = Rules.ENVIRONMENTS[rng.randi_range(0, Rules.ENVIRONMENTS.size() - 1)]
	var style: String = Rules.AI_STYLES[rng.randi_range(0, Rules.AI_STYLES.size() - 1)]
	var seed_value := rng.randi_range(1, 2147483646)
	return {"date": date, "environment": environment, "ai_style": style, "seed": seed_value}

static func for_today() -> Dictionary:
	return for_date()
