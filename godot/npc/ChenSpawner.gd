extends Node
## ChenSpawner — only spawns 老陈 this round.
## Schedule is owned by NPC.gd (GameClock.minute).
## Main.gd loads this via _try_script_node("res://npc/ChenSpawner.gd").

const NPCScript: Script = preload("res://npc/NPC.gd")

var _chen: NPC = null


func _ready() -> void:
	name = "ChenSpawner"
	_spawn_chen()
	_connect_clock()


func _connect_clock() -> void:
	var gc := get_node_or_null("/root/GameClock")
	if gc == null:
		if typeof(GameClock) != TYPE_NIL and GameClock is Node:
			gc = GameClock as Node
	if gc == null:
		return
	if gc.has_signal("day_advanced"):
		if not gc.day_advanced.is_connected(_on_day_advanced):
			gc.day_advanced.connect(_on_day_advanced)
	if gc.has_signal("minute_ticked"):
		if not gc.minute_ticked.is_connected(_on_minute_ticked):
			gc.minute_ticked.connect(_on_minute_ticked)


func _spawn_chen() -> void:
	if _chen != null and is_instance_valid(_chen):
		return
	# Single NPC this round.
	var n: NPC = NPCScript.new()
	n.name = "Chen"
	n.npc_id = "Chen"
	n.npc_name = "老陈"
	add_child(n)
	_chen = n
	# immediately apply schedule so 05:00 check is correct on boot
	if _chen.has_method("_apply_schedule"):
		_chen.call("_apply_schedule")


func _on_minute_ticked(_minute: float) -> void:
	# NPC itself listens to GameClock; spawner just ensures presence within window
	# and absence outside window (gone if missed morning).
	if _chen != null and is_instance_valid(_chen) and _chen.has_method("_apply_schedule"):
		_chen.call("_apply_schedule")


func _on_day_advanced(_year: int, _day: int) -> void:
	# re-apply after sleep_until_dawn / new day
	if _chen != null and is_instance_valid(_chen) and _chen.has_method("_apply_schedule"):
		_chen.call("_apply_schedule")


# Public helper for tests / debug: force refresh from current GameClock.minute.
func refresh() -> void:
	if _chen != null and is_instance_valid(_chen) and _chen.has_method("_apply_schedule"):
		_chen.call("_apply_schedule")


func get_chen() -> NPC:
	return _chen
