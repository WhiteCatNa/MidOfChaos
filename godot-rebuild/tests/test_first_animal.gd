extends "coast_journey.gd"

func dinosaur() -> Dictionary:
	for animal: Dictionary in snap().husbandry.animals:
		if animal.name == "恐龙": return animal
	return {}

func notices() -> Array[String]:
	var result: Array[String] = []
	var last := ""
	for i: int in 260:
		game._process(0.1)
		game.ui._process(0.1)
		var current: String = game.ui._notice_text.text if game.ui._notice.visible else ""
		if current != last and not current.is_empty(): result.append(current)
		last = current
		if game._toast_queue.is_empty() and current.is_empty(): break
	return result

func scenario() -> void:
	if not await go("barn", "barn"): return
	var animal := dinosaur()
	if not check(not animal.is_empty(), "starter dinosaur still present"): return
	check(not animal.fed and not animal.petted, "new animal still needs care")
	check("成就：恐龙" not in notices(), "no discovery just by entering")
	if not check(walk(animal.pos).kind == 35, "reach the animal from the door"): return
	await key(KEY_E)
	var cared := dinosaur()
	check(cared.fed and cared.petted and cared.mood > animal.mood, "first E feeds and pets")
	var first := notices()
	check(first.count("成就：恐龙") == 1, "recognize hands-on care once " + str(first))
	await key(KEY_E)
	check(dinosaur().mood == cared.mood and "成就：恐龙" not in notices(), "repeated E cannot earn more")
	if not check(game.bridge.save_game().ok and game.bridge.load_game().ok, "save and return"): return
	game._refresh()
	check(dinosaur().petted and dinosaur().mood == cared.mood, "care persists")
	await key(KEY_E)
	check("成就：恐龙" not in notices(), "reload does not award again")
	if not await back() or not await night() or not await go("barn", "barn"): return
	animal = dinosaur()
	if not check(not animal.is_empty(), "dinosaur still in barn"): return
	if not check(walk(animal.pos).kind == 35, "second day walk"): return
	await key(KEY_E)
	check(dinosaur().petted and "成就：恐龙" not in notices(), "next day can earn affection, no second notice")
