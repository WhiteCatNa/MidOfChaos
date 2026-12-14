extends "test_art_contract.gd"
## Check each hand-pixelled elevation and prop at native resolution, including
## the visual difference between the quoted plan and completed greenhouse.
func _initialize() -> void:
	var palette := {}
	for value: String in preload("res://Art.gd").PIXEL_PALETTE:
		var color := Color(value)
		palette[(color.r8 << 16) | (color.g8 << 8) | color.b8] = true
	var workshop := preload("res://CoastWorkshop.gd").new()
	for part: String in ["front", "table", "timber", "model", "back"]:
		var variants: Array[PackedByteArray] = []
		var count := 4 if part == "front" else 2 if part == "table" else 1
		for variant: int in count:
			var tex: Texture2D = workshop.picture(part, variant)
			check_pixels(tex, "workshop %s %d" % [part, variant], palette)
			if not tex: continue
			check(tex == workshop.picture(part, variant), "cached texture " + part)
			var raw := tex.get_image().get_data()
			check(not variants.has(raw), "unique appearance " + part)
			variants.append(raw)
			if part == "front":
				check(tex.get_size() == Vector2(86, 60) and tex.get_image().get_used_rect().end.y == 60, "street baseline")
	print("COAST_VENUES checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
