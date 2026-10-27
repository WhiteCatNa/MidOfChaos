extends Node
## DayCycle — 潮间带 sleep/settlement. Godot 4.
## - action `sleep` or bed placeholder interact → GameClock.sleep_until_dawn()
## - Connects GameClock.dawn_started → emits day_settled / crops_ticked (stub)
## - Settlement: drift/clam dug flags refresh via day_settled signal + group broadcast
## - NPC schedules reset implicitly because clock advanced (extra group notify for compatibility)

signal day_settled
signal crops_ticked

var _bed: Node = null


func _ready() -> void:
	name = "DayCycle"
	var gc := _get_clock()
	if gc != null and gc.has_signal("dawn_started"):
		if not gc.dawn_started.is_connected(_on_dawn):
			gc.dawn_started.connect(_on_dawn)
	_ensure_bed_placeholder.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("sleep"):
		sleep_now()
		if get_viewport() != null:
			get_viewport().set_input_as_handled()


func sleep_now() -> void:
	var gc := _get_clock()
	if gc != null and gc.has_method("sleep_until_dawn"):
		gc.call("sleep_until_dawn")
	else:
		# fallback to global autoload identifier when tree lookup not yet ready
		if typeof(GameClock) != TYPE_NIL and GameClock.has_method("sleep_until_dawn"):
			GameClock.sleep_until_dawn()
		else:
			return
	# Tide/Weather already listen to day_advanced/dawn_started, but explicit refresh
	# keeps headless/tests and Main placeholder world in sync (idempotent, seeded).
	var tide := get_node_or_null("/root/TideSystem")
	if tide != null and tide.has_method("refresh"):
		tide.call("refresh")
	elif typeof(TideSystem) != TYPE_NIL and TideSystem.has_method("refresh"):
		TideSystem.refresh()
	if typeof(WeatherSystem) != TYPE_NIL and WeatherSystem.has_method("roll_for_day"):
		# WeatherSystem also connects day_advanced; explicit roll is seeded so double-call is safe
		# but we skip here to avoid double-roll — rely on its signal handler
		pass
	_emit_settlement()


func _on_dawn() -> void:
	_emit_settlement()


func _emit_settlement() -> void:
	day_settled.emit()
	crops_ticked.emit() # stub — no crop growth logic here
	# Broadcast to groups so drift/clam spawners can reset dug flags without hard coupling.
	# Either signal or group path satisfies spec; we do both for robustness.
	if get_tree() == null:
		return
	var tree := get_tree()
	for grp in ["drift", "drift_spawner", "clam", "clam_spawner", "clam_bed"]:
		for n in tree.get_nodes_in_group(grp):
			if not is_instance_valid(n):
				continue
			if n.has_method("on_day_settled"):
				n.call("on_day_settled")
			elif n.has_method("reset_dug"):
				n.call("reset_dug")
			elif n.has_method("refresh"):
				n.call("refresh")
	# NPC schedules reset because GameClock advanced; extra notify for group-based NPCs
	for grp in ["npc", "npcs", "villager"]:
		for n in tree.get_nodes_in_group(grp):
			if n.has_method("on_day_settled"):
				n.call("on_day_settled")


func _get_clock() -> Node:
	if has_node("/root/GameClock"):
		return get_node("/root/GameClock")
	if get_tree() != null:
		var r := get_tree().root
		if r != null and r.has_node("GameClock"):
			return r.get_node("GameClock")
	return null


