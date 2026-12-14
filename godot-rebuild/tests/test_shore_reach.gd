extends SceneTree
## Inspect the same shoreline samples as the artwork across natural tide changes.
## Run with Godot --headless --path project --script ../tests/test_shore_reach.gd
const Notes = preload("res://TideNotes.gd")
const BUBBLE := 4
const SAND := 11
var bridge: TideGameBridge
var checks := 0
var failures := 0
var submerged := 0
var dry := 0
var deck_checks := 0
var reachable := 0
var bubbles := 0

func check(ok: bool, why: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	if failures <= 9: printerr("SHORE_FAIL ", why)

func inspect(s: Dictionary) -> void:
	# Walkable sand can lie within reach of a still submerged object.
	for part: String in ["rocks", "bubbles"]:
		var rows: Array = s[part]
		var kind: int = Notes.ROCK if part == "rocks" else BUBBLE
		if kind == BUBBLE: bubbles += rows.size()
		for i: int in rows.size():
			var p: Vector2 = rows[i].pos
			if Notes.rock_exposed(s, p):
				dry += 1
				var q: Dictionary = bridge.query_at(p)
				check(q.kind == kind and q.index == i, "visible %s %d missing at %s" % [part, i, s.clock])
				continue
			submerged += 1
			for d: Vector2 in [Vector2.ZERO, Vector2(0,4), Vector2(0,7), Vector2(0,9), Vector2(-5,4), Vector2(5,4)]:
				var pos := p + d
				var q: Dictionary = bridge.query_at(pos)
				if bridge.can_walk(pos): reachable += 1
				check(q.kind != kind or q.index != i, "submerged %s %d at %s on %s" % [part, i, pos, s.clock])
	for surface: Dictionary in s.layout_geometry.walk_surfaces:
		var shape := PackedVector2Array(surface.polygon)
		var middle := Vector2.ZERO
		for point: Vector2 in shape: middle += point
		middle /= shape.size()
		for i: int in range(1, 10):
			var pos := middle.lerp(shape[0], i / 10.0)
			if not Geometry2D.is_point_in_polygon(pos, shape) or not bridge.can_walk(pos): continue
			check(bridge.query_at(pos).kind != SAND, "digging through the planks at %s" % pos)
			deck_checks += 1

func walk(target: Vector2) -> void:
	for point: Vector2 in bridge.path_to(target):
		for step: int in 500:
			var used: float = bridge.move_towards(point, 0.05)
			bridge.tick(0.05)
			if used < 0.049999: break

func visit() -> void:
	bridge.new_game(20261106)
	var dock: Vector2
	for p: Dictionary in bridge.snapshot().places:
		if p.key == "dock": dock = p.pos
	walk(Vector2(dock.x, 150))
	for i: int in 1200:
		if bridge.snapshot().flats_walkable: break
		bridge.tick(0.05)
	var s := bridge.snapshot()
	check(s.flats_walkable, "first falling tide reached")
	var tested := false
	for i: int in s.rocks.size():
		var rock: Vector2 = s.rocks[i].pos
		if Notes.rock_exposed(s, rock): continue
		var point := rock + Vector2(0, 4)
		if not bridge.can_walk(point): continue
		walk(point)
		var at := bridge.snapshot()
		if at.player.distance_to(rock) >= 10 or Notes.rock_exposed(at, rock): continue
		tested = true
		check(at.prompt.kind != Notes.ROCK or at.prompt.index != i, "no invitation to turn the hidden rock")
		if at.prompt.kind == Notes.ROCK: bridge.interact()
		check(not bridge.snapshot().rocks[i].flipped, "hidden rock untouched")
		break
	check(tested, "visited reachable wet edge")
	for i: int in 1000:
		if bridge.snapshot().minute >= 610: break
		bridge.tick(0.05)
	s = bridge.snapshot()
	tested = false
	for i: int in s.rocks.size():
		var rock: Vector2 = s.rocks[i].pos
		if not Notes.rock_exposed(s, rock) or not bridge.can_walk(rock): continue
		walk(rock)
		var at := bridge.snapshot()
		if at.prompt.kind != Notes.ROCK or at.prompt.index != i: continue
		tested = true
		bridge.interact()
		check(bridge.snapshot().rocks[i].flipped, "turn a dry rock")
		bridge.interact()
		var restored := bridge.snapshot()
		check(restored.rocks[i].replaced and not restored.rocks[i].flipped, "cover the catch")
		check(restored.prompt.verb == "已找过", "spent rock must not promise a new catch")
		bridge.interact()
		var after := bridge.snapshot()
		check(after.stamina == restored.stamina and after.inventory == restored.inventory and after.ecology == restored.ecology, "spent interaction is harmless")
		break
	check(tested, "visited a dry rock")

func _initialize() -> void:
	bridge = TideGameBridge.new()
	bridge.set_save_path(OS.get_cache_dir().path_join("shore-%d-%d.txt" % [OS.get_process_id(), Time.get_ticks_usec()]))
	for seed_value: int in [20261106, 3, 44, 923]:
		bridge.new_game(seed_value)
		var was_walkable := false
		for i: int in 3500:
			bridge.tick(0.05)
			if i % 10 != 0: continue
			var s := bridge.snapshot()
			if not s.flats_walkable:
				if was_walkable: break
				continue
			was_walkable = true
			if i % 40 == 0: inspect(s)
	check(submerged > 0 and reachable > 0 and dry > 0 and deck_checks > 0 and bubbles > 0, "wet/dry bounds, walkable reach, planks and bubbles surveyed")
	visit()
	print("SHORE samples=", dry+submerged, " wet=", submerged, " reachable_wet=", reachable, " planks=", deck_checks, " bubbles=", bubbles, " checks=", checks, " failures=", failures)
	bridge = null
	quit(1 if failures else 0)
