extends Node2D
## One floating point row from the same cache used by movement hints and
## exposed stones. No phase prediction, resampling or separate tide clock.
const SURF := preload("res://shaders/tidal_shelf.gdshader")
var _surface := ShaderMaterial.new()
var _levels: ImageTexture
var _last := PackedFloat32Array()
var _edge := 0.0

func _init() -> void:
	name = "TidalShelf"
	_surface.shader = SURF
	material = _surface
	visible = false

func sync(levels: PackedFloat32Array, dike: float, elapsed: float, minute: float, weather: int, season: int) -> void:
	if levels.size() != 641 or not is_finite(dike):
		visible = false
		return
	if levels != _last:
		var row := Image.create_from_data(641, 1, false, Image.FORMAT_RF, levels.to_byte_array())
		if _levels == null:
			_levels = ImageTexture.create_from_image(row)
			_surface.set_shader_parameter("shore",_levels)
		else:
			_levels.update(row)
		# WorldView refills its packed array in place on the next update.
		_last = levels.duplicate()
	if dike != _edge:
		_edge = dike
		_surface.set_shader_parameter("dike",_edge)
		queue_redraw()
	var pm := smoothstep(940,1060,minute)*(1.0-smoothstep(1080,1160,minute))
	var am := smoothstep(315,380,minute)*(1.0-smoothstep(405,490,minute))
	var night := maxf(smoothstep(1070,1205,minute),1.0-smoothstep(280,370,minute))
	_surface.set_shader_parameter("beam_x",78.0+smoothstep(360,1080,minute)*124.0)
	_surface.set_shader_parameter("time_sec",elapsed)
	_surface.set_shader_parameter("light",Vector4(0.65*am+pm,night,clampf(weather * .37,0,1),float(season == 3)))
	visible = true

func _draw() -> void:
	if _edge > 0.0:
		draw_rect(Rect2(-190,-92,1020,_edge+92),Color.WHITE)
		if not river_id.is_empty() and _bounds.end.y>_edge:
			draw_rect(Rect2(_bounds.position.x-3.,_edge,_bounds.size.x+6.,_bounds.end.y-_edge),Color.WHITE)

# One pair of bank coordinates per native art row, supplied by the same
# polygon projection as the footbridge. Complex or invalid rivers stay on
# the normal per-span drawing path, with no guess about their position.
var _banks: ImageTexture
var _bank_source: Variant
var river_id := ""
var _bounds := Rect2()

func estuary(geometry: Dictionary, art: RefCounted) -> void:
	if is_same(geometry,_bank_source): return
	_bank_source = geometry
	river_id = ""
	var span := Image.create(1,720,false,Image.FORMAT_RGF)
	span.fill(Color.BLACK)
	var good := true
	for body: Variant in geometry.get("water_bodies",[]):
		if not body is Dictionary or int(body.get("kind",-1))!=1: continue
		var polygon: Variant = body.get("polygon")
		if not (polygon is PackedVector2Array or polygon is Array): continue
		var pts := PackedVector2Array()
		for p: Variant in polygon:
			if not p is Vector2 or not p.is_finite():
				good = false
				break
			pts.append(p)
		if not good or pts.size()<3: continue
		_bounds = Rect2(pts[0],Vector2.ZERO)
		for p: Vector2 in pts: _bounds = _bounds.expand(p)
		if _bounds.position.x<0 or _bounds.position.y<0 or _bounds.end.x>640 or _bounds.end.y>360:
			good = false
			break
		var rows: Array[PackedVector2Array] = art.coastal_polygon_rows(pts,.5)
		if rows.is_empty() or not river_id.is_empty():
			good = false
			break
		river_id = str(body.get("id",""))
		for row: PackedVector2Array in rows:
			var y := floori(row[0].y*2.)
			if y<0 or y>=720: continue
			if span.get_pixel(0,y).g>0.:
				good = false
				break
			span.set_pixel(0,y,Color(row[0].x,row[1].x,0,1))
	if not good or river_id.is_empty():
		span.fill(Color.BLACK)
		river_id = ""
	queue_redraw()
	if _banks==null:
		_banks = ImageTexture.create_from_image(span)
		_surface.set_shader_parameter("banks",_banks)
	else: _banks.update(span)