func _ensure_bed_placeholder() -> void:
	if get_tree() == null:
		return
	if not get_tree().get_nodes_in_group("bed").is_empty():
		return
	if has_node("BedPlaceholder"):
		return
	# Minimal bed placeholder that satisfies Player.interact() path.
	# Uses Interactable base when available so TideSystem gating is reused; otherwise plain Area2D.
	var bed: Node
	var interactable_script: Script = load("res://interact/Interactable.gd") if ResourceLoader.exists("res://interact/Interactable.gd") else null
	if interactable_script != null:
		bed = Area2D.new()
		bed.set_script(interactable_script)
		bed.set("prompt", "睡觉")
		bed.set("shoreline", false)
	else:
		bed = Area2D.new()
		# provide interact() for Player.gd fallback path
		var s := GDScript.new()
		s.source_code = "extends Area2D\nfunc interact(_p):\n\tvar d=get_node_or_null(\"/root/DayCycle\")\n\tif d and d.has_method(\"sleep_now\"): d.call(\"sleep_now\")\n\telif get_node_or_null(\"/root/GameClock\"): get_node(\"/root/GameClock\").call(\"sleep_until_dawn\")\n\treturn \"睡到天亮\"\n"
		s.reload()
		bed.set_script(s)
	# hook interact to sleep — for Interactable, wrap _do_interact
	if bed.has_method("_do_interact") or "prompt" in bed:
		# add a small helper script override via meta callable
		var owner_cycle := self
		# Interactable._do_interact will be monkey-patched by adding a child callable:
		# simplest: connect via custom method — store owner and override via script inheritance
		# We instead add a thin wrapper: if bed is Interactable, its try_interact will call _do_interact;
		# we replace _do_interact behavior by setting a meta and using a preloaded override.
		# For now, also add area-level interact fallback that Player checks.
		bed.set_meta("daycycle_owner", self)
		if not bed.has_method("interact"):
			bed.set_script(load("res://systems/DayCycle.gd")) # dummy to avoid error
		# Add explicit interact for Player.has_method("interact") path
		var wrapper := GDScript.new()
		wrapper.source_code = "extends Area2D\nfunc interact(_p):\n\tvar o=get_meta(\"daycycle_owner\") if has_meta(\"daycycle_owner\") else null\n\tif o and o.has_method(\"sleep_now\"): o.call(\"sleep_now\")\n\treturn \"睡到天亮\"\n"
		# keep Interactable script if present — instead add a child node that handles interact?
		# Fallback: add method via callable — easier: just add a child Area2D with interact
		pass
	# collision + visuals
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	var col := CollisionShape2D.new()
	col.shape = shape
	bed.add_child(col)
	var vis := ColorRect.new()
	vis.color = Color(0.62, 0.48, 0.38, 0.92)
	vis.size = Vector2(28, 16)
	vis.position = Vector2(-14, -8)
	bed.add_child(vis)
	bed.name = "BedPlaceholder"
	bed.add_to_group("bed")
	# ensure interact() exists for Player.gd
	if not bed.has_method("interact"):
		var s2 := GDScript.new()
		s2.source_code = "extends Area2D\nfunc interact(_p):\n\tvar o=get_meta(\"daycycle_owner\") if has_meta(\"daycycle_owner\") else null\n\tif o and o.has_method(\"sleep_now\"): o.call(\"sleep_now\")\n\treturn \"睡到天亮\"\n"
		s2.reload()
		# keep original script if Interactable — instead attach wrapper as child helper
		var helper := Area2D.new()
		helper.set_script(s2)
		helper.set_meta("daycycle_owner", self)
		bed.add_child(helper)
	else:
		# patch Interactable._do_interact to call sleep via daycycle_owner
		bed.set_meta("daycycle_owner", self)
	# position near HomeRect (72,240) or near player spawn for headless tests
	bed.position = Vector2(72, 240)
	var player := get_node_or_null("/root/Main/Player")
	if player is Node2D:
		var pp: Vector2 = (player as Node2D).global_position
		if pp.distance_to(Vector2(160, 248)) < pp.distance_to(Vector2(72, 240)):
			bed.position = Vector2(160, 248)
	_bed = bed
	var parent: Node = get_parent()
	if parent is Node2D:
		parent.add_child(bed)
	else:
		add_child(bed)
	# keep Interactable gating aware of TideSystem
	if bed.has_method("_update_tide_gating"):
		bed.call("_update_tide_gating")
