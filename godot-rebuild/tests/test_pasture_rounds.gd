extends "coast_journey.gd"

func animal(row: Dictionary) -> Dictionary:
	for current: Dictionary in snap().husbandry.animals:
		if row.index == current.index and row.area_id == current.area_id: return current
	return {}

func check_hud(step: String) -> void:
	game.camera.force_update_scroll()
	var t := root.get_canvas_transform()
	var dock: Control = game.ui._hotbar[0].get_parent().get_parent()
	var nav: Array[Control] = [dock, game.ui._hotbar_names, game.ui._camera_button, game.ui._pasture_entry]
	for control: Control in nav:
		if not control.visible: continue
		var bounds := control.get_global_rect()
		check(not bounds.has_point(t * Vector2(snap().player)), step + " player clear of " + control.name)
		for row: Dictionary in snap().husbandry.animals:
			var sprite := Rect2(t * (row.pos - Vector2(5, 10)), Vector2(40, 40))
			check(not bounds.intersects(sprite), step + " " + row.name + " clear of " + control.name)

func scenario() -> void:
	var dock: Control = game.ui._hotbar[0].get_parent().get_parent()
	var baseline := dock.get_global_rect()
	walk(place("coop"))
	await key(KEY_H)
	if not check(game.ui.modal_kind() == "animals" and not game.ui._animal_release.disabled, "release at coop"): return
	await click(game.ui._animal_release)
	await key(KEY_ESCAPE)
	var rows: Array = snap().husbandry.animals
	if not check(rows.size() == 10, "all starter animals appear outside"): return
	check_hud("gate")
	for row: Dictionary in rows:
		var q := walk(row.pos)
		if not check(q.kind == 35 and snap().husbandry.focused_area == row.area_id and q.index == row.index, "exact prompt " + row.name): return
		check_hud(row.name)
		await key(KEY_E)
		var after := animal(row)
		if not check(not after.is_empty(), "same animal on pasture"): return
		check(after.petted and after.fed and not after.produce_ready, "care reaches " + row.name)
		check(after.pos == row.pos, "no jumping during care")
	await click(game.ui._hotbar[5])
	check(snap().hotbar == 5, "lifted inventory slot can be clicked")
	await click(game.ui._camera_button)
	check(not game.ui._hud.is_visible_in_tree(), "photo frees screen")
	await key(KEY_ESCAPE)
	check(game.ui._hud.is_visible_in_tree(), "restore HUD")
	walk(place("barn"))
	await key(KEY_H)
	if not check(not game.ui._animal_recall.disabled, "can recall from other door"): return
	await click(game.ui._animal_recall)
	await key(KEY_ESCAPE)
	check(snap().husbandry.animals.is_empty(), "entire herd back inside")
	walk(place("home"))
	check(dock.get_global_rect() == baseline, "ordinary dock restored exactly")
	var stone := walk(place("quarry"))
	check(not stone.title.is_empty(), "reach southern quarry")
	check(not game.ui._prompt.get_global_rect().intersects(game.ui._controls_pill.get_global_rect()), "quarry prompt clear of control help")
	check_hud("east")
