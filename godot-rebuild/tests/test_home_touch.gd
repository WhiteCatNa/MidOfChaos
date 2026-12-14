extends "test_village_touch.gd"
## Start with the player's actual first cabin. A picture may be taller
## than a prompt circle. Query the rendered ink and use ordinary controls.

const FIXTURES := [
	[Vector2(98,36),Vector2(108,40),"电视机",""],
	[Vector2(114,28),Vector2(112,40),"灶台","cook"],
	[Vector2(46,57),Vector2(48,64),"猫",""],
	[Vector2(136,33),Vector2(128,40),"工作台","craft"],
	[Vector2(72,44),Vector2(72,52),"外婆的手账","journal"],
	[Vector2(126,57),Vector2(128,64),"木箱",""],
	[Vector2(36,24),Vector2(36,40),"床","sleep"]
]

func _at_door() -> void:
	game.ui.close_modal()
	game._clear_route()
	game.bridge.new_game(20261106)
	game._refresh()
	await go("home","home")
	await process_frame
	await process_frame

func _effect(piece: Array) -> void:
	var s:=snap()
	var label: String=piece[2]
	check(s.prompt.title==label and s.prompt.pos==piece[1],"native prompt "+label)
	check(game.ui.modal_kind()==piece[3],"correct screen "+label)
	match label:
		"电视机": check(game.ui._notice_text.text.begins_with("电视说"),"forecast, not journal")
		"猫":
			check(s.pet_today and s.pet_position==piece[1],"actual pat")
			var began: float=game.world_view._pet_at
			check(began>=0,"success triggers the animation")
			await key(KEY_E)
			check(began==game.world_view._pet_at,"second pat does not replay it")
		"木箱": check("箱" in game.ui._notice_text.text,"put away a tool")

func scenario() -> void:
	for piece: Array in FIXTURES:
		await _at_door()
		var p: Vector2=piece[0]
		var label: String=piece[2]
		check(game.world_view.fixture_at(p)==piece[1],"top pixel "+label)
		var target: Dictionary=game._query_click_target(p)
		check(target.get("title")==label and target.get("pos")==piece[1],"pointer target "+label)
		await point(p)
		await process_frame
		check(snap().player.distance_to(piece[1])>=7.5,"stand clear "+label)
		await _effect(piece)
		await _at_door()
		var prompt:=walk(piece[1])
		check(prompt.title==label,"keyboard approach "+label)
		await key(KEY_E)
		await _effect(piece)
	print("CABIN controls=2 pieces=",FIXTURES.size())
