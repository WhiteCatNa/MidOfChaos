extends "coast_journey.gd"

func scenario() -> void:
	var ui: CanvasLayer = game.ui
	var p: Button = ui._objective_toggle
	var s := snap()
	if not check(ui._objective_panel.visible and p.is_visible_in_tree(), "visible by default"): return
	await click(p)
	check(not ui._objective_panel.visible and p.is_visible_in_tree() and "目标" in p.text, "mouse collapse keeps a way back")
	check(game.route.is_empty() and snap().player == s.player, "no walk underneath button")
	await key(KEY_O)
	check(ui._objective_panel.visible and "隐藏" in p.text, "keyboard restore after click")
	await key(KEY_O)
	await key(KEY_M)
	check(ui.modal_kind()=="map" and not p.is_visible_in_tree(), "toggle out of chart")
	await key(KEY_ESCAPE)
	game._refresh()
	check(not ui._objective_panel.visible and p.visible, "remember location on closing map")
	await click(p)
	check(ui._objective_panel.visible and game.route.is_empty(), "mouse restore without route")
	await key(KEY_TAB)
	check(ui.modal_kind()=="bag" and not p.is_visible_in_tree(), "toggle out of basket")
	await key(KEY_ESCAPE)
	await key(KEY_O)
	ui.show_progress_guard("quit")
	check(not p.is_visible_in_tree(), "no HUD action under the save guard")
	ui.close_progress_guard()
	game._refresh()
	check(p.visible and not ui._objective_panel.visible, "same choice after save guard")
