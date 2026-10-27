extends Node2D
## Water overlay over sea/flats only (y 0..dike), not the town.

var _rect: ColorRect
var _mat: ShaderMaterial
var _display_level: float = 0.5

# Smoothing rate: higher = snappier. 0.8~2.0 looks gentle for tide drift.
const SMOOTH_SPEED := 1.6
# Tween duration when tide signal fires (e.g. sleep/day jump).
const TWEEN_SECS := 1.2


func _ready() -> void:
	z_index = 8
	_display_level = _get_target_level()
	_rect = ColorRect.new()
	_rect.name = "WaterRect"
	_rect.position = Vector2(0, 0)
	_rect.size = Vector2(float(Constants.PIXEL_W), 184.0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)

	var sh: Shader = load("res://world/water_overlay.gdshader")
	if sh:
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.set_shader_parameter("u_tide_level", _display_level)
		if _mat.get_shader_parameter("u_time") != null:
			_mat.set_shader_parameter("u_time", 0.0)
		_rect.material = _mat
	else:
		push_warning("WaterOverlay: water_overlay.gdshader not found")

	# Gentle tween when TideSystem announces a step change.
	if TideSystem.has_signal("tide_changed"):
		if not TideSystem.tide_changed.is_connected(_on_tide_changed):
			TideSystem.tide_changed.connect(_on_tide_changed)
	_display_level = clampf(_display_level, 0.0, 1.0)


func _process(delta: float) -> void:
	var target := _get_target_level()
	# Exponential smoothing – no dependency on ChaoMath, pure display lerp.
	_display_level = lerpf(_display_level, target, clampf(delta * SMOOTH_SPEED, 0.0, 1.0))
	if _mat:
		_mat.set_shader_parameter("u_tide_level", clampf(_display_level, 0.0, 1.0))
		# Drive time for wave/foam animation. Shader also can use TIME directly,
		# but explicit uniform lets us pause/scale if needed.
		var t := Time.get_ticks_msec() / 1000.0
		if _mat.shader != null:
			_mat.set_shader_parameter("u_time", t)


func _get_target_level() -> float:
	# Direct autoload access – failsafe returns mid level if not ready.
	if TideSystem != null:
		return clampf(float(TideSystem.height), 0.0, 1.0)
	return 0.5


func _on_tide_changed(info: Dictionary) -> void:
	var target := clampf(float(info.get("height", _get_target_level())), 0.0, 1.0)
	# Use Godot 4 tween for a soft coast to the new level; _process lerp
	# continues underneath so both paths are smooth.
	if not is_inside_tree():
		_display_level = target
		return
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Tween display level itself so subsequent _process lerps from the right base.
	tw.tween_property(self, "_display_level", target, TWEEN_SECS)
