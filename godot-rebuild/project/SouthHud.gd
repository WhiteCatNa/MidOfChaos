extends RefCounted
## Keep the lower meadow in frame when the camera has reached the south edge.
## Move the actual buttons along with their pictures. Hysteresis keeps a
## single step back and forth from bouncing the toolbar between the edges.

var raised := false
var _dock: Control
var _caption: Control
var _journal: Button
var _map: Button
var _last_top := -1.0
var _last_size := Vector2.ZERO
var _last_flags := -1
var _at_east := false

func setup(dock: Control, caption: Control, journal: Button, chart: Button) -> void:
	_dock = dock
	_caption = caption
	_journal = journal
	_map = chart
	raised = false
	_last_top = -1.0
	_last_size = Vector2.ZERO
	_last_flags = -1
	_at_east = false

func follow(ui: CanvasLayer, state: Dictionary) -> void:
	if not is_instance_valid(_dock): return
	var pos: Variant = state.get("player")
	var geo: Variant = state.get("layout_geometry")
	var size: Variant = geo.get("world_size") if geo is Dictionary else null
	var active := false
	var east := false
	if str(state.get("scene_key")) == "overworld" and pos is Vector2 and size is Vector2 and pos.is_finite() and size.is_finite() and size.x >= 320. and size.y >= 180.:
		var distance := Vector2(size).y - Vector2(pos).y
		var herd: Variant = state.get("husbandry")
		var grazing: bool = herd is Dictionary and herd.get("available") is bool and herd.available and pos.x <= (271. if raised else 255.)
		# At the south camera stop the item caption sits on the first
		# work signs and the near bank. Clear them on the approach, and
		# retain the upper dock for a few steps on the way back.
		var west := 96. if raised else 108.
		var east_bank := 332. if raised else 320.
		var garden: bool = pos.x>=west and pos.x<=east_bank and distance<(70. if raised else 58.)
		active = garden or distance < ((104. if raised else 96.) if grazing else (54. if raised else 40.))
		east = active and pos.x > size.x - (130. if _at_east else 108.)
	_at_east = east
	raised = active
	_place(ui, east)

func _place(ui: CanvasLayer, east: bool) -> void:
	var size: Vector2 = ui._hud.size
	var flags := 0
	var y := 0.
	if raised:
		flags = 1
		if ui._pasture_entry.visible: flags |= 2
		if east: flags |= 4
		if ui._farm_panel.visible: flags |= 8
		y = maxf(116., ui._celebration_safe_y())
		for card: Control in [ui._celebration_panel, ui._day_summary_panel]:
			if card.visible: y = maxf(y, card.position.y + card.size.y + 8.)
		if ui._notice.visible and not ui.is_modal_open():
			y = maxf(y, ui._notice.position.y - ui._hud.position.y + ui._notice.size.y + 8.)
		y = minf(314., ceilf(y))
	if _last_top == y and _last_size == size and _last_flags == flags: return
	_last_top = y
	_last_size = size
	_last_flags = flags
	var mid := size.x * .5
	var center_nav: bool = bool(flags & 8)
	var left := mid - (264. if flags & 2 else 170.) if center_nav else 24.
	var buttons_y := y + 86. if center_nav else 129.
	_dock.position = Vector2(mid - 268., y if raised else size.y - 92.)
	_caption.position = Vector2(mid - 268., (y + 146. if center_nav else y + 86.) if raised else size.y - 130.)
	_journal.position = Vector2(left, buttons_y) if raised else Vector2(24, size.y - 74.)
	_map.position = _journal.position + Vector2(131., 0.)
	ui._camera_button.position = _journal.position + Vector2(262., 0.)
	ui._pasture_entry.position = (Vector2(left + 348., buttons_y + 2.) if center_nav else Vector2(24.,191.)) if raised else Vector2(24., size.y - 216.)
	ui._skills_badge.position = Vector2(24., 390. if raised else size.y - 154.)
	# When the quarry prompt retreats up the right edge, help moves
	# across the empty bottom edge. This also clears the player's feet.
	ui._controls_pill.position = Vector2(24. if raised and east else size.x - 360., size.y - 74.)
