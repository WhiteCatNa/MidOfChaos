extends Control
## A short-lived, non-interactive marker for a fresh game. It follows
## the drawn player through camera and window changes, never the mouse.
var _origin := Vector2.INF
var _foot := Vector2.ZERO
var _age := 0.0
var _leaving := false

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(40,38)
	dismiss()

func begin(foot: Vector2) -> void:
	if not foot.is_finite(): return
	_foot=foot
	_origin=foot
	_age=0.
	_leaving=false
	modulate.a=1.
	show()
	set_process(true)
	_align()

func follow(state: Dictionary) -> void:
	if not visible: return
	var at: Variant=state.get("player")
	if not at is Vector2 or not at.is_finite() or state.get("scene_key")!="overworld":
		dismiss()
		return
	_foot=at
	if _foot.distance_squared_to(_origin)>4.: _leaving=true

func dismiss() -> void:
	_origin=Vector2.INF
	set_process(false)
	hide()

func _align() -> void:
	var hud := get_parent() as Control
	var canvas := get_viewport().get_canvas_transform()
	var at:=hud.get_global_transform_with_canvas().affine_inverse()*(canvas*(_foot-Vector2(0,14)))
	position=(at-Vector2(20,42+roundf(sin(_age*3.)*2.))).round()

func _process(delta: float) -> void:
	var dt:=clampf(delta,0.,.1)
	_age+=dt
	if _leaving or _age>6.:
		modulate.a=maxf(0.,modulate.a-dt*(6. if _leaving else 2.))
		if modulate.a<=.001:
			dismiss()
			return
	_align()

func _draw() -> void:
	var night:=Color("1b3545")
	var gold:=Color("ffce72")
	var sun:=Color("fff2c6")
	draw_rect(Rect2(4,3,32,28),night)
	draw_rect(Rect2(1,6,38,22),night)
	draw_rect(Rect2(4,1,32,27),night)
	draw_rect(Rect2(1,4,38,22),night)
	draw_rect(Rect2(6,3,28,24),gold)
	draw_rect(Rect2(3,6,34,18),gold)
	draw_rect(Rect2(6,4,28,3),sun)
	for k: int in 5:
		draw_rect(Rect2(10+2*k,28+2*k,20-4*k,2),night)
	for k: int in 4:
		draw_rect(Rect2(13+2*k,26+2*k,14-4*k,2),gold)
