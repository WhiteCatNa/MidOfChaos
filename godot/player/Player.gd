extends CharacterBody2D
## 《潮间带》 player — Godot 4 only. CharacterBody2D + move_and_slide,
## 8-direction via Input.get_vector, optional Camera2D keeps 640x360 view,
## waterline splash (player.y vs mapped TideSystem.height -> ColorRect/CPUParticles2D),
## interact Area2D / ray for "interact", no HP, Fujian villager rectangle placeholder.

@export var speed: float = 70.0
@export var splash_threshold: float = 7.0
@export var splash_cooldown: float = 0.34

var _facing: Vector2 = Vector2.DOWN
var _splash_cd: float = 0.0
var _prev_near_water: bool = false

# World vertical mapping (mirror of src/Types.hpp: kDeepTop=56, kDikeTop=184).
# WaterlineY = kDeepTop + height * (kDikeTop - kDeepTop + 4) — clamp ShoreJog already.
const DEEP_Y: float = 56.0
const DIKE_Y: float = 184.0

@onready var _interact_area: Area2D = get_node_or_null("InteractArea") as Area2D
@onready var _splash_particles: CPUParticles2D = get_node_or_null("SplashParticles") as CPUParticles2D
@onready var _cam: Camera2D = get_node_or_null("Camera2D") as Camera2D


func _ready() -> void:
	if _cam:
		# Keep 640x360 view — camera is optional, do not override main view if disabled.
		_cam.enabled = false
		_cam.limit_left = 0
		_cam.limit_top = 0
		_cam.limit_right = Constants.PIXEL_W
		_cam.limit_bottom = Constants.PIXEL_H
		_cam.limit_smoothed = true
		_cam.position_smoothing_enabled = true
		_cam.drag_horizontal_enabled = true
		_cam.drag_vertical_enabled = true
	_update_interact_pos()


func _physics_process(delta: float) -> void:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v.length_squared() > 1.0:
		v = v.normalized()
	if v.length() > 0.001:
		_facing = v.normalized()
		_update_interact_pos()
	velocity = v * speed
	move_and_slide()
	position.x = clampf(position.x, 12.0, float(Constants.PIXEL_W) - 12.0)
	position.y = clampf(position.y, 24.0, float(Constants.PIXEL_H) - 12.0)

	_splash_cd -= delta
	_check_waterline_splash()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_try_interact()


func _update_interact_pos() -> void:
	if _interact_area == null:
		_interact_area = get_node_or_null("InteractArea") as Area2D
	if _interact_area:
		# Face-aware: area sits 10px in front of feet, 2px down.
		_interact_area.position = _facing * 10.0 + Vector2(0, 2.0)


func _waterline_y() -> float:
	var h := 0.5
	var ts := get_node_or_null("/root/TideSystem")
	if ts != null and "height" in ts:
		h = clampf(float(ts.get("height")), 0.0, 1.0)
	return DEEP_Y + h * (DIKE_Y - DEEP_Y + 4.0)


func _check_waterline_splash() -> void:
	var wl := _waterline_y()
	var dist := absf(global_position.y - wl)
	var near := dist < splash_threshold
	var moving := velocity.length() > 6.0
	var crossing := near and not _prev_near_water
	_prev_near_water = near
	if near and moving and _splash_cd <= 0.0:
		_spawn_splash()
		_splash_cd = splash_cooldown
	elif crossing and _splash_cd <= 0.0:
		_spawn_splash()
		_splash_cd = splash_cooldown


func _spawn_splash() -> void:
	# Prefer CPUParticles2D one-shot if present (scene template), plus a brief ColorRect so
	# the effect is visible even when particles are culled / headless.
	if _splash_particles == null:
		_splash_particles = get_node_or_null("SplashParticles") as CPUParticles2D
	if _splash_particles:
		_splash_particles.restart()
		_splash_particles.emitting = true

	var rect := ColorRect.new()
	rect.name = "SplashRect"
	rect.color = Color(0.58, 0.84, 0.96, 0.82)
	rect.size = Vector2(10.0, 3.0)
	rect.position = Vector2(-5.0, 4.0)
	# z above feet
	rect.z_index = 10
	add_child(rect)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(rect, "color:a", 0.0, 0.26)
	tw.parallel().tween_property(rect, "size", Vector2(16.0, 4.0), 0.26)
	tw.parallel().tween_property(rect, "position", Vector2(-8.0, 3.0), 0.26)
	tw.finished.connect(func() -> void:
		if is_instance_valid(rect):
			rect.queue_free()
	)


func _try_interact() -> void:
	if _interact_area == null:
		_interact_area = get_node_or_null("InteractArea") as Area2D

	# Primary: Area2D overlap (generous circle in front of player).
	if _interact_area:
		var bodies: Array[Node2D] = _interact_area.get_overlapping_bodies()
		var areas: Array[Area2D] = _interact_area.get_overlapping_areas()
		var best: Node = null
		var best_d := 999999.0
		for b in bodies:
			if b == self:
				continue
			var d := global_position.distance_to(b.global_position)
			if d < best_d:
				best_d = d
				best = b
		for a in areas:
			var d := global_position.distance_to(a.global_position)
			if d < best_d:
				best_d = d
				best = a
		if best != null:
			if best.has_method("interact"):
				best.call("interact", self)
			elif best.has_method("act"):
				var speaker: String = ""
				if best.has_method("get_parent"):
					pass
				best.call("act", self)
			# Feedback even if target has no handler — keeps input feeling alive.
			_flash_interact()
			return

	# Fallback: short ray in facing dir (16 px) — works when no Area overlap.
	var space := get_world_2d().direct_space_state
	var from := global_position
	var to := from + _facing * 16.0
	var q := PhysicsRayQueryParameters2D.create(from, to)
	q.exclude = [get_rid()]
	q.collide_with_areas = true
	q.collide_with_bodies = true
	var hit := space.intersect_ray(q)
	if hit and not hit.is_empty():
		var col: Variant = hit.get("collider", null)
		if col is Node and (col as Node).has_method("interact"):
			(col as Node).call("interact", self)
		_flash_interact()
	else:
		# No target — tiny wiggle so the action is not silent.
		_flash_interact()


func _flash_interact() -> void:
	# Brief villager-body tint so E/Space has visible feedback even with no target.
	var body := get_node_or_null("VillagerBody") as ColorRect
	if body == null:
		return
	var orig := body.color
	body.color = Color(1.0, 1.0, 1.0, 1.0)
	var tw := create_tween()
	tw.tween_property(body, "color", orig, 0.12)
