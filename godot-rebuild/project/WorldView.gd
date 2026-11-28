extends Node2D
class_name SampleWorldView
## The Core remains authoritative. All presentation pixels use half-world-unit
## steps, so the normal 4x camera displays a stable two-screen-pixel art grid.
const ArtSource = preload("res://Art.gd")
const PIXEL: float = 0.5
const TIMBER: Color = Color("81472c")
const SHADOW: Color = Color(0.16, 0.23, 0.10, 0.24)
const SAND_SPECK: Color = Color("d4ad68")
const ROAD_BORDER: Color = Color("a7793e")
const ROAD_EDGE: Color = Color("ce964c")
const FLECK_LIGHT: Color = Color("f4d994")
const FLECK_DARK: Color = Color("c9a263")
const SEA_BAND_COLORS: Array[Color] = [Color("367fac"), Color("429cc5"), Color("60b4d4")]
const SEA_FOAM_COLOR: Color = Color("b7e5e6")
const SEA_SPARKLE_COLOR: Color = Color("77c5df")
const SEA_SPARKLE_TOP: Color = Color("a5dbe8")
const DIKE_BASE: Color = Color("677b78")
const DIKE_STONE: Color = Color("9caa96")
const DIKE_HIGHLIGHT: Color = Color("d2d3b0")
const DIKE_SHADOW: Color = Color("788f80")
const DIKE_STAIR: Color = Color("bd9558")
const DIKE_STAIR_LINE: Color = Color("8a6537")
const DIKE_SNOW: Color = Color("eaf3f7")
const FARM_SOIL_BORDER: Color = Color("754e31")
const FARM_SOIL_WET: Color = Color("86512f")
const FARM_SOIL_DRY: Color = Color("b67b40")
const FARM_FURROW_WET: Color = Color("70472e")
const FARM_FURROW_DRY: Color = Color("986335")
const FARM_WET_DROP: Color = Color("a2b2a4")
const FARM_FERT_SPECK: Color = Color("e1c481")
const FARM_STEM: Color = Color("28643d")
const FARM_LEAF_A: Color = Color("7cb83e")
const FARM_LEAF_B: Color = Color("a2ce49")
const FOCUS_CORNER: Color = Color("fff0bb")
const ROOM_BG: Color = Color("29323b")
const ROOM_SHADOW: Color = Color("172b2c")
const ROOM_WALL_FILL: Color = Color("b97c3e")
const ROOM_BOARDS: Array[Color] = [Color("d7a15b"), Color("dca860"), Color("ce9551"), Color("d39b55")]
const ROOM_PLANK_HI: Color = Color("edbc72")
const ROOM_NAIL: Color = Color("bf8445")
const ROOM_GRAIN: Color = Color("e7b36a")
const ROOM_TRIM_FILL: Color = Color("f8d39b")
const ROOM_TRIM_TOP: Color = Color("a46736")
const ROOM_TRIM_BOT: Color = Color("a46633")
const ROOM_TRIM_HI: Color = Color("edb972")
const ROOM_PILLAR: Color = Color("a76836")
const ROOM_PILLAR_HI: Color = Color("d39452")
const ROOM_WIN_GLASS: Color = Color("6abbd1")
const ROOM_WIN_HI: Color = Color("c4e9e0")
const ROOM_WIN_FRAME: Color = Color("ffe2a2")
const ROOM_DOOR_OUTER: Color = Color("9e6835")
const ROOM_DOOR_FILL: Color = Color("e8b16b")
const ROOM_DOOR_HI: Color = Color("ffdb97")
const RUG_OUTER: Color = Color("4a7779")
const RUG_TRIM: Color = Color("e9cc88")
const RUG_INNER: Color = Color("568f91")
const RUG_LINE: Color = Color("71aaa5")
const RUG_FRINGE: Color = Color("e2c982")
const MINE_EARTH: Array[Color] = [Color("927858"), Color("6c8184"), Color("9e7c50")]
const MINE_WALL: Array[Color] = [Color("54433e"), Color("3f5261"), Color("67473d")]
const HURT_TINT: Color = Color("ffdbb2")
var _art: SampleArt = ArtSource.new()
var _font: Font
var _state: Dictionary = {}
var _time: float = 0.0
var _terrain: Texture2D
var _terrain_cache: Dictionary = {}
var _terrain_seed: int = -1
var _season: int = -1
var _terrain_geometry: Variant
var _terrain_has_greenhouse := false
var _coastal_plant_groups: Array[Dictionary] = []
var _village_stone_rows: Array[PackedVector2Array] = []
var _village_harbor_sites: Array[Dictionary] = []
var _village_harbor_selected_anchor: Variant
var _coastal_access_rows: Array[PackedVector2Array] = []
var _road_cache_key := ""
var _road_edge_cache: Array[PackedVector2Array] = []
var _road_edge_styles: Array[String] = []
const ROAD_DETAIL_COLORS := {
	"village": [Color("aa956c"), Color("bca57a")],
	"farm": [Color("ae9d75"), Color("c1af84")],
	"mine": [Color("938a76"), Color("b7aa91")]
}
const COASTAL_STONE := Color("a79e86")
const COASTAL_SUNLIT_STONE := Color("c2b79b")
const COASTAL_VERGE := Color("798362")
const COASTAL_GROUNDCOVER_TINT := Color("d9e2ca")
var _grass: Array[Color] = []
var _dirt: Array[Color] = []
var _sea_ys: PackedFloat32Array = PackedFloat32Array()
var _sea_spans: PackedFloat32Array = PackedFloat32Array()
var _sea_cache_levels_ref: Array = []
var _sea_cache_waterline: float = NAN
var _places_map: Dictionary = {}
var _cached_places_ref: Array = []
const SEASON_GROUND: Array = [
	{"grass":["76ad41","78af43","74ab40"],"dirt":["e3af60","e8b86b","d9a353"],"edge":"538c32","dark":"579835","light":"9ecb57","sand":"edcc87"},
	{"grass":["599b39","5d9e3c","569737"],"dirt":["e5b465","eabc73","dca85e"],"edge":"397334","dark":"3d8035","light":"8cbb4d","sand":"edcc87"},
	{"grass":["c6a34c","c9a750","c2a049"],"dirt":["d0a05d","ddae6d","c59655"],"edge":"92753b","dark":"aa793d","light":"e4c476","sand":"dbc390"},
	{"grass":["e7f0f4","eaf3f7","e2edf3"],"dirt":["b5a38f","bfad99","aa9d8d"],"edge":"a0bacb","dark":"c3d6e1","light":"f7fbfc","sand":"d4ccb8"}
]
var _objects: Array[Dictionary] = []
var _plants: Array[Dictionary] = []
var _mine_effect := ""
var _mine_effect_at := Vector2.ZERO
var _mine_effect_age := 1.0
var _last_hp := 100.0
var _hurt_age := 1.0
var _animal_positions: Dictionary = {}
var _animal_moving: Dictionary = {}

static func _sort_objects_by_y(a: Dictionary, b: Dictionary) -> bool:
	return float(a["feet"].y) < float(b["feet"].y)

func setup(font: Font) -> void:
	_font = font
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	y_sort_enabled = false
	_create_plant_layout()
	queue_redraw()

func advance_time(delta: float) -> void:
	var dt := maxf(delta, 0.0)
	_time += dt
	_mine_effect_age += dt
	_hurt_age += dt
	queue_redraw()

func _sync_places(state: Dictionary) -> void:
	var places_arr: Variant = state.get("places", [])
	if places_arr is Array and not is_same(places_arr, _cached_places_ref):
		_cached_places_ref = places_arr
		_places_map.clear()
		for p: Variant in places_arr:
			if p is Dictionary:
				var k := str(p.get("key", ""))
				if not k.is_empty():
					_places_map[k] = p.get("pos")

func update_state(state: Dictionary, delta: float) -> void:
	var current_positions: Dictionary = {}
	_animal_moving.clear()
	for animal: Dictionary in state.get("husbandry",{}).get("animals",[]):
		var key := _animal_key(state, animal)
		var position: Vector2 = animal.get("actual_pos",animal.get("pos",Vector2.ZERO))
		if _animal_positions.has(key) and _animal_positions[key] != position:
			_animal_moving[key] = true
		current_positions[key] = position
	_animal_positions = current_positions
	_state = state
	_sync_places(state)
	var dt := maxf(delta, 0.0)
	_time += dt
	_mine_effect_age += dt
	_hurt_age += dt
	var hp := float(state.get("hp",100))
	if hp < _last_hp: _hurt_age = 0.0
	_last_hp = hp
	var world_seed: int = int(state.get("seed", 20261106))
	var season: int = clampi(int(state.get("season",0)),0,3)
	var geometry: Variant = _state.get("layout_geometry")
	var greenhouse := bool(_state.get("has_greenhouse",false)) and _is_coastal_layout()
	if _terrain == null or world_seed != _terrain_seed or season != _season or (not is_same(geometry, _terrain_geometry) and geometry != _terrain_geometry) or greenhouse != _terrain_has_greenhouse:
		# The snapshot geometry includes the farm origin and actual road and
		# water shapes. Crop and NPC updates do not change this projection.
		_terrain_geometry = geometry
		_terrain_has_greenhouse = greenhouse
		_terrain_seed = world_seed
		_season = season
		_art.set_season(season)
		_grass.clear()
		_dirt.clear()
		for value: String in SEASON_GROUND[season]["grass"]: _grass.append(Color(value))
		for value: String in SEASON_GROUND[season]["dirt"]: _dirt.append(Color(value))
		var layout_id: int = int(geometry.get("layout_id", 1)) if geometry is Dictionary else 1
		var tkey := "%d:%d:%d:%d" % [world_seed, season, layout_id, 1 if greenhouse else 0]
		if _terrain_cache.has(tkey) and is_same(geometry, _terrain_cache[tkey]["geometry"]):
			var cached: Dictionary = _terrain_cache[tkey]
			_terrain = cached["terrain"] as Texture2D
			_coastal_plant_groups = cached["plants"]
			_village_stone_rows = cached["stone"]
			_village_harbor_sites = cached["harbor"]
			_coastal_access_rows = cached["access"]
		else:
			_make_ground(world_seed)
			_terrain_cache[tkey] = {
				"geometry": geometry,
				"terrain": _terrain,
				"plants": _coastal_plant_groups,
				"stone": _village_stone_rows,
				"harbor": _village_harbor_sites,
				"access": _coastal_access_rows,
			}
	queue_redraw()

func _animal_key(state: Dictionary, animal: Dictionary) -> String:
	return "%s/%d/%d/%d" % [str(state.get("scene_key","")),int(animal.get("epoch",0)),int(animal.get("area_id",-1)),int(animal.get("index",-1))]

func icon(id: int) -> Texture2D:
	return _art.item(id)

func portrait(id: int) -> Texture2D:
	return _art.npc(id)

func _draw() -> void:
	if _state.is_empty():
		return
	_objects.clear()
	_village_harbor_selected_anchor = null
	var scene: String = str(_state.get("scene_key", "overworld"))
	if scene == "overworld":
		_draw_outdoors()
		if _is_coastal_layout(): _draw_village_harbor_work()
	elif scene in ["mine", "skull"]:
		_draw_mine()
	elif scene == "desert":
		_draw_desert()
	else:
		_draw_room(scene)
	_draw_people(scene)
	_objects.sort_custom(_sort_objects_by_y)
	for object: Dictionary in _objects:
		_paint_object(object)
	if scene in ["overworld","coop","barn"]:
		_draw_husbandry_badges()
	if scene in ["mine", "skull"]:
		_draw_mine_light()
		_draw_mine_effect()
	_draw_evening(scene)

func _snap(value: float) -> float:
	return roundf(value / PIXEL) * PIXEL

func _snap_point(point: Vector2) -> Vector2:
	return Vector2(_snap(point.x), _snap(point.y))

func _hash(x: int, y: int, seed_value: int) -> int:
	return (x * 73856093 ^ y * 19349663 ^ seed_value * 83492791) & 0x7fffffff

func _road_y(x: float) -> float:
	return _snap(248.0 + sin(x * 0.014 + 0.4) * 3.0 + sin(x * 0.031) * 1.5)

func _make_ground(world_seed: int) -> void:
	var broad: FastNoiseLite = FastNoiseLite.new()
	broad.seed = world_seed % 2147483647
	broad.frequency = 0.018
	broad.fractal_octaves = 1
	_coastal_plant_groups = []
	_village_stone_rows = []
	_village_harbor_sites = []
	_coastal_access_rows = []
	if _is_coastal_layout():
		var image: Image = Image.create(1280, 720, false, Image.FORMAT_RGB8)
		var geometry: Dictionary = _state.get("layout_geometry", {})
		_make_coastal_ground(image, geometry, broad, world_seed)
		_terrain = ImageTexture.create_from_image(image)
		return
	var data := PackedByteArray()
	data.resize(1280 * 720 * 3)
	var season_dict: Dictionary = SEASON_GROUND[_season]
	var sand_col := Color(season_dict["sand"])
	var sand_dark_col := sand_col.darkened(0.025)
	var edge_col := Color(season_dict["edge"])
	var dark_col := Color(season_dict["dark"])
	var light_col := Color(season_dict["light"])
	var g0 := _grass[0]; var g1 := _grass[1]; var g2 := _grass[2]
	var d0 := _dirt[0]; var d1 := _dirt[1]; var d2 := _dirt[2]
	var g0r := g0.r8; var g0g := g0.g8; var g0b := g0.b8
	var g1r := g1.r8; var g1g := g1.g8; var g1b := g1.b8
	var g2r := g2.r8; var g2g := g2.g8; var g2b := g2.b8
	var d0r := d0.r8; var d0g := d0.g8; var d0b := d0.b8
	var d1r := d1.r8; var d1g := d1.g8; var d1b := d1.b8
	var d2r := d2.r8; var d2g := d2.g8; var d2b := d2.b8
	var tmp_px := Image.create(1, 1, false, Image.FORMAT_RGB8)
	tmp_px.set_pixel(0, 0, sand_dark_col)
	var sd_bytes := tmp_px.get_data()
	var sr := sand_col.r8; var sg := sand_col.g8; var sb := sand_col.b8
	var sdr := sd_bytes[0]; var sdg := sd_bytes[1]; var sdb := sd_bytes[2]
	var spr := SAND_SPECK.r8; var spg := SAND_SPECK.g8; var spb := SAND_SPECK.b8
	var er := edge_col.r8; var eg := edge_col.g8; var eb := edge_col.b8
	var rbr := ROAD_BORDER.r8; var rbg := ROAD_BORDER.g8; var rbb := ROAD_BORDER.b8
	var rer := ROAD_EDGE.r8; var reg := ROAD_EDGE.g8; var reb := ROAD_EDGE.b8
	var drk_r := dark_col.r8; var drk_g := dark_col.g8; var drk_b := dark_col.b8
	var lgt_r := light_col.r8; var lgt_g := light_col.g8; var lgt_b := light_col.b8

	var wxs := PackedFloat32Array(); wxs.resize(1280)
	var coast_edges := PackedFloat32Array(); coast_edges.resize(1280)
	var road_ys := PackedFloat32Array(); road_ys.resize(1280)
	var road_ws := PackedFloat32Array(); road_ws.resize(1280)
	var x_hashes := PackedInt64Array(); x_hashes.resize(1280)
	var seed_hash := world_seed * 83492791
	for x: int in range(1280):
		var wx: float = float(x) * PIXEL
		wxs[x] = wx
		coast_edges[x] = _snap(201.0 + broad.get_noise_2d(wx, 181.0) * 5.0)
		road_ys[x] = _road_y(wx)
		road_ws[x] = 5.5 + _snap(sin(wx * 0.063) * 0.6)
		x_hashes[x] = (x * 73856093) ^ seed_hash

	var off: int = 0
	for y: int in range(720):
		var wy: float = float(y) * PIXEL
		var y_hash: int = y * 19349663
		var check_road: bool = wy > 208.0
		var check_spurs: bool = wy >= 224.0
		var check_mine: bool = wy <= 295.0
		for x: int in range(1280):
			var wx: float = wxs[x]
			var coast_edge: float = coast_edges[x]
			var n: float = broad.get_noise_2d(wx, wy)
			var h: int = (x_hashes[x] ^ y_hash) & 0x7fffffff
			var r: int
			var g: int
			var b: int
			if wy < coast_edge:
				if h % 151 == 0:
					r = spr; g = spg; b = spb
				elif n > -0.35:
					r = sr; g = sg; b = sb
				else:
					r = sdr; g = sdg; b = sdb
			elif wy < coast_edge + PIXEL:
				r = er; g = eg; b = eb
			elif n > 0.18:
				r = g1r; g = g1g; b = g1b
			elif n < -0.18:
				r = g2r; g = g2g; b = g2b
			else:
				r = g0r; g = g0g; b = g0b

			if check_road:
				var road_y: float = road_ys[x]
				var road_width: float = road_ws[x]
				var distance: float = absf(wy - road_y)
				if check_mine and wy >= road_y:
					var mine_x := 568.0 + sin((wy - road_y) * 0.05) * 2.0
					distance = minf(distance, absf(wx - mine_x) + 2.5)
				if check_spurs and wy <= road_y + 1.0:
					if wy >= 240.0: distance = minf(distance, absf(wx - 72.0) + 2.7)
					if wy >= 232.0: distance = minf(distance, absf(wx - 160.0) + 2.7)
					if wy >= 228.0: distance = minf(distance, absf(wx - 232.0) + 2.7)
					distance = minf(distance, absf(wx - 112.0) + 2.7)
				if distance <= road_width + PIXEL:
					if distance > road_width:
						r = rbr; g = rbg; b = rbb
					elif distance > road_width - 1.0:
						if h % 5 != 0:
							r = rer; g = reg; b = reb
						else:
							r = g0r; g = g0g; b = g0b
					elif h % 49 == 0:
						r = d1r; g = d1g; b = d1b
					elif h % 103 == 0:
						r = d2r; g = d2g; b = d2b
					else:
						r = d0r; g = d0g; b = d0b

			data[off] = r
			data[off + 1] = g
			data[off + 2] = b
			off += 3

	# Sparse, small pixel tufts create patches without a fuzzy noise overlay.
	for i: int in range(1150):
		var x: int = 16 + _hash(i, 83, world_seed) % 1248
		var y: int = 410 + _hash(i, 137, world_seed) % 294
		var p_off: int = (y * 1280 + x) * 3
		var pr: int = data[p_off]; var pg: int = data[p_off + 1]; var pb: int = data[p_off + 2]
		if not ((pr == g0r and pg == g0g and pb == g0b) or (pr == g1r and pg == g1g and pb == g1b) or (pr == g2r and pg == g2g and pb == g2b)):
			continue
		for dx_dy: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -2)]:
			var o := ((y + dx_dy.y) * 1280 + (x + dx_dy.x)) * 3
			data[o] = drk_r; data[o + 1] = drk_g; data[o + 2] = drk_b
		var l1 := ((y - 2) * 1280 + x) * 3
		data[l1] = lgt_r; data[l1 + 1] = lgt_g; data[l1 + 2] = lgt_b
		var l2 := ((y - 1) * 1280 + (x + 2)) * 3
		data[l2] = lgt_r; data[l2 + 1] = lgt_g; data[l2 + 2] = lgt_b

	# Sandy flecks and little pebbles are grouped around the exposed upper flats.
	var flr := FLECK_LIGHT.r8; var flg := FLECK_LIGHT.g8; var flb := FLECK_LIGHT.b8
	var fdr := FLECK_DARK.r8; var fdg := FLECK_DARK.g8; var fdb := FLECK_DARK.b8
	for i: int in range(210):
		var x: int = 14 + _hash(i, 29, world_seed) % 1250
		var y: int = 198 + _hash(i, 47, world_seed) % 182
		var o := (y * 1280 + x) * 3
		data[o] = flr; data[o + 1] = flg; data[o + 2] = flb
		if i % 3 == 0:
			data[o + 3] = fdr; data[o + 4] = fdg; data[o + 5] = fdb
	var image := Image.create_from_data(1280, 720, false, Image.FORMAT_RGB8, data)
	_terrain = ImageTexture.create_from_image(image)

# Presentation regions around existing doors and work areas. Offsets set the
# shape of the ground cover, while Bridge owns the actual landmark positions.
func _coastal_ground_regions(landmarks: Dictionary, roads: Array, geometry: Dictionary) -> Array[Dictionary]:
	var regions: Array[Dictionary] = []
	for row: Array in [
		["coop", Vector2(18,-6), Vector2(34,24), "farm"],
		["barn", Vector2(11,20), Vector2(33,14), "farm"],
		["minecart", Vector2(9,-8), Vector2(33,19), "mine"],
		["mine", Vector2(-3,-13), Vector2(38,24), "mine"],
		["quarry", Vector2(-5,7), Vector2(30,17), "mine"]
	]:
		var anchor: Variant = landmarks.get(row[0])
		if anchor is Vector2:
			regions.append({"center":anchor + row[1], "radius":row[2], "kind":row[3]})
	var market := _market_forecourt(roads,geometry)
	if not market.is_empty():
		regions.append(market)
	else:
		var outline := _market_court_outline(roads)
		if not outline.is_empty():
			regions.append({"outline":outline,"kind":"village"})
	return regions

func _village_door_aprons(geometry: Dictionary) -> Array[Dictionary]:
	var aprons: Array[Dictionary] = []
	for row: Variant in geometry.get("landmarks",[]):
		if not row is Dictionary or not row.get("pos") is Vector2 or not row.get("exit_normal") is Vector2: continue
		var id := str(row.get("id",""))
		if id not in ["home","shop","saloon","hall","museum","smith","greenhouse"]: continue
		if id == "greenhouse" and not _terrain_has_greenhouse: continue
		var foot: Vector2 = row.pos
		var forward: Vector2 = row.exit_normal.normalized()
		if not forward.is_finite() or forward == Vector2.ZERO: continue
		var side := forward.orthogonal()
		var depth := 7.0 if id in ["home","greenhouse"] else 10.0
		# Short aprons mark the door side of each building. Connections
		# between aprons continue to come from Core's streets.
		var outline := PackedVector2Array([
			foot-side*5.0, foot+side*5.0,
			foot+forward*depth+side*4.0, foot+forward*depth-side*4.0
		])
		var edges: Array[PackedVector2Array] = []
		for direction: float in [-1.0,1.0]:
			var alongside := side*direction
			edges.append(PackedVector2Array([
				foot+forward*2.0+alongside*5.0,
				foot+forward*(depth-1.0)+alongside*4.5
			]))
		aprons.append({"outline":outline,"kind":"village","stone":true,"edges":edges})
	return aprons

func _paint_chen_alley_edges(image: Image, mask: Image, roads: Array) -> void:
	for road: Dictionary in roads:
		if road.get("id") != "chen_home_lane": continue
		var points := PackedVector2Array(road.get("points",[]))
		if points.size() < 2: return
		var end := points[-1]
		var segment := end-points[-2]
		var depth := minf(7.0,segment.length())
		if depth < 3.0: return
		var forward := segment.normalized()
		var side := forward.orthogonal()
		var half_width := float(road.width)*0.5
		var edges: Array[PackedVector2Array] = []
		for direction: float in [-1.0,1.0]:
			var verge := side*direction*(half_width+1.5)
			edges.append(PackedVector2Array([end-forward*depth+verge,end-forward*2.0+verge]))
		var paving := PackedVector2Array([
			end+side*half_width,end-side*half_width,
			end-forward*depth-side*half_width,end-forward*depth+side*half_width
		])
		_paint_village_edges(image,mask,{"edges":edges,"outline":paving})
		return

func _road_span(points: PackedVector2Array, first: Vector2, last: Vector2) -> PackedVector2Array:
	var from := points.find(first)
	var to := points.find(last)
	if from < 0 or to < 0 or from == to: return PackedVector2Array()
	var span := points.slice(mini(from,to),maxi(from,to)+1)
	if from > to: span.reverse()
	return span

func _harbor_work_outlines(roads: Array) -> Array[PackedVector2Array]:
	var yards: Array[PackedVector2Array] = []
	var paths := {}
	for road: Variant in roads:
		if not road is Dictionary: continue
		var id := str(road.get("id",""))
		if id in ["harbor_work_yard","boatyard_street_link","main_street","sea_boardwalk"]:
			paths[id] = PackedVector2Array(road.get("points",[]))
	var yard: PackedVector2Array = paths.get("harbor_work_yard",PackedVector2Array())
	var spur: PackedVector2Array = paths.get("boatyard_street_link",PackedVector2Array())
	var street: PackedVector2Array = paths.get("main_street",PackedVector2Array())
	var boardwalk: PackedVector2Array = paths.get("sea_boardwalk",PackedVector2Array())
	if yard.size() < 2 or spur.size() < 2 or yard[-1] != spur[0] or boardwalk.size() < 2:
		return yards
	var street_span := _road_span(street,spur[-1],boardwalk[0])
	var pier_span := _road_span(boardwalk,boardwalk[0],yard[0])
	if street_span.is_empty() or pier_span.is_empty(): return yards
	var outline := yard.duplicate()
	outline.append_array(spur.slice(1))
	outline.append_array(street_span.slice(1))
	outline.append_array(pier_span.slice(1,pier_span.size()-1))
	if Geometry2D.triangulate_polygon(outline).is_empty(): return yards
	yards.append(outline)
	# Dry frontage opposite the spur stays connected to the harbor across
	# the existing street. The ground mask still owns all physical clearance.
	var frontage_pad := street_span.duplicate()
	var quay_end := frontage_pad[-1]
	var spur_end := frontage_pad[0]
	for edge: Vector2 in [quay_end,spur_end]:
		frontage_pad.append(edge+Vector2(0.0,24.0))
	if not Geometry2D.triangulate_polygon(frontage_pad).is_empty():
		yards.append(frontage_pad)
	# The adjacent apron follows the boatyard spur and the next two street
	# segments, with its shore edge at the boatyard service end of the spur.
	var join := street.find(spur[-1])
	var toward_pier := signi(street.find(boardwalk[0])-join)
	var apron_end := join-toward_pier*2
	if apron_end < 0 or apron_end >= street.size(): return yards
	var frontage := _road_span(street,spur[-1],street[apron_end])
	if frontage.size() < 3 or frontage[-1].x <= spur[0].x or frontage[-1].y <= spur[0].y: return yards
	var apron := spur.duplicate()
	apron.append_array(frontage.slice(1))
	apron.append(Vector2(frontage[-1].x,spur[0].y))
	if not Geometry2D.triangulate_polygon(apron).is_empty():
		yards.append(apron)
	return yards

func _market_forecourt(roads: Array, geometry: Dictionary) -> Dictionary:
	var lane := PackedVector2Array()
	var entrance := PackedVector2Array()
	var width := 0.0
	for row: Variant in roads:
		if not row is Dictionary: continue
		match str(row.get("id","")):
			"market_lane":
				lane = PackedVector2Array(row.get("points",[]))
				width = float(row.get("width",0.0))
			"saloon_front_link": entrance = PackedVector2Array(row.get("points",[]))
	if lane.size() < 3 or entrance.size() < 2 or not is_finite(width) or width <= 0.0: return {}
	var saloon: Variant
	var board: Dictionary = {}
	for landmark: Variant in geometry.get("landmarks",[]):
		if not landmark is Dictionary: continue
		match str(landmark.get("id","")):
			"saloon": saloon = landmark.get("pos")
			"board": board = landmark
	var gate: Variant = board.get("pos")
	var clearance := float(board.get("radius",0.0))
	if not saloon is Vector2 or not gate is Vector2 or not is_finite(clearance) or clearance <= 0.0: return {}
	if lane[0] == gate: lane.reverse()
	if entrance[0] == saloon: entrance.reverse()
	if lane[-1] != gate or entrance[-1] != saloon or entrance[0] != lane[0]: return {}
	var base_found := false
	for base: Variant in geometry.get("building_bases",[]):
		if base is Dictionary and base.get("id") == "saloon" and base.get("pos") == saloon:
			base_found = true
			break
	if not base_found: return {}
	var lane_start := lane[1]
	var lane_end := lane[-1]
	var along := (lane_end-lane_start).normalized()
	if along == Vector2.ZERO or not along.is_finite() or lane_start.distance_to(lane_end) < 24.0: return {}
	var east := along.orthogonal()
	if east.x < 0.0: east = -east
	var south_outer := lane_start+along*4.0+east*(width*0.5+10.0)
	var north_outer := lane_end-along*8.0+east*(width*0.5+10.0)
	var outline := PackedVector2Array()
	for i in range(1,lane.size()):
		outline.append(lane[i]+east*(width*0.5))
	outline.append(north_outer)
	outline.append(south_outer)
	if Geometry2D.triangulate_polygon(outline).is_empty(): return {}
	# Two open, ground-level edges describe a forecourt without a painted loop.
	var curb: Array[PackedVector2Array] = [
		PackedVector2Array([south_outer.lerp(north_outer,0.1),south_outer.lerp(north_outer,0.42)]),
		PackedVector2Array([south_outer.lerp(north_outer,0.53),south_outer.lerp(north_outer,0.8)])
	]
	return {"outline":outline,"kind":"village","stone":true,"edges":curb,"clear_center":gate,"clear_radius":clearance}

func _market_court_outline(roads: Array) -> PackedVector2Array:
	var inner := PackedVector2Array()
	var outer := PackedVector2Array()
	for row: Variant in roads:
		if not row is Dictionary: continue
		match str(row.get("id","")):
			"market_square_inner": inner = PackedVector2Array(row.get("points",[]))
			"market_square_outer": outer = PackedVector2Array(row.get("points",[]))
	if inner.size() < 2 or outer.size() < 2 or inner[0] == inner[-1]:
		return PackedVector2Array()
	if inner[0] == outer[-1] and inner[-1] == outer[0]: outer.reverse()
	if inner[0] != outer[0] or inner[-1] != outer[-1]: return PackedVector2Array()
	var outline := inner.duplicate()
	for i in range(outer.size()-2,0,-1):
		outline.append(outer[i])
	if outline.size() < 3 or Geometry2D.triangulate_polygon(outline).is_empty(): return PackedVector2Array()
	return outline

func _mark_ground_rect(mask: Image, area: Rect2) -> void:
	var start := Vector2i((area.position / PIXEL).floor())
	var finish := Vector2i((area.end / PIXEL).ceil())
	var pixels := Rect2i(start,finish-start).intersection(Rect2i(Vector2i.ZERO,mask.get_size()))
	if pixels.has_area():
		mask.fill_rect(pixels,Color.WHITE)

func _coastal_ground_exclusion_mask(geometry: Dictionary, land_y: float, size: Vector2i, exclude_roads: bool = true) -> Image:
	var mask := Image.create(size.x,size.y,false,Image.FORMAT_L8)
	mask.fill(Color.BLACK)
	_mark_ground_rect(mask,Rect2(0,0,size.x * PIXEL,land_y))
	for key: String in ["building_bases","roads","walk_surfaces","water_bodies"]:
		if not geometry.get(key) is Array:
			mask.fill(Color.WHITE)
			return mask
	for base: Dictionary in geometry.building_bases:
		var top_left: Vector2 = base.pos + Vector2(base.left,base.top)
		var extent := Vector2(float(base.right)-float(base.left),float(base.bottom)-float(base.top))
		_mark_ground_rect(mask,Rect2(top_left,extent).grow(1.0))
	for tile: Dictionary in _state.get("farm",[]):
		if tile.get("pos") is Vector2:
			_mark_ground_rect(mask,Rect2(tile.pos-Vector2(4,4),Vector2(8,8)))
	for key: String in ["walk_surfaces","water_bodies"]:
		for surface: Dictionary in geometry[key]:
			if key == "water_bodies" and int(surface.get("kind",-1)) == 0: continue
			var polygon := PackedVector2Array(surface.get("polygon",[]))
			if polygon.size() < 3: continue
			var bounds := Rect2(polygon[0],Vector2.ZERO)
			for point: Vector2 in polygon: bounds = bounds.expand(point)
			# A small conservative margin keeps decoration off shore and deck edges.
			_mark_ground_rect(mask,bounds.grow(1.0))
	if exclude_roads:
		_exclude_coastal_roads(mask,geometry.roads)
	return mask

func _exclude_coastal_roads(mask: Image, roads: Array) -> void:
	var size := mask.get_size()
	for segment: Dictionary in _road_segments(roads):
		var a: Vector2 = segment.a
		var b: Vector2 = segment.b
		var radius := float(segment.width)*0.5 + 0.5
		var bounds := Rect2(a,Vector2.ZERO).expand(b).grow(radius)
		var first := Vector2i((bounds.position/PIXEL).floor()).max(Vector2i.ZERO)
		var last := Vector2i((bounds.end/PIXEL).ceil()).min(size)
		for y in range(first.y,last.y):
			for x in range(first.x,last.x):
				var point := Vector2(x,y)*PIXEL
				if point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point,a,b)) <= radius*radius:
					mask.set_pixel(x,y,Color.WHITE)

func _ground_clear(mask: Image, area: Rect2) -> bool:
	var start := Vector2i((area.position / PIXEL).floor())
	var finish := Vector2i((area.end / PIXEL).ceil())
	if start.x < 0 or start.y < 0 or finish.x > mask.get_width() or finish.y > mask.get_height(): return false
	for y in range(start.y,finish.y):
		for x in range(start.x,finish.x):
			if mask.get_pixel(x,y).r > 0.5: return false
	return true

# Merge occupied half-unit cells across all eligible road rectangles before
# sending spans to Art. A margin keeps each stroke inside the road and off
# blocked ground even on diagonal segments.
func _village_paving_rows(roads: Array, mask: Image) -> Array[PackedVector2Array]:
	var eligible: Array = []
	for road: Variant in roads:
		if road is Dictionary and str(road.get("id","")) in [
			"main_street","market_approach","market_lane","market_square_inner","market_square_outer",
			"civic_street","hall_board_link","shop_front_link","saloon_front_link","museum_front_link","chen_home_lane"
		]:
			eligible.append(road)
	var coverage := Image.create(mask.get_width(),mask.get_height(),false,Image.FORMAT_L8)
	var limits := Rect2i()
	for segment: Dictionary in _road_segments(eligible):
		var bounds: Rect2 = segment.bounds
		var start := Vector2i((bounds.position/PIXEL).floor()).max(Vector2i.ZERO)
		var finish := Vector2i((bounds.end/PIXEL).ceil()).min(mask.get_size())
		var pixels := Rect2i(start,finish-start)
		if not pixels.has_area(): continue
		limits = limits.merge(pixels) if limits.has_area() else pixels
		var a: Vector2 = segment.a
		var delta: Vector2 = segment.delta
		var length := delta.length()
		var tangent := delta/length
		var normal := tangent.orthogonal()
		var half_width := float(segment.width)*0.5-0.75
		for y in range(ceili(float(start.y)/4.0)*4,finish.y,4):
			if y == 0 or y+1 >= mask.get_height(): continue
			for x in range(start.x,finish.x):
				var relative := Vector2(x,y)*PIXEL-a
				var along := relative.dot(tangent)
				if along < 0.75 or along > length-0.75 or absf(relative.dot(normal)) > half_width: continue
				if mask.get_pixel(x,y-1).r > 0.5 or mask.get_pixel(x,y).r > 0.5 or mask.get_pixel(x,y+1).r > 0.5: continue
				coverage.set_pixel(x,y,Color.WHITE)
	var rows: Array[PackedVector2Array] = []
	if not limits.has_area(): return rows
	for y in range(ceili(float(limits.position.y)/4.0)*4,limits.end.y,4):
		var left := -1
		for x in range(limits.position.x,limits.end.x+1):
			if x < limits.end.x and coverage.get_pixel(x,y).r > 0.5:
				if left < 0: left = x
			elif left >= 0:
				if (x-1-left)*PIXEL >= 3.0:
					rows.append(PackedVector2Array([Vector2(left,y)*PIXEL,Vector2(x-1,y)*PIXEL]))
				left = -1
	return rows

func _cache_harbor_work(geometry: Dictionary, roads: Array, ground_mask: Image) -> void:
	var reserved: Variant = geometry.get("decor_exclusions")
	var sites: Variant = geometry.get("fish_sites")
	if not reserved is Array or not sites is Array: return
	var yards := _harbor_work_outlines(roads)
	if yards.is_empty(): return
	var mask := ground_mask.duplicate() as Image
	for area: Variant in reserved:
		if not area is Rect2 or not area.has_area() or not area.position.is_finite() or not area.size.is_finite(): return
		_mark_ground_rect(mask,area)
	for site: Variant in sites:
		if not site is Dictionary: return
		var radius := float(site.get("radius",0.0))
		if not is_finite(radius) or radius < 0.0: return
		for key: String in ["standing","cast"]:
			var point: Variant = site.get(key)
			if not point is Vector2 or not point.is_finite(): return
			_mark_ground_rect(mask,Rect2(point,Vector2.ZERO).grow(maxf(radius,1.0)))
	for polygon: PackedVector2Array in yards:
		var site := _fit_harbor_work(polygon,mask.duplicate() as Image)
		if not site.is_empty(): _village_harbor_sites.append(site)

func _fit_harbor_work(polygon: PackedVector2Array, mask: Image) -> Dictionary:
	var bounds := Rect2(polygon[0],Vector2.ZERO)
	for point: Vector2 in polygon: bounds = bounds.expand(point)
	var first := Vector2i((bounds.position/PIXEL).floor()).max(Vector2i.ZERO)
	var last := Vector2i((bounds.end/PIXEL).ceil()).min(mask.get_size())
	var exclusions: Array = []
	# Convert local blocked cells to horizontal Rect2 runs for Art's guard.
	# The same raster excludes the exterior while searching for a placement.
	for y in range(first.y,last.y):
		var left := -1
		for x in range(first.x,last.x+1):
			if x < last.x and mask.get_pixel(x,y).r > 0.5:
				if left < 0: left = x
			elif left >= 0:
				exclusions.append(Rect2(Vector2(left,y)*PIXEL,Vector2(x-left,1)*PIXEL))
				left = -1
			if x < last.x and not Geometry2D.is_point_in_polygon(Vector2(x,y)*PIXEL,polygon):
				mask.set_pixel(x,y,Color.WHITE)
	var center := bounds.get_center()
	var candidates: Array[Vector2] = []
	for y in range(ceili(bounds.position.y+6.0),floori(bounds.end.y-6.0)+1):
		for x in range(ceili(bounds.position.x+9.0),floori(bounds.end.x-9.0)+1):
			var point := Vector2(x,y)
			if _ground_clear(mask,_harbor_footprint(point).grow(0.5)):
				candidates.append(point)
	if candidates.is_empty(): return {}
	candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(center) < b.distance_squared_to(center))
	return {"polygon":polygon,"candidates":candidates,"exclusions":exclusions,"bounds":bounds}

func _harbor_footprint(center: Vector2) -> Rect2:
	return Rect2(center-Vector2(9,6),Vector2(18,12))

func _draw_village_harbor_work() -> void:
	if _village_harbor_sites.is_empty(): return
	var occupied: Array[Rect2] = []
	for key: String in ["machines","machine_sites","fruit_trees","plots"]:
		var entities: Variant = _state.get(key)
		if not entities is Array: return
		for row: Variant in entities:
			if not row is Dictionary or not row.get("pos") is Vector2 or not row.pos.is_finite(): return
			occupied.append(Rect2(row.pos,Vector2.ZERO).grow(8.0))
	# Outdoor objects are queued but not painted yet. Use their actual
	# destination rectangles, with the same crop, scale and anchor as paint.
	for object: Dictionary in _objects:
		occupied.append(_object_rect(object).abs().grow(1.0))
	for site: Dictionary in _village_harbor_sites:
		var exclusions: Array = site.exclusions.duplicate()
		for area: Rect2 in occupied:
			if area.intersects(site.bounds): exclusions.append(area)
		for point: Vector2 in site.candidates:
			var footprint := _harbor_footprint(point)
			if exclusions.any(func(area: Rect2) -> bool: return footprint.intersects(area)): continue
			draw_rect(footprint,COASTAL_STONE.lerp(COASTAL_SUNLIT_STONE,0.32))
			draw_line(footprint.position+Vector2(0,1),Vector2(footprint.end.x,footprint.position.y+1),COASTAL_SUNLIT_STONE,PIXEL)
			_art.draw_village_harbor_work(self,point,site.polygon,exclusions,true)
			_village_harbor_selected_anchor = point
			return

func _make_coastal_ground(image: Image, geometry: Dictionary, broad: FastNoiseLite, world_seed: int) -> void:
	var land_y := clampf(float(geometry.get("village_top",200.0)),0.0,360.0)
	var sand := Color(SEASON_GROUND[_season].sand).lerp(Color("c7b38a"),0.58)
	var grass := _grass[0].lerp(Color("878f6e"),0.52)
	var grass_dark := grass.darkened(0.045)
	var grass_light := grass.lightened(0.026)
	var sand_dark := sand.darkened(0.035)
	for x in range(image.get_width()):
		var wx := float(x) * PIXEL
		var edge := land_y + broad.get_noise_2d(wx,land_y)*3.0
		for y in range(image.get_height()):
			var wy := float(y) * PIXEL
			var variation := broad.get_noise_2d(wx,wy)
			var weight := clampf(variation*0.65+0.5,0.0,1.0)
			var color := grass_dark.lerp(grass_light,weight)
			if wy < edge + 1.0:
				color = sand_dark.lerp(sand,weight).lerp(color,smoothstep(edge-1.5,edge+1.0,wy))
			image.set_pixel(x,y,color)
	# Earth color reaches under the road. Only solid-looking plants need
	# the wider mandatory road clearance.
	var mask := _coastal_ground_exclusion_mask(geometry,land_y,image.get_size(),false)
	var landmarks := {}
	for point: Variant in geometry.get("landmarks",[]):
		if point is Dictionary and point.get("pos") is Vector2:
			landmarks[str(point.get("id",""))] = point.pos
	var roads: Variant = geometry.get("roads")
	var regions := _coastal_ground_regions(landmarks,roads if roads is Array else [],geometry)
	regions.append_array(_village_door_aprons(geometry))
	var edge_mask := mask.duplicate() as Image
	_coastal_access_rows = _coastal_access_thresholds(geometry)
	if roads is Array:
		_village_stone_rows = _village_paving_rows(roads,mask)
		_exclude_coastal_roads(edge_mask,roads)
		_cache_harbor_work(geometry,roads,edge_mask)
		_paint_chen_alley_edges(image,edge_mask,roads)
	var materials := {
		"village":[Color("bb9b6d"),Color("cfb58a"),Color("a68659")],
		"farm":[Color("a79763"),Color("c5ad78"),Color("958a5c")],
		"mine":[Color("989180"),Color("b3aa94"),Color("80786a")]
	}
	for region: Dictionary in regions:
		var colors: Array = materials[region.kind]
		if region.has("outline"):
			_paint_coastal_court(image,mask,broad,region,colors[0])
			_paint_village_edges(image,edge_mask,region)
		else:
			_paint_coastal_ground_patch(image,mask,broad,region,colors,world_seed)
	if roads is Array: _exclude_coastal_roads(mask,roads)
	for point: Vector2 in landmarks.values():
		_mark_ground_rect(mask,Rect2(point-Vector2(8,8),Vector2(16,16)))
	_seed_coastal_plant_groups(mask,broad,land_y,world_seed,landmarks)

func _paint_coastal_court(image: Image, mask: Image, broad: FastNoiseLite, region: Dictionary, earth: Color) -> void:
	var outline: PackedVector2Array = region.outline
	var clear_center: Vector2 = region.get("clear_center",Vector2.ZERO)
	var clear_radius := float(region.get("clear_radius",0.0))
	var stone := bool(region.get("stone",false))
	var dark := COASTAL_STONE if stone else earth
	var light := COASTAL_SUNLIT_STONE if stone else Color("c9ae85")
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point: Vector2 in outline: bounds = bounds.expand(point)
	var start := Vector2i((bounds.position/PIXEL).floor()).max(Vector2i.ZERO)
	var finish := Vector2i((bounds.end/PIXEL).ceil()).min(image.get_size())
	for y in range(start.y,finish.y):
		var course := floori(float(y)/8.0)
		for x in range(start.x,finish.x):
			if mask.get_pixel(x,y).r > 0.5: continue
			var at := Vector2(x,y)*PIXEL
			if clear_radius > 0.0 and at.distance_squared_to(clear_center) <= clear_radius*clear_radius: continue
			if Geometry2D.is_point_in_polygon(at,outline):
				var variation := clampf(broad.get_noise_2d(at.x,at.y)*0.45+0.5,0.0,1.0)
				var tone := dark.lerp(light,variation*0.8)
				if stone and (y%8 == 0 or (x+5*course)%16 == 0):
					tone = tone.darkened(0.07)
				image.set_pixel(x,y,tone)
				# Keep the centre of the shared court clear of decorative plants.
				mask.set_pixel(x,y,Color.WHITE)

func _paint_village_edges(image: Image, mask: Image, region: Dictionary) -> void:
	var clear_center: Vector2 = region.get("clear_center",Vector2.ZERO)
	var clear_radius := float(region.get("clear_radius",0.0))
	for edge: PackedVector2Array in region.get("edges",[]):
		var a := edge[0]
		var delta := edge[1]-a
		var steps := ceili(delta.length()/PIXEL)
		var side := delta.normalized().orthogonal()
		for step in range(steps):
			var at := _snap_point(a+delta*(float(step)/steps))
			if clear_radius > 0.0 and at.distance_squared_to(clear_center) <= clear_radius*clear_radius: continue
			if step%7 < 5 and _ground_clear(mask,Rect2(at,Vector2.ONE*PIXEL)):
				image.set_pixelv(Vector2i(at/PIXEL),COASTAL_STONE.darkened(0.17))
			# Low, discontinuous groundcover at the edges, clear of the
			# passage and kept on the same side as the planted verge.
			if step%11 not in [2,3,4]: continue
			var tuft := _snap_point(at+side*1.5)
			if Geometry2D.is_point_in_polygon(tuft,region.outline):
				tuft = _snap_point(at-side*1.5)
			if clear_radius > 0.0 and tuft.distance_squared_to(clear_center) <= clear_radius*clear_radius: continue
			if _ground_clear(mask,Rect2(tuft,Vector2.ONE*PIXEL)):
				image.set_pixelv(Vector2i(tuft/PIXEL),COASTAL_VERGE.lightened(0.11) if step%11 == 3 else COASTAL_VERGE)

func _paint_coastal_ground_patch(image: Image, mask: Image, broad: FastNoiseLite, region: Dictionary, colors: Array, world_seed: int) -> void:
	var center: Vector2 = region.center
	var radius: Vector2 = region.radius
	var start := Vector2i(((center-radius*1.18)/PIXEL).floor()).max(Vector2i.ZERO)
	var finish := Vector2i(((center+radius*1.18)/PIXEL).ceil()).min(image.get_size())
	for y in range(start.y,finish.y):
		for x in range(start.x,finish.x):
			if mask.get_pixel(x,y).r > 0.5: continue
			var at := Vector2(x,y)*PIXEL
			var shape := ((at-center)/radius).length()
			var irregularity := broad.get_noise_2d(at.x*3.0+78.0,at.y*3.0)
			var margin := 1.0-shape+irregularity*0.12
			if margin <= 0.0: continue
			var base: Color = colors[0]
			var tone := base.lerp(colors[1],clampf(irregularity*0.45+0.5,0.0,1.0)*0.55)
			if region.kind == "farm":
				tone = tone.lerp(_grass[0],0.35)
			var paint := image.get_pixel(x,y).lerp(tone,smoothstep(0.0,0.43,margin)*0.8)
			var grain := _hash(x,y,world_seed)
			if margin > 0.25 and grain%61 == 0: paint = paint.lerp(colors[2],0.55)
			elif margin > 0.25 and grain%103 == 0: paint = paint.lerp(colors[1],0.55)
			image.set_pixel(x,y,paint)

func _seed_coastal_plant_groups(mask: Image, broad: FastNoiseLite, land_y: float, world_seed: int, landmarks: Dictionary) -> void:
	for row: Array in [
		["boatyard",Vector2(39,6)],["boatyard",Vector2(-27,20)],
		["hall",Vector2(-37,12)],["museum",Vector2(25,-15)],["smith",Vector2(27,8)],
		["home",Vector2(-26,23)],["coop",Vector2(32,-8)],["barn",Vector2(11,28)],
		["greenhouse",Vector2(33,14)],["minecart",Vector2(-23,-4)],["quarry",Vector2(-22,14)]
	]:
		if row[0] == "greenhouse" and not _terrain_has_greenhouse: continue
		var anchor: Variant = landmarks.get(row[0])
		if not anchor is Vector2: continue
		var center: Vector2 = anchor + row[1]
		for i in range(6):
			var offset := Vector2(posmod(_hash(i,19,int(center.x)+world_seed),37)-18,posmod(_hash(i,77,int(center.y)+world_seed),23)-11)
			var point := _snap_point(center+offset)
			if point.y < land_y+8.0 or broad.get_noise_2d(point.x,point.y) < -0.55: continue
			var plant_id: int = [1,0,1,0,1,0][i]
			var height: float = [3.0,4.0,3.0,5.0,4.0,3.0][i]
			var footprint := Rect2(point-Vector2(7,height),Vector2(14,height+2))
			if not _ground_clear(mask,footprint): continue
			var near_existing := false
			for plant: Dictionary in _coastal_plant_groups:
				if point.distance_squared_to(plant.pos) < 25.0:
					near_existing = true
					break
			if not near_existing:
				_coastal_plant_groups.append({"pos":point,"height":height,"footprint":footprint,"id":plant_id})

func _create_plant_layout() -> void:
	_plants = [
		{"id":4,"p":Vector2(27,228),"h":30.0},{"id":0,"p":Vector2(34,238),"h":7.0},
		{"id":4,"p":Vector2(109,225),"h":30.0},{"id":0,"p":Vector2(102,234),"h":7.0},
		{"id":2,"p":Vector2(91,239),"h":5.0},{"id":0,"p":Vector2(113,239),"h":6.0},
		{"id":4,"p":Vector2(202,227),"h":31.0},{"id":0,"p":Vector2(191,233),"h":7.0},
		{"id":2,"p":Vector2(182,241),"h":5.0},{"id":3,"p":Vector2(285,233),"h":32.0},
		{"id":0,"p":Vector2(277,241),"h":7.0},{"id":2,"p":Vector2(270,246),"h":5.0},
		{"id":4,"p":Vector2(303,285),"h":30.0},{"id":0,"p":Vector2(294,292),"h":7.0},
		{"id":3,"p":Vector2(137,298),"h":30.0},{"id":0,"p":Vector2(147,300),"h":7.0},
		{"id":0,"p":Vector2(94,271),"h":7.0},{"id":2,"p":Vector2(95,275),"h":5.0},
		{"id":4,"p":Vector2(353,237),"h":30.0},{"id":4,"p":Vector2(399,249),"h":31.0},
		{"id":3,"p":Vector2(460,285),"h":30.0},{"id":0,"p":Vector2(470,291),"h":7.0},
		{"id":4,"p":Vector2(554,255),"h":31.0},{"id":0,"p":Vector2(564,260),"h":7.0}
	]

func _is_coastal_layout() -> bool:
	var geometry: Variant = _state.get("layout_geometry")
	return geometry is Dictionary and int(geometry.get("layout_id", 1)) == 2

func _draw_legacy_pier() -> void:
	for x: int in range(104,128,4):
		draw_rect(Rect2(x,178,3.5,51),Color("ac713d"))
		draw_rect(Rect2(x,178,0.5,51),Color("d49752"))
		draw_rect(Rect2(x+3,178,0.5,51),Color("79482c"))
	for point: Vector2 in [Vector2(104,181),Vector2(127,181),Vector2(104,226),Vector2(127,226)]:
		draw_rect(Rect2(point-Vector2(1,0.5),Vector2(2,1.5)),Color("774a30"))
		draw_rect(Rect2(point-Vector2(0.5,0.5),Vector2(1,0.5)),Color("d6a464"))

# Inland polygons can overlap the ocean's *maximum* tidal domain. Paint only
# the part on the landward side of the actual per-x waterline, so submerged
# river geometry does not become a vertical stripe on top of the open sea.
func _inland_water_row_segments(polygon: PackedVector2Array) -> Array[PackedVector2Array]:
	var visible: Array[PackedVector2Array] = []
	for row: PackedVector2Array in _art.coastal_polygon_rows(polygon, 1.0):
		var first := row[0].x
		var last := row[1].x
		var y := row[0].y
		var begin := NAN
		var x := first
		while x <= last:
			var dry_side := y >= _waterline(x)
			if dry_side and is_nan(begin): begin = x
			if not dry_side and not is_nan(begin):
				var end := maxf(begin, x - PIXEL)
				if end > begin: visible.append(PackedVector2Array([Vector2(begin,y),Vector2(end,y)]))
				begin = NAN
			x += PIXEL
		if not is_nan(begin) and last > begin:
			visible.append(PackedVector2Array([Vector2(begin,y),Vector2(last,y)]))
	return visible

func _draw_inland_water_above_tide(polygon: PackedVector2Array, lake: bool = false) -> void:
	var rows := _inland_water_row_segments(polygon)
	for row: PackedVector2Array in rows:
		draw_line(row[0], row[1], Color("6ca9ae"), 1.0)
	if lake: _art.draw_coastal_lake_details(self, rows)

# Small deterministic worn and grass-coloured marks remain inside each
# authoritative road stroke. They are pixels only, never geometry or terrain.
func _coastal_road_marks(points: PackedVector2Array, width: float, seed_value: int) -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	if points.size() < 2 or not is_finite(width) or width < 3.0: return marks
	for i: int in range(points.size()-1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		if not is_finite(a.x) or not is_finite(a.y) or not is_finite(b.x) or not is_finite(b.y): return []
		var delta := b-a
		var length := delta.length()
		if length < 4.0: continue
		var tangent := delta / length
		var normal := Vector2(-tangent.y,tangent.x)
		var count := mini(100, int(length / 6.0))
		for j: int in range(count):
			var h := _hash(i,j,seed_value)
			var t := (float(j)+0.2+float(h%61)*0.01)/float(count)
			var is_edge := h%3 == 0
			var sign_value := -1.0 if h%2 == 0 else 1.0
			var offset := sign_value * (width*0.5-0.75 if is_edge else float(h%5)*0.12)
			var pos := a + delta*t + normal*offset
			var half_length := minf(0.75, minf(length*t, length*(1.0-t)))
			if half_length <= 0.0: continue
			marks.append({"a":pos-tangent*half_length,"b":pos+tangent*half_length,"edge":is_edge})
	return marks

# Materials are keyed to the Core road catalogue. Unknown roads use the
# village treatment and are still drawn with their projected point and width.
func _road_style(road_id: String) -> String:
	match road_id:
		"farm_gate_link","western_daily_loop","home_front_link","greenhouse_link","coop_front_link","barn_front_link":
			return "farm"
		"east_mountain","mine_service_yard","minecart_service_link","quarry_link","dike_service_lane":
			return "mine"
		_:
			return "village"

func _road_segments(roads: Array) -> Array[Dictionary]:
	var segments: Array[Dictionary] = []
	for road: Variant in roads:
		if not road is Dictionary: continue
		var points := PackedVector2Array(road.get("points", []))
		var width := float(road.get("width", 0.0))
		if not is_finite(width) or width <= 0.0: continue
		for i in range(points.size()-1):
			var a: Vector2 = points[i]
			var b: Vector2 = points[i+1]
			if is_finite(a.x) and is_finite(a.y) and is_finite(b.x) and is_finite(b.y) and a.distance_to(b) > 0.001:
				var radius := width*0.5+0.1
				var low := Vector2(minf(a.x,b.x),minf(a.y,b.y))-Vector2.ONE*radius
				var high := Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+Vector2.ONE*radius
				segments.append({"a":a,"b":b,"width":width,"delta":b-a,"radius":radius,"bounds":Rect2(low,high-low),"style":_road_style(str(road.get("id","")))})
	return segments

func _road_covered(point: Vector2, segments: Array[Dictionary], excluded: int = -1) -> bool:
	for i in range(segments.size()):
		if i == excluded: continue
		var s: Dictionary = segments[i]
		var bounds: Rect2 = s.bounds
		if not bounds.has_point(point): continue
		var radius: float = s.radius
		var delta: Vector2 = s.delta
		var t := clampf((point-s.a).dot(delta)/delta.length_squared(),0.0,1.0)
		if point.distance_squared_to(s.a+delta*t) < radius*radius: return true
	return false

func _road_outer_edges(segments: Array[Dictionary], edge_styles: Variant = null) -> Array[PackedVector2Array]:
	var edges: Array[PackedVector2Array] = []
	for index in range(segments.size()):
		var s: Dictionary = segments[index]
		var delta: Vector2 = s.b-s.a
		var normal := Vector2(-delta.y,delta.x).normalized()
		var steps := maxi(1,ceili(delta.length()/0.5))
		for side: float in [-1.0,1.0]:
			var offset := normal * side * maxf(0.0,float(s.width)*0.5-0.25)
			var run_start := -1
			for i in range(steps+1):
				var exposed := i < steps and not _road_covered(s.a+delta*((float(i)+0.5)/float(steps))+offset,segments,index)
				if exposed and run_start < 0: run_start = i
				if not exposed and run_start >= 0:
					edges.append(PackedVector2Array([s.a+delta*(float(run_start)/steps)+offset,s.a+delta*(float(i)/steps)+offset]))
					if edge_styles is Array: edge_styles.append(str(s.style))
					run_start = -1
	return edges

func _draw_coastal_roads(roads: Array) -> void:
	var road_key := str(roads)
	if road_key != _road_cache_key:
		_road_cache_key = road_key
		_road_edge_styles.clear()
		_road_edge_cache = _road_outer_edges(_road_segments(roads),_road_edge_styles)
	# Paint the small branches first so they meet the main street without
	# a dark transverse line or a loose gravel strip through the junction.
	for primary: bool in [false,true]:
		for road: Variant in roads:
			if not road is Dictionary: continue
			var road_id := str(road.get("id",""))
			var main_route := road_id in ["main_street","market_approach","market_lane","market_square_inner","market_square_outer","civic_street","mine_service_yard"]
			if main_route != primary: continue
			var points := PackedVector2Array(road.get("points",[]))
			var width := float(road.get("width",0.0))
			_art.draw_coastal_road_surface(self,points,width,_road_style(road_id))
	var grass_edge := _grass[0].lerp(COASTAL_VERGE,0.72)
	for i in range(_road_edge_cache.size()):
		var edge := _road_edge_cache[i]
		var style := _road_edge_styles[i]
		var color: Color = ROAD_DETAIL_COLORS[style][0]
		color.a = 0.62
		draw_line(edge[0],edge[1],color,PIXEL)
		var length := edge[0].distance_to(edge[1])
		if length < 5.0 or style == "mine" or i%3 == 0: continue
		var brush_length := minf(1.5,length*0.2)
		var t := float(_hash(i,23,int(length))%47)*0.01+0.24
		var start := edge[0].lerp(edge[1],t)
		var end := start + (edge[1]-edge[0]).normalized()*brush_length
		draw_line(start,end,grass_edge,0.5)
	for road: Variant in roads:
		if not road is Dictionary: continue
		var style := _road_style(str(road.get("id","")))
		# The village stone layer supplies the detail on paved streets.
		if style == "village": continue
		var color: Color = ROAD_DETAIL_COLORS[style][1]
		var points := PackedVector2Array(road.get("points",[]))
		var width := float(road.get("width",0.0))
		var marks := _coastal_road_marks(points,width,int(_state.get("seed",0)))
		for i in range(marks.size()):
			var mark: Dictionary = marks[i]
			if mark.edge or i%3 == 1: continue
			draw_line(mark.a,mark.b,color,0.5)

func _coastal_access_thresholds(geometry: Dictionary) -> Array[PackedVector2Array]:
	var rows: Array[PackedVector2Array] = []
	var crest := float(geometry.get("dike_top",NAN))
	var village := float(geometry.get("village_top",NAN))
	if not is_finite(crest) or not is_finite(village) or crest >= village: return rows
	for surface: Dictionary in geometry.get("walk_surfaces",[]):
		if surface.get("id") != "sea_pier": continue
		var polygon := PackedVector2Array(surface.get("polygon",[]))
		for span: PackedVector2Array in _art.coastal_polygon_rows(polygon,2.0):
			var y := span[0].y
			if absf(y-crest) > 2.0 and absf(y-village) > 2.0: continue
			var left := span[0]+Vector2(1,0)
			var right := span[1]-Vector2(1,0)
			if right.x-left.x <= 1.0: continue
			var half_stroke := Vector2(0,PIXEL*0.5)
			var stroke := PackedVector2Array([left-half_stroke,right-half_stroke,right+half_stroke,left+half_stroke])
			if Geometry2D.clip_polygons(stroke,polygon).is_empty():
				rows.append(PackedVector2Array([left,right]))
			if rows.size() == 8: return rows
	return rows

func _draw_coastal_access_thresholds(mask: Dictionary) -> void:
	var samples: Variant = _state.get("waterline_samples")
	if not mask.get("valid",false) or not samples is Array or samples.size() < 2: return
	var reserved: Array = mask.shore_targets
	var spacing := 640.0/float(samples.size()-1)
	for span: PackedVector2Array in _coastal_access_rows:
		var left := span[0]
		var right := span[1]
		var footprint := Rect2(left-Vector2(0,PIXEL*0.5),Vector2(right.x-left.x,PIXEL))
		if reserved.any(func(area: Rect2) -> bool: return area.intersects(footprint)): continue
		# The highest value of this piecewise linear curve is at an
		# endpoint or a live sample knot inside the strip.
		var deepest := maxf(_waterline(left.x),_waterline(right.x))
		var first := maxi(0,ceili(left.x/spacing))
		var last := mini(samples.size()-1,floori(right.x/spacing))
		for index in range(first,last+1):
			deepest = maxf(deepest,float(samples[index]))
		if is_finite(deepest) and deepest < footprint.position.y:
			draw_line(left,right,COASTAL_STONE,PIXEL)

func _draw_projected_water_and_paths(mask: Dictionary = {}) -> void:
	var geometry: Dictionary = _state.get("layout_geometry", {})
	# The band positions come from Core. Raised surfaces below cover the
	# seawall only where Core projects a real bridge or other walk surface.
	_art.draw_coastal_dike(self, geometry, 640.0)
	for body: Variant in geometry.get("water_bodies", []):
		if not body is Dictionary or int(body.get("kind", -1)) not in [1,2]: continue
		var polygon := PackedVector2Array(body.get("polygon", []))
		if polygon.size() >= 3: _draw_inland_water_above_tide(polygon, int(body.get("kind", -1)) == 2)
	_draw_coastal_roads(geometry.get("roads",[]))
	_art.draw_village_stone_paving(self,_village_stone_rows)
	for surface: Variant in geometry.get("walk_surfaces", []):
		if not surface is Dictionary: continue
		var polygon := PackedVector2Array(surface.get("polygon", []))
		if polygon.size() >= 3: _art.draw_coastal_walk_surface(self, polygon)
	_draw_coastal_access_thresholds(mask)

func _draw_outdoors() -> void:
	if _terrain != null:
		draw_texture_rect(_terrain, Rect2(0,0,640,360),false)
	var samples: Variant = _state.get("waterline_samples", [])
	if samples is Array and samples.size() > 1 and _art.has_method("draw_coastal_water"):
		_art.draw_coastal_water(self, samples, float(_state.get("waterline", 130.0)), _time, 640.0)
	else:
		_draw_sea()
	var mask := _coastal_decoration_exclusions()
	if _is_coastal_layout() and mask.get("valid", false) and samples is Array and samples.size() > 1:
		var geometry: Dictionary = _state.get("layout_geometry",{})
		_art.draw_coastal_flats(self, samples, float(_state.get("waterline",130.0)), int(_state.get("seed",0)), float(geometry.get("dike_top",NAN)), 640.0, mask.rects, true)
	if _is_coastal_layout():
		_draw_projected_water_and_paths(mask)
	else:
		_draw_dike()
	_draw_community_rewards()
	# Core/Bridge landmark coordinates are authoritative; these offsets only
	# align the measured art threshold with that gameplay interaction point.
	var joja_door := _place("joja", Vector2(360,300))
	var bus_stop := _place("bus", Vector2(600,280))
	# The warm atlas threshold is at 61/64 of its height; align that point
	# with Core's interaction position, rather than the image's bottom edge.
	_add_object(_art.building("joja"),joja_door + Vector2(0,32.0 * 3.0 / 64.0),100,32,0.5,true)
	_add_object(_art.travel_bus(),bus_stop + Vector2(0,2.5),100,28,0.5,true)
	if _font != null:
		draw_string(_font,joja_door + Vector2(-6,-16),"潮贸",HORIZONTAL_ALIGNMENT_LEFT,-1,5,Color("fff2cb"))
		draw_string(_font,bus_stop + Vector2(-6,-8),"荒滩车",HORIZONTAL_ALIGNMENT_LEFT,-1,5,Color("634626"))
	_add_object(_art.mine_prop(0,64),_place("mine",Vector2(568,292)),100,32,0.5,true)
	if not _is_coastal_layout(): _draw_legacy_pier()
	if bool(_state.get("has_boat",false)):
		if _is_coastal_layout():
			var dock_water: Variant = _coastal_moored_boat_position()
			if dock_water is Vector2: _add_object(_art.prop(9),dock_water,21,32,0.5,true)
		else:
			_add_object(_art.prop(9),_place("boat_dock",Vector2(112,224)),21,32,0.5,true)
	for entry: Array in [["home",Vector2(72,240),48.0,44.0,0.5],["shop",Vector2(160,232),52.0,44.0,0.78],["saloon",Vector2(232,228),64.0,55.0,0.5]]:
		var feet: Vector2 = _place(str(entry[0]),entry[1])
		_add_object(_art.building(str(entry[0])),feet,float(entry[2]),float(entry[3]),float(entry[4]),true)
		for i: int in range(3):
			var p: Vector2 = _snap_point(feet+Vector2(float(i%2)-2,float(i*2)+1))
			draw_rect(Rect2(p,Vector2(4,1.5)),Color("bfa56e"))
			draw_rect(Rect2(p,Vector2(4,0.5)),Color("ecd294"))
	for entry: Array in [["museum", 0.5], ["smith", 51.5 / 95.0], ["hall", 0.5], ["movie", 0.5]]:
		var feet: Variant = _optional_place(entry[0])
		if feet is Vector2:
			# Atlas measurements: hall step at 64/66, movie step at 67/68.
			var vertical_offset: float = 33.0 * 2.0 / 66.0 if entry[0] == "hall" else 34.0 / 68.0 if entry[0] == "movie" else 0.0
			var visual_feet: Vector2 = feet + Vector2(0,vertical_offset)
			_add_object(_art.building(entry[0]), visual_feet, 64.0, 34.0 if entry[0] == "movie" else 33.0 if entry[0] == "hall" else 44.0, entry[1], true)
	# Draw an identifiable entrance only when Bridge supplies the Core point.
	var greenhouse_door: Variant = _greenhouse_entrance()
	if greenhouse_door is Vector2:
		var g: Vector2 = _snap_point(greenhouse_door)
		draw_rect(Rect2(g-Vector2(15,20),Vector2(30,20)),Color("8b6342"))
		draw_rect(Rect2(g-Vector2(13,18),Vector2(26,16)),Color("9cd1bd"))
		for x: float in [-8.0,0.0,8.0]: draw_rect(Rect2(g+Vector2(x,-18),Vector2(1,16)),Color("deedcc"))
		draw_rect(Rect2(g-Vector2(3,7),Vector2(6,7)),Color("735239"))
	# A boatyard sprite implies a solid structure. Only show it when Core
	# also supplies the matching building base and authoritative entrance.
	if _is_coastal_layout():
		var boatyard_base: Variant = _coastal_building_base_position("boatyard")
		if boatyard_base is Vector2:
			# The open shed's service-ground reference lies at 87/88 height.
			_add_object(_art.building("boatyard"), boatyard_base + Vector2(0,44.0 / 88.0), 72.0, 44.0, 0.5, true)
	for key: String in ["coop","barn"]:
		var building := _art.livestock_building(key)
		var texture := building.get("texture") as Texture2D
		if texture != null:
			_add_object(texture,_place(key,Vector2.ZERO),texture.get_width()*PIXEL,texture.get_height()*PIXEL,float(building.get("anchor",0.5)),true)
	_furniture(3,_place("shipping",Vector2(20,248)),18,15)
	_furniture(11,_place("board",Vector2(188,214)),19,17)
	if bool(_state.get("cart_today",false)):
		_add_object(_art.farm_prop(0,56),_place("cart",Vector2(300,204)),100,28,0.5,true)
	for plant: Dictionary in ([] if _is_coastal_layout() else _plants):
		_add_object(_art.plant(int(plant["id"])),plant["p"],100,32.0 if int(plant["id"])>=3 else (6.0 if int(plant["id"])==2 else 7.0),0.5,int(plant["id"])>=3)
	for i: int in range(0 if _is_coastal_layout() else 19):
		var point: Vector2 = Vector2(18+((i*83+31)%605),118+((i*29+13)%57))
		if point.y >= _waterline(point.x)+2:
			_add_object(_art.plant(1),point,100,8)
	if _is_coastal_layout():
		_draw_coastal_fruit_trees()
		_draw_coastal_plant_groups(mask)
	else:
		_draw_yards()
	if _is_coastal_layout(): _draw_coastal_farm_boundary()
	_draw_farm()
	_draw_machines()
	_draw_husbandry_contents()
	for rock: Dictionary in _state.get("rocks",[]):
		var p: Vector2 = _snap_point(rock.get("pos",Vector2.ZERO))
		if p.y < _waterline(p.x): continue
		var base: Color = Color("7f877a") if bool(rock.get("flipped",false)) else Color("9b9a83")
		draw_rect(Rect2(p-Vector2(3,1.5),Vector2(6,2)),Color("62705f"))
		draw_rect(Rect2(p-Vector2(2.5,2.5),Vector2(5,2.5)),base)
		draw_rect(Rect2(p-Vector2(1.5,3),Vector2(3,0.5)),Color("d1c9a1"))
	for bubble: Dictionary in _state.get("bubbles",[]):
		var p: Vector2 = _snap_point(bubble.get("pos",Vector2.ZERO))
		if bool(bubble.get("dug",false)) or p.y < _waterline(p.x): continue
		var phase: int = int(_time*2+float(int(p.x)%3))%2
		draw_rect(Rect2(p-Vector2(0.5,0.5),Vector2(1,1)),Color("946f3b"))
		draw_rect(Rect2(p+Vector2(1,-1-phase*0.5),Vector2(0.5,0.5)),Color("fff0bd"))
	for bit: Dictionary in _state.get("drift",[]):
		if bool(bit.get("taken",false)): continue
		var p: Vector2 = bit.get("pos",Vector2.ZERO)
		if p.y >= _waterline(p.x): _add_object(_art.item(int(bit.get("icon",6))),p,6,6)
	for plot: Dictionary in _state.get("plots",[]):
		var p: Vector2 = _snap_point(plot.get("pos",Vector2.ZERO))
		if p.y < _waterline(p.x): continue
		_pixel_shadow(p,6,1,Color(0.35,0.27,0.12,0.18))
		for offset: float in [-6.0,6.0]:
			draw_rect(Rect2(p+Vector2(offset,-3),Vector2(0.5,6)),Color("9d682f"))
		if bool(plot.get("occupied",false)): _add_object(_art.item(int(plot.get("icon",0))),p,5,5)

func _ensure_sea_cache() -> void:
	var levels: Array = _state.get("waterline_samples", [])
	var fallback: float = float(_state.get("waterline", 130.0))
	if not _sea_ys.is_empty():
		if levels.size() > 1 and is_same(levels, _sea_cache_levels_ref):
			return
		if levels.size() <= 1 and _sea_cache_levels_ref.is_empty() and fallback == _sea_cache_waterline:
			return
	_sea_cache_levels_ref = levels if levels.size() > 1 else []
	_sea_cache_waterline = fallback
	_sea_ys.resize(641)
	if levels.size() == 641:
		for x: int in range(641):
			_sea_ys[x] = _snap(float(levels[x]))
	elif levels.size() > 1:
		var spacing: float = 640.0 / float(levels.size() - 1)
		for x: int in range(641):
			var index: int = clampi(int(float(x) / spacing), 0, levels.size() - 2)
			_sea_ys[x] = _snap(lerpf(float(levels[index]), float(levels[index + 1]), clampf((float(x) - float(index) * spacing) / spacing, 0.0, 1.0)))
	else:
		var snapped_fb: float = _snap(fallback)
		for x: int in range(641):
			_sea_ys[x] = snapped_fb
	_sea_spans.clear()
	var span_start: int = 0
	var span_y: float = _sea_ys[0]
	for x: int in range(1, 640):
		var y: float = _sea_ys[x]
		if y != span_y:
			_sea_spans.append(float(span_start))
			_sea_spans.append(float(x - span_start))
			_sea_spans.append(span_y)
			span_start = x
			span_y = y
	_sea_spans.append(float(span_start))
	_sea_spans.append(float(640 - span_start))
	_sea_spans.append(span_y)

# Decorative tidal details must never imply a second geometry authority.
# A missing or malformed Core/Bridge exclusion projection means no details.
# Missing in_boat retains prior docked visibility until Bridge projects it.
func _draw_community_rewards() -> void:
	var rewards: Variant = _state.get("community_rewards")
	if not rewards is Dictionary: return
	var cart: Variant = _optional_place("minecart")
	if cart is Vector2 and rewards.get("minecart_unlocked") is bool:
		_art.draw_community_minecart(self,_snap_point(cart),rewards.minecart_unlocked)
	var quarry: Variant = _optional_place("quarry")
	if quarry is Vector2 and rewards.get("quarry_unlocked") is bool:
		_art.draw_community_quarry(self,_snap_point(quarry),rewards.quarry_unlocked)
	var pond: Variant = _optional_place("pond")
	if pond is Vector2 and rewards.get("pond_ready") is bool and rewards.get("pond_fish_id") is int and rewards.get("pond_upgraded") is bool:
		_art.draw_community_pond(self,_snap_point(pond),rewards.pond_fish_id,rewards.pond_ready,rewards.pond_upgraded)

func _greenhouse_entrance() -> Variant:
	if not bool(_state.get("has_greenhouse", false)): return null
	return _optional_place("greenhouse")

func _coastal_moored_boat_position() -> Variant:
	if bool(_state.get("in_boat", false)): return null
	var geometry: Variant = _state.get("layout_geometry")
	if not geometry is Dictionary: return null
	var dock: Variant = geometry.get("dock_water")
	if not dock is Vector2 or not is_finite(dock.x) or not is_finite(dock.y): return null
	return dock

func _coastal_building_base_position(key: String) -> Variant:
	var geometry: Variant = _state.get("layout_geometry")
	if not geometry is Dictionary: return null
	var bases: Variant = geometry.get("building_bases")
	if not bases is Array: return null
	for base: Variant in bases:
		if base is Dictionary and str(base.get("id", "")) == key and base.get("pos") is Vector2:
			var pos: Vector2 = base.pos
			if is_finite(pos.x) and is_finite(pos.y): return pos
	return null

func _coastal_decoration_exclusions() -> Dictionary:
	var geometry: Variant = _state.get("layout_geometry")
	if not geometry is Dictionary: return {"valid":false, "rects":[]}
	var static_areas: Variant = geometry.get("decor_exclusions")
	if not static_areas is Array: return {"valid":false, "rects":[]}
	var exclusions: Array = []
	var shore_targets: Array[Rect2] = []
	for area: Variant in static_areas:
		if not area is Rect2 or not area.has_area(): return {"valid":false, "rects":[]}
		if not is_finite(area.position.x) or not is_finite(area.position.y) or not is_finite(area.size.x) or not is_finite(area.size.y): return {"valid":false, "rects":[]}
		exclusions.append(area)
	# Bridge projects the actual paths and surfaces separately from base boxes.
	# Cover their full extents conservatively, not only their endpoints.
	for key: String in ["roads", "walk_surfaces", "water_bodies"]:
		var rows: Variant = geometry.get(key)
		if not rows is Array: return {"valid":false, "rects":[]}
		for row: Variant in rows:
			if not row is Dictionary: return {"valid":false, "rects":[]}
			var points: Variant = row.get("points" if key == "roads" else "polygon")
			if not points is Array or points.size() < (2 if key == "roads" else 3): return {"valid":false, "rects":[]}
			for point: Variant in points:
				if not point is Vector2 or not is_finite(point.x) or not is_finite(point.y): return {"valid":false, "rects":[]}
			if key == "roads":
				var width := float(row.get("width", 0.0))
				if not is_finite(width) or width <= 0: return {"valid":false, "rects":[]}
				for i: int in range(points.size() - 1):
					exclusions.append(Rect2(points[i], Vector2.ZERO).expand(points[i+1]).grow(width * 0.5 + 8.0))
			else:
				# Ocean polygon is a maximum tidal domain, not the current wet
				# area. The flats helper already clips to the live waterline.
				if key == "water_bodies" and int(row.get("kind", -1)) == 0: continue
				var rect := Rect2(points[0], Vector2.ZERO)
				for point: Vector2 in points: rect = rect.expand(point)
				exclusions.append(rect.grow(8.0))
	var sites: Variant = geometry.get("fish_sites")
	if not sites is Array: return {"valid":false, "rects":[]}
	for site: Variant in sites:
		if not site is Dictionary: return {"valid":false, "rects":[]}
		for field: String in ["standing", "cast"]:
			var point: Variant = site.get(field)
			if not point is Vector2 or not is_finite(point.x) or not is_finite(point.y): return {"valid":false, "rects":[]}
			var area := Rect2(point - Vector2(16,16), Vector2(32,32))
			exclusions.append(area)
			shore_targets.append(area)
	for key: String in ["rocks", "bubbles", "drift", "plots", "places", "farm", "npcs", "machines", "machine_sites"]:
		var entities: Variant = _state.get(key)
		if not entities is Array: return {"valid":false, "rects":[]}
		for row: Variant in entities:
			if not row is Dictionary or not row.get("pos") is Vector2: return {"valid":false, "rects":[]}
			var position: Vector2 = row.pos
			if not is_finite(position.x) or not is_finite(position.y): return {"valid":false, "rects":[]}
			# A conservative visual margin, not a collision or interaction radius.
			var area := Rect2(position - Vector2(16,16), Vector2(32,32))
			exclusions.append(area)
			if key in ["rocks","bubbles","drift","plots"]:
				shore_targets.append(area)
	# Runtime tree positions, not initial layout seeds, are authoritative
	# after growth, player placement, and legacy save migration.
	var trees: Variant = _state.get("fruit_trees", [])
	if not trees is Array: return {"valid":false, "rects":[]}
	for tree: Variant in trees:
		if not tree is Dictionary or not tree.get("pos") is Vector2: return {"valid":false, "rects":[]}
		var point: Vector2 = tree.pos
		if not is_finite(point.x) or not is_finite(point.y): return {"valid":false, "rects":[]}
		exclusions.append(Rect2(point - Vector2(12,22), Vector2(24,26)))
	var player: Variant = _state.get("player")
	if not player is Vector2 or not is_finite(player.x) or not is_finite(player.y): return {"valid":false, "rects":[]}
	exclusions.append(Rect2(player - Vector2(16,16), Vector2(32,32)))
	return {"valid":true, "rects":exclusions, "shore_targets":shore_targets}

func _draw_sea() -> void:
	# Solid palette bands and discrete reflected pixels; no smooth depth gradient.
	_ensure_sea_cache()
	var span_count: int = _sea_spans.size()
	for band: int in range(3):
		var color: Color = SEA_BAND_COLORS[band]
		for i: int in range(0, span_count, 3):
			var sx: float = _sea_spans[i]
			var sw: float = _sea_spans[i + 1]
			var water_y: float = _sea_spans[i + 2]
			var top: float = 0.0 if band == 0 else water_y - (12.0 if band == 1 else 4.0)
			var height: float = maxf(0.0, water_y - 12.0) if band == 0 else (8.0 if band == 1 else 4.0)
			if height > 0.0:
				draw_rect(Rect2(sx, top, sw, height), color)
	var foam_phase: int = int(_time * 2.0)
	for x: int in range(0, 640, 2):
		if (x / 2 + foam_phase) % 5 < 3:
			draw_rect(Rect2(x, _sea_ys[x] - 0.5, 1.5, 0.5), SEA_FOAM_COLOR)
	var sparkle_phase: int = int(_time * 1.5)
	for i: int in range(160):
		var xi: int = (i * 79 + 27) % 635
		var y: float = float((i * 23 + 17) % 175)
		if y >= _sea_ys[xi] - 6.0:
			continue
		var step: float = float((sparkle_phase + i) % 3) * PIXEL
		var sx: float = float(xi) + step
		draw_rect(Rect2(sx, y, 2.0, PIXEL), SEA_SPARKLE_COLOR)
		if i % 4 == 0:
			draw_rect(Rect2(sx + PIXEL, y - PIXEL, PIXEL, PIXEL), SEA_SPARKLE_TOP)

func _waterline(x: float) -> float:
	var levels: Array = _state.get("waterline_samples",[])
	if levels.size()>1:
		var spacing: float = 640.0/float(levels.size()-1)
		var index: int = clampi(int(x/spacing),0,levels.size()-2)
		return lerpf(float(levels[index]),float(levels[index+1]),clampf((x-float(index)*spacing)/spacing,0,1))
	return float(_state.get("waterline",130.0))

func _draw_dike() -> void:
	draw_rect(Rect2(0,184,640,9),DIKE_BASE)
	for row: int in range(2):
		var y: float = 184.5+float(row*4)
		for i: int in range(44):
			var x: float = float(i*15-row*7)
			if x>98 and x<128: continue
			draw_rect(Rect2(x,y,14.5,3.5),DIKE_STONE)
			draw_rect(Rect2(x,y,14.5,PIXEL),DIKE_HIGHLIGHT)
			draw_rect(Rect2(x+14,y+PIXEL,PIXEL,3),DIKE_SHADOW)
	# The visible stair opening is not a new collision rule.
	draw_rect(Rect2(104,184,24,9),DIKE_STAIR)
	for y: int in range(184,193,2): draw_rect(Rect2(104,y,24,PIXEL),DIKE_STAIR_LINE)

	if _season == 3:
		for span: Vector2 in [Vector2(0,104),Vector2(129,640)]:
			draw_rect(Rect2(span.x,184,span.y-span.x,1),DIKE_SNOW)

func _draw_yards() -> void:
	for i: int in range(10):
		var x: float = _snap(39.0+float(i)*4.5)
		if x>65 and x<78: continue
		var y: float = _snap(242.0+sin(float(i)*2.9)*0.5)
		draw_rect(Rect2(x,y,3.5,2.5),Color("8e9471"))
		draw_rect(Rect2(x,y,3.5,PIXEL),Color("c4c39a"))
	for p: Vector2 in [Vector2(143,234),Vector2(177,235),Vector2(212,232),Vector2(253,231)]:
		_add_object(_art.plant(2),p,100,6)

# Small, noninteractive planting derives from live landmark positions. A full
# sprite box must clear projected roads, surfaces, water, bases and entities.
func _coastal_yard_candidates(mask: Dictionary) -> Array:
	if not mask.get("valid", false): return []
	var result: Array = []
	for key: String in ["home", "shop", "saloon"]:
		var anchor: Variant = _optional_place(key)
		if not anchor is Vector2: continue
		for offset: Vector2 in [Vector2(-32, -4), Vector2(32, -4), Vector2(-30, 18), Vector2(30, 18)]:
			var point: Vector2 = anchor + offset
			var footprint := Rect2(point - Vector2(4, 7), Vector2(8, 8))
			if footprint.position.x < 0 or footprint.end.x > 640 or footprint.position.y < 0 or footprint.end.y > 360: continue
			var blocked := false
			for area: Rect2 in mask.rects:
				if area.intersects(footprint):
					blocked = true
					break
			if not blocked: result.append(point)
	return result

func _draw_coastal_fruit_trees() -> void:
	var trees: Variant = _state.get("fruit_trees", [])
	if not trees is Array: return
	for tree: Variant in trees:
		if not tree is Dictionary or not tree.get("pos") is Vector2: continue
		var point: Vector2 = tree.pos
		if not is_finite(point.x) or not is_finite(point.y): continue
		var stage := int(tree.get("stage", -1))
		if stage < 0 or stage > 3: continue
		var heights := [5.0, 8.0, 13.0, 20.0]
		var plant_id := 0 if stage < 2 else 4
		_add_object(_art.plant(plant_id), point, 18.0, heights[stage], 0.5, stage >= 2)

func _draw_coastal_plant_groups(mask: Dictionary) -> void:
	var occupied: Array[Rect2] = []
	for key: String in ["fruit_trees","machines","machine_sites"]:
		for row: Dictionary in _state.get(key,[]):
			if not row.get("pos") is Vector2: continue
			var point: Vector2 = row.pos
			occupied.append(Rect2(point-Vector2(8,13),Vector2(16,16)))
	for plant: Dictionary in _coastal_plant_groups:
		var blocked := false
		for area: Rect2 in occupied:
			if area.intersects(plant.footprint):
				blocked = true
				break
		if not blocked:
			_add_object(_art.plant(plant.id),plant.pos,12.0,plant.height,0.5,false,false,1.0,COASTAL_GROUNDCOVER_TINT)
	for point: Vector2 in _coastal_yard_candidates(mask):
		var near_group := false
		for plant: Dictionary in _coastal_plant_groups:
			if point.distance_squared_to(plant.pos) < 64.0:
				near_group = true
				break
		if not near_group:
			_add_object(_art.plant(1),point,9.0,4.0,0.5,false,false,1.0,COASTAL_GROUNDCOVER_TINT)

# Corner markers come from the centers of the actual farming cells.
func _coastal_farm_corners() -> Array[Vector2]:
	var tiles: Variant = _state.get("farm")
	var points: Array[Vector2] = []
	if not tiles is Array or tiles.size() < 2: return points
	var low := Vector2(INF,INF)
	var high := Vector2(-INF,-INF)
	for tile: Variant in tiles:
		if not tile is Dictionary or not tile.get("pos") is Vector2: return []
		var p: Vector2 = tile.pos
		if not is_finite(p.x) or not is_finite(p.y): return []
		low.x = minf(low.x,p.x); low.y = minf(low.y,p.y)
		high.x = maxf(high.x,p.x); high.y = maxf(high.y,p.y)
	if low.x >= high.x or low.y >= high.y: return []
	# Three units from each corner cell centre remains within the 8-unit cell.
	points.assign([low+Vector2(-3,-3),Vector2(high.x+3,low.y-3),Vector2(low.x-3,high.y+3),high+Vector2(3,3)])
	return points

func _coastal_farm_boundary() -> Array[PackedVector2Array]:
	var edges: Array[PackedVector2Array] = []
	var corners := _coastal_farm_corners()
	if corners.size() != 4: return edges
	var northwest := corners[0]
	var northeast := corners[1]
	var southwest := corners[2]
	var southeast := corners[3]
	var geometry: Dictionary = _state.get("layout_geometry",{})
	var gate: Variant
	var best := pow(float(geometry.get("cell_size",8.0))*0.75,2.0)
	for row: Dictionary in geometry.get("roads",[]):
		if row.get("id") != "farm_gate_link": continue
		var points := PackedVector2Array(row.get("points",[]))
		if points.size() < 2: break
		for at: Vector2 in [points[0],points[-1]]:
			var projection := Geometry2D.get_closest_point_to_segment(at,northwest,northeast)
			var distance := at.distance_squared_to(projection)
			if distance <= best and projection.x > northwest.x+5.0 and projection.x < northeast.x-5.0:
				best = distance
				gate = projection
		break
	# A grass verge marks the outer cells. The actual road endpoint leaves
	# a gap in the north edge. All marks stay below the existing cell art.
	if gate is Vector2:
		edges.append(PackedVector2Array([northwest,gate-Vector2(5,0)]))
		edges.append(PackedVector2Array([gate+Vector2(5,0),northeast]))
	edges.append(PackedVector2Array([northwest,southwest]))
	edges.append(PackedVector2Array([northeast,southeast]))
	edges.append(PackedVector2Array([southwest,southeast]))
	return edges

func _draw_coastal_farm_boundary() -> void:
	for edge: PackedVector2Array in _coastal_farm_boundary():
		var a := edge[0]
		var b := edge[1]
		draw_line(a,b,COASTAL_VERGE.darkened(0.07),1.5)
		var along := (b-a).normalized()
		var length := a.distance_to(b)
		for offset in range(1,floori(length),7):
			draw_line(a+along*offset,a+along*minf(float(offset)+2.0,length),COASTAL_VERGE.lightened(0.21),PIXEL)

func _farm_view_data() -> Dictionary:
	var focused: Dictionary = _state.get("farm_focus",{})
	var greenhouse := str(_state.get("scene_key", "")) == "greenhouse"
	var domain := str(focused.get("domain", ""))
	if (greenhouse and domain != "greenhouse") or (not greenhouse and domain not in ["", "outdoor"]): focused = {}
	var tiles: Array = _state.get("greenhouse_farm",[]) if greenhouse else _state.get("farm",[])
	return {"tiles":tiles, "focus":focused, "greenhouse":greenhouse}

func _draw_farm() -> void:
	var farm_view := _farm_view_data()
	var focused: Dictionary = farm_view.focus
	var greenhouse: bool = farm_view.greenhouse
	var tiles: Array = farm_view.tiles
	for tile: Dictionary in tiles:
		var p: Vector2 = _snap_point(tile.get("pos",Vector2.ZERO))
		if greenhouse:
			# Leave half a world unit on each side so the adjacent 8-unit
			# cells remain individually legible without inventing new geometry.
			draw_rect(Rect2(p-Vector2(3.5,3),Vector2(7,6)),Color("865d38"))
			draw_rect(Rect2(p-Vector2(3,2.5),Vector2(6,5)),Color("b48b59"))
		if bool(tile.get("tilled",false)) or int(tile.get("crop",0))>0:
			var wet := bool(tile.get("watered",false))
			var color := FARM_SOIL_WET if wet else FARM_SOIL_DRY
			var outer := Rect2(p-Vector2(3.5,3),Vector2(7,6)) if greenhouse else Rect2(p-Vector2(4,3.5),Vector2(8,7))
			var inner := Rect2(p-Vector2(3,2.5),Vector2(6,5)) if greenhouse else Rect2(p-Vector2(3.5,3),Vector2(7,6))
			draw_rect(outer,FARM_SOIL_BORDER)
			draw_rect(inner,color)
			for dy: float in [-2.0,0.0,2.0]:
				draw_rect(Rect2(p+Vector2(-3,dy),Vector2(6,PIXEL)),FARM_FURROW_WET if wet else FARM_FURROW_DRY)
			if wet:
				draw_rect(Rect2(p+Vector2(2,-2),Vector2(PIXEL,PIXEL)),FARM_WET_DROP)
			if bool(tile.get("fertilized",false)):
				for offset: Vector2 in [Vector2(-2.5,-1.5),Vector2(1.5,1.5)]:
					draw_rect(Rect2(p+offset,Vector2(PIXEL,PIXEL)),FARM_FERT_SPECK)
			var crop_id := int(tile.get("crop",0))
			if crop_id>0:
				var ratio := float(tile.get("stage",0))/maxf(1,float(tile.get("need",1)))
				if bool(tile.get("ready",false)):
					var native_height := 28 if bool(tile.get("giant",false)) else 14
					_add_object(_art.crop(crop_id,native_height),p+Vector2(0,1),100,float(native_height)*PIXEL)
				elif ratio>=0.65:
					_add_object(_art.crop(crop_id,10),p+Vector2(0,1),100,5)
				else:
					var height := 1.5+floorf(ratio*4)*PIXEL
					draw_rect(Rect2(p-Vector2(PIXEL,height),Vector2(PIXEL,height)),FARM_STEM)
					draw_rect(Rect2(p-Vector2(1.5,height),Vector2(1.5,PIXEL)),FARM_LEAF_A)
					draw_rect(Rect2(p+Vector2(0,-height-PIXEL),Vector2(1.5,PIXEL)),FARM_LEAF_B)
			var tier := int(tile.get("sprinkler_tier",0))
			if tier>0: _add_object(_art.farm_prop(2+tier,12),p,100,6)
		if not focused.is_empty() and int(focused.get("index",-1))==int(tile.get("index",-2)):
			# Only the current reachable cell is outlined; uncultivated land keeps
			# its natural ground rather than becoming a permanent checkerboard.
			for corner: Vector2 in [Vector2(-4,-4),Vector2(3,-4),Vector2(-4,3),Vector2(3,3)]:
				draw_rect(Rect2(p+corner,Vector2(1,1)),FOCUS_CORNER)
	if not greenhouse and bool(_state.get("scarecrow",false)):
		_add_object(_art.farm_prop(1,34),_place("scarecrow",Vector2(20,268)),100,17)

func _draw_machines() -> void:
	for site: Dictionary in _state.get("machine_sites",[]):
		if bool(site.get("occupied",false)): continue
		var position: Vector2 = _snap_point(site.get("pos",Vector2.ZERO))
		if bool(site.get("have_kit",false)):
			_add_object(_art.machine(int(site.get("kind",0)),28),position,100,14,0.5,false,false,0.45)
		else:
			# A small illustrated construction plaque is a real, readable plan
			# point. Empty plans never pretend a finished machine already exists.
			draw_rect(Rect2(position+Vector2(-0.5,-2),Vector2(1,2)),Color("81472c"))
			draw_rect(Rect2(position+Vector2(-2.5,-5),Vector2(5,3.5)),Color("b57842"))
			_add_object(_art.machine(int(site.get("kind",0)),6),position-Vector2(0,2),100,3)
	for machine: Dictionary in _state.get("machines",[]):
		var p: Vector2 = machine.get("pos",Vector2.ZERO)
		_add_object(_art.machine(int(machine.get("kind",0)),28),p,100,14,0.5,true)
		if bool(machine.get("ready",false)):
			var icon := _art._native(_art.item(int(machine.get("output_icon",-1))),10)
			_add_object(icon,p-Vector2(0,15),100,5)
		elif int(machine.get("output",0))>0:
			draw_rect(Rect2(_snap_point(p+Vector2(-2,1)),Vector2(4,PIXEL)),Color("e7a94f"))

func _draw_desert() -> void:
	draw_rect(Rect2(-40,-16,240,144),Color("b8986c"))
	draw_rect(Rect2(16,24,128,64),Color("ead1a0"))
	for i: int in range(90):
		var h := _hash(i, 67, 339)
		var point := Vector2(18 + (h % 246) * 0.5, 26 + (_hash(i, 19, 338) % 119) * 0.5)
		draw_rect(Rect2(point,Vector2(2,0.5)),Color("d6b987"))
	# The plaque tracks the projected interaction point; offset keeps it
	# visible beside the actor and creates no additional collision or target.
	var board: Variant = _optional_place("desert_qi_board")
	if board is Vector2:
		var sign: Vector2 = _snap_point(board + Vector2(7,-3))
		draw_rect(Rect2(sign + Vector2(-0.5,-5),Vector2(1,6)),Color("775139"))
		draw_rect(Rect2(sign + Vector2(-3,-9),Vector2(6,4)),Color("754d37"))
		draw_rect(Rect2(sign + Vector2(-2.5,-8.5),Vector2(5,3)),Color("d8b877"))
	# The arch and return marker correspond to the existing Core targets.
	_add_object(_art.deep_cave_entry(),Vector2(120,49),100,31,32.0/61.0,true)
	draw_rect(Rect2(72,86,16,3),Color("99774f"))
	if _font != null:
		draw_string(_font,Vector2(112,34),"深穴",HORIZONTAL_ALIGNMENT_LEFT,-1,5,Color("554532"))
		draw_string(_font,Vector2(72,84),"回村",HORIZONTAL_ALIGNMENT_LEFT,-1,5,Color("554532"))

func _draw_room(scene: String) -> void:
	draw_rect(Rect2(-160,-130,480,360),ROOM_BG)
	draw_rect(Rect2(3,4,155,95),ROOM_SHADOW)
	draw_rect(Rect2(4,3,152,94),TIMBER)
	draw_rect(Rect2(8,16,144,77),ROOM_WALL_FILL)
	for row: int in range(13):
		var y: float = 16.0+float(row*6)
		for col: int in range(8):
			var x: float = 8.0+float(col*22-(row%2)*11)
			var left: float = maxf(x,8)
			var right: float = minf(x+21.5,152)
			if right<=left: continue
			var color: Color = ROOM_BOARDS[(row*7+col*3)%ROOM_BOARDS.size()]
			draw_rect(Rect2(left,y,right-left,minf(5.5,93-y)),color)
			draw_rect(Rect2(left,y,right-left,PIXEL),ROOM_PLANK_HI)
			if right-left>7:
				draw_rect(Rect2(left+3,y+2.5,3.5,PIXEL),ROOM_NAIL)
				draw_rect(Rect2(left+7,y+3,1,PIXEL),ROOM_GRAIN)
	draw_rect(Rect2(4,2,152,15),ROOM_TRIM_FILL)
	draw_rect(Rect2(4,2,152,1.5),ROOM_TRIM_TOP)
	draw_rect(Rect2(4,14,152,3),ROOM_TRIM_BOT)
	draw_rect(Rect2(5,14,150,PIXEL),ROOM_TRIM_HI)
	for x: float in [5.0,77.0,153.0]:
		draw_rect(Rect2(x,2,2,15),ROOM_PILLAR)
		draw_rect(Rect2(x,2,PIXEL,15),ROOM_PILLAR_HI)
	for x: float in [25.0,113.0]:
		draw_rect(Rect2(x-1,5,21,10),TIMBER)
		draw_rect(Rect2(x+1,6,17,7),ROOM_WIN_GLASS)
		draw_rect(Rect2(x+1,6,17,PIXEL),ROOM_WIN_HI)
		draw_rect(Rect2(x+8.5,6,PIXEL,7),ROOM_WIN_FRAME)
		draw_rect(Rect2(x+1,9.5,17,PIXEL),ROOM_WIN_FRAME)
	if scene not in ["coop","barn","greenhouse"]:
		_rug(Rect2(61,70,38,13))
	if scene in ["coop","barn"]:
		_draw_husbandry_contents()
	elif scene=="home":
		_rug(Rect2(23,29,27,20))
		_furniture(0,Vector2(36,40),18,24)
		_furniture(1,Vector2(112,40),17,20)
		_furniture(2,Vector2(72,52),21,15)
		_furniture(3,Vector2(128,64),16,13)
		_furniture(4,Vector2(59,28),18,22)
		_furniture(6,Vector2(72,65),9,12)
		_furniture(7,Vector2(25,67),8,10)
		_furniture(10,Vector2(141,28),9,12)
		_add_object(_art.workbench(),Vector2(128,40),100,15,0.5,true)
		_add_object(_art.pet(),Vector2(48,68),100,11)
	elif scene=="saloon":
		_furniture(5,Vector2(80,48),36,23)
		_furniture(4,Vector2(59,28),18,22)
		for x: float in [35.0,121.0]:
			_rug(Rect2(x-13,52,26,25))
			_furniture(2,Vector2(x,60),20,14)
			_furniture(6,Vector2(x,76),10,12)
	elif scene=="hall":
		var board: Variant = _optional_place("hall_board")
		if board is Vector2: _furniture(11, board, 19, 17)
	elif scene=="greenhouse":
		_draw_farm()
	elif scene=="joja":
		_furniture(5,Vector2(80,48),36,23)
		if _font != null: draw_string(_font,Vector2(70,34),"潮贸柜台",HORIZONTAL_ALIGNMENT_LEFT,-1,5,Color("61422e"))
	elif scene=="museum":
		for entry: Array in [["museum_artifact", 0], ["museum_mineral", 1]]:
			var feet: Variant = _optional_place(entry[0])
			if feet is Vector2:
				_add_object(_art.call("museum_case", entry[1]), feet, 32.0, 23.0, 0.5, true)
	elif scene=="smith":
		var feet: Variant = _optional_place("anvil")
		if feet is Vector2:
			_add_object(_art.call("anvil"), feet, 32.0, 23.0, 0.5, true)
	else:
		_furniture(5,Vector2(80,48),36,23)
		_furniture(4,Vector2(31,42),19,24)
		_furniture(4,Vector2(127,38),19,23)
		_furniture(3,Vector2(130,62),16,13)
		_furniture(7,Vector2(28,68),9,11)
		_furniture(10,Vector2(43,67),9,12)
	var door: Variant = _optional_place("interior_door") if scene in ["hall", "greenhouse"] else Vector2(80,94)
	if door is Vector2:
		var door_top: Vector2 = _snap_point(door)-Vector2(11,7)
		draw_rect(Rect2(door_top,Vector2(22,7)),ROOM_DOOR_OUTER)
		draw_rect(Rect2(door_top+Vector2(2,0),Vector2(18,3.5)),ROOM_DOOR_FILL)
		draw_rect(Rect2(door_top+Vector2(2,3.5),Vector2(18,PIXEL)),ROOM_DOOR_HI)

func _draw_husbandry_contents() -> void:
	var data: Dictionary = _state.get("husbandry",{})
	for facility: Dictionary in data.get("facilities",[]):
		var p: Vector2 = facility.get("pos",Vector2.ZERO)
		if str(facility.get("key","")) == "incubator":
			_add_object(_art.machine(6,24),p,12,12,0.5,true)
		elif str(facility.get("key","")) == "auto_feeder":
			var q := _snap_point(p)
			draw_rect(Rect2(q+Vector2(-5,-4),Vector2(10,4)),Color("81472c"))
			draw_rect(Rect2(q+Vector2(-4.5,-3.5),Vector2(9,2)),Color("d6a464"))
			draw_rect(Rect2(q+Vector2(-4,-3),Vector2(8,1)),Color("f4c66a") if bool(data.get("auto_feed",false)) else Color("a97845"))
	for animal: Dictionary in data.get("animals",[]):
		var p: Vector2 = animal.get("pos",Vector2.ZERO)
		if bool(animal.get("incubating",false)):
			var egg := _art.livestock_product(int(animal.get("incubation_icon",71)))
			_add_object(egg,p,8,8)
			continue
		var sprite := _art.livestock_animal(int(animal.get("kind",-1)))
		var texture := sprite.get("texture") as Texture2D
		if int(animal.get("kind",-1)) == 0 and _art.has_method("chicken_motion_frame"):
			var moving := _animal_moving.has(_animal_key(_state,animal))
			var motion := "walk" if moving else "idle"
			var frame := int(_time * (8.0 if moving else 2.0)) % (4 if moving else 2)
			var animated := _art.call("chicken_motion_frame",motion,frame) as Texture2D
			if animated != null: texture = animated
		if texture == null: continue
		var feet: Vector2 = sprite.get("feet",Vector2(texture.get_width()*0.5,texture.get_height()))
		_add_object(texture,p,texture.get_width()*PIXEL,texture.get_height()*PIXEL,feet.x/float(texture.get_width()),true)

func _draw_husbandry_badges() -> void:
	var data: Dictionary = _state.get("husbandry",{})
	for animal: Dictionary in data.get("animals",[]):
		var p: Vector2 = animal.get("pos",Vector2.ZERO)
		var sprite := _art.livestock_animal(int(animal.get("kind",-1)))
		var canvas: Vector2i = sprite.get("canvas",Vector2i(24,20))
		var top := _snap_point(p-Vector2(0,canvas.y*PIXEL+2))
		var group_count := int(animal.get("group_count",1))
		if group_count > 1 and _font != null:
			var count_text := str(group_count)
			var count_rect := _animal_label_rect(count_text,top.x+10,top.y)
			_draw_animal_label(count_text,count_rect)
		if bool(animal.get("can_collect",false)):
			var icon := _art.livestock_product(int(animal.get("product_icon",-1)))
			if icon != null:
				draw_rect(Rect2(top-Vector2(3.5,7),Vector2(7,7)),Color("fff0bb"))
				var scale := minf(6.0/icon.get_width(),6.0/icon.get_height())
				var size := Vector2(maxf(PIXEL,_snap(icon.get_width()*scale)),maxf(PIXEL,_snap(icon.get_height()*scale)))
				draw_texture_rect(icon,Rect2(_snap_point(top-Vector2(size.x*0.5,3.5+size.y*0.5)),size),false)
		if int(animal.get("index",-1)) != int(data.get("focused_index",-1)) or int(animal.get("area_id",-1)) != int(data.get("focused_area",-1)) or _font == null: continue
		var text := "孵化中" if bool(animal.get("incubating",false)) else ("已喂" if bool(animal.get("fed",false)) else "待喂") + " " + ("已摸" if bool(animal.get("petted",false)) else "待摸")
		_draw_animal_label(text,_animal_status_label_rect(text,top,animal,data))

func _animal_label_rect(text: String, center_x: float, bottom: float) -> Rect2:
	# Rasterize the pixel font at its native 12px; shrinking the font request to
	# 5px loses Chinese strokes before the world camera ever scales the label.
	var width := ceilf((_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x*PIXEL+2)/PIXEL)*PIXEL
	var height := ceilf((_font.get_height(12)*PIXEL+1)/PIXEL)*PIXEL
	return Rect2(_snap_point(Vector2(center_x-width*0.5,bottom-height)),Vector2(width,height))

func _animal_status_label_rect(text: String, top: Vector2, selected: Dictionary, data: Dictionary) -> Rect2:
	var rect := _animal_label_rect(text,top.x,top.y-8)
	# Lift the selected label into free space without moving any animal body.
	for attempt in range(128):
		var blocked := false
		for other: Dictionary in data.get("animals",[]):
			if int(other.get("area_id",-1)) == int(selected.get("area_id",-1)) and int(other.get("index",-1)) == int(selected.get("index",-1)): continue
			var canvas: Vector2i = _art.livestock_animal(int(other.get("kind",-1))).get("canvas",Vector2i(24,20))
			var p: Vector2 = other.get("pos",Vector2.ZERO)
			var body := Rect2(p-Vector2(canvas.x*PIXEL*0.5,canvas.y*PIXEL),Vector2(canvas)*PIXEL)
			if rect.intersects(body):
				blocked = true
				break
		if not blocked: break
		rect.position.y -= PIXEL
	return rect

func _draw_animal_label(text: String, rect: Rect2) -> void:
	draw_rect(rect,Color("29323b"))
	draw_set_transform(rect.position+Vector2(1,PIXEL),0,Vector2(PIXEL,PIXEL))
	draw_string(_font,Vector2(0,_font.get_ascent(12)),text,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("fff0bb"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _rug(rect: Rect2) -> void:
	draw_rect(rect,RUG_OUTER)
	draw_rect(rect.grow(-PIXEL),RUG_TRIM)
	draw_rect(rect.grow(-1.5),RUG_INNER)
	draw_rect(rect.grow(-2.5),RUG_LINE,false,PIXEL)
	for x: int in range(int(rect.position.x)+1,int(rect.end.x)-1,2):
		draw_rect(Rect2(x,rect.end.y,PIXEL,1),RUG_FRINGE)

func _furniture(id: int, feet: Vector2, _width: float, _height: float) -> void:
	var texture: Texture2D = _art.furniture(id)
	if texture != null:
		_add_object(texture,feet,float(texture.get_width())*PIXEL,float(texture.get_height())*PIXEL,0.5,true)

func _draw_people(scene: String) -> void:
	for npc_data: Dictionary in _state.get("npcs",[]):
		var feet: Vector2 = npc_data.get("pos",Vector2(-999,-999))
		if scene=="overworld":
			if feet.x<0 or feet.x>640 or feet.y<24 or feet.y>360: continue
		elif feet.x<8 or feet.x>152 or feet.y<18 or feet.y>92:
			continue
		var id: int = int(npc_data.get("id",0))
		_add_object(_art.npc(id),feet,24,11.0 if id==21 else 14.0)
	var player_pos: Vector2 = _snap_point(_state.get("player",Vector2(160,236)))
	var frame: int = int(_time*8.0)%8 if bool(_state.get("moving",false)) else 0
	var sprite: Dictionary = _art.player(float(_state.get("facing",PI*0.5)),frame)
	var texture: Texture2D = sprite.get("texture") as Texture2D
	if texture!=null:
		_add_object(texture,player_pos,24,14.0,0.5,false,bool(sprite.get("mirror",false)))
		_objects.back()["hurt"] = _hurt_age<0.25

func _add_object(texture: Texture2D, feet: Vector2, max_width: float, max_height: float, anchor: float = 0.5, occludes: bool = false, mirror: bool = false, opacity: float = 1.0, tint: Color = Color.WHITE) -> void:
	if texture==null or texture.get_height()==0: return
	var ratio: float = minf(max_width/float(texture.get_width()),max_height/float(texture.get_height()))
	var size: Vector2 = Vector2(_snap(float(texture.get_width())*ratio),_snap(float(texture.get_height())*ratio))
	var position: Vector2 = _snap_point(feet)
	_objects.append({"texture":texture,"feet":position,"size":size,"anchor":anchor,"occludes":occludes,"mirror":mirror,"opacity":opacity,"tint":tint})
	_pixel_shadow(position,minf(size.x*0.40,25),minf(2,size.y*0.06),Color(SHADOW.r,SHADOW.g,SHADOW.b,SHADOW.a*opacity))

func _pixel_shadow(feet: Vector2, half_width: float, height: float, color: Color) -> void:
	var width: float = maxf(1,_snap(half_width*2))
	var p: Vector2 = _snap_point(feet-Vector2(width*0.5,0))
	var h: float = maxf(PIXEL,_snap(height))
	draw_rect(Rect2(p+Vector2(PIXEL,0),Vector2(width-1,h)),color)
	draw_rect(Rect2(p+Vector2(0,PIXEL),Vector2(width,h)),color)

func _object_rect(object: Dictionary) -> Rect2:
	var feet: Vector2 = object["feet"]
	var size: Vector2 = object["size"]
	return Rect2(_snap_point(feet-Vector2(size.x*float(object["anchor"]),size.y)),size)

func _paint_object(object: Dictionary) -> void:
	var texture: Texture2D = object["texture"] as Texture2D
	var feet: Vector2 = object["feet"]
	var rect := _object_rect(object)
	var tint: Color = object.get("tint",Color.WHITE)
	if bool(object.get("hurt",false)): tint = HURT_TINT
	tint.a = float(object.get("opacity",1.0))
	var player_pos: Vector2 = _state.get("player",Vector2.ZERO)
	if bool(object["occludes"]) and player_pos.y<feet.y and rect.has_point(player_pos-Vector2(0,6)): tint.a=0.52
	if bool(object["mirror"]):
		rect.position.x+=rect.size.x
		rect.size.x=-rect.size.x
	draw_texture_rect(texture,rect,false,tint)

func _place(key: String, fallback: Vector2) -> Vector2:
	_sync_places(_state)
	var found: Variant = _places_map.get(key, null)
	return found if found is Vector2 else fallback

func _optional_place(key: String) -> Variant:
	_sync_places(_state)
	var found: Variant = _places_map.get(key, null)
	if found is Vector2:
		return found
	if _is_coastal_layout():
		var geometry: Dictionary = _state.get("layout_geometry", {})
		for landmark: Variant in geometry.get("landmarks", []):
			if landmark is Dictionary and str(landmark.get("id", "")) == key and landmark.get("pos") is Vector2:
				return landmark.pos
	return null

func _draw_evening(scene: String) -> void:
	var minute: float = float(_state.get("minute",720.0))
	var night: float = maxf(smoothstep(1030,1260,minute),1.0-smoothstep(300,390,minute))
	if scene=="overworld" and night>0.01:
		draw_rect(Rect2(0,0,640,360),Color(0.08,0.14,0.27,night*0.43))
		var lamps: Array = [Vector2(72,232),Vector2(147,226),Vector2(232,221)]
		if _is_coastal_layout():
			lamps.clear()
			for key: String in ["home", "shop", "saloon"]:
				var anchor: Variant = _optional_place(key)
				if anchor is Vector2: lamps.append(anchor + Vector2(0,-8))
		for point: Vector2 in lamps:
			var p: Vector2 = _snap_point(point)
			draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),Color(1.0,0.69,0.23,0.10))
			draw_rect(Rect2(p-Vector2(1,1),Vector2(2,2)),Color("ffd975"))
	var weather: String = str(_state.get("weather","晴"))
	if scene=="overworld" and (weather.contains("雨") or weather.contains("风")):
		draw_rect(Rect2(0,0,640,360),Color(0.16,0.25,0.36,0.10))
		for i: int in range(100):
			var p: Vector2 = _snap_point(Vector2(fmod(float(i*83)+_time*7,640),fmod(float(i*29)+_time*65,360)))
			draw_rect(Rect2(p,Vector2(PIXEL,1.5)),Color(0.73,0.88,0.96,0.45))
			draw_rect(Rect2(p+Vector2(-PIXEL,1.5),Vector2(PIXEL,1)),Color(0.73,0.88,0.96,0.30))

func play_mine_effect(kind: String, at: Vector2) -> void:
	_mine_effect = kind
	_mine_effect_at = at
	_mine_effect_age = 0.0

# Core distinguishes the actor's standing point and the cast point. This
# lookup is presentation only, and never derives a water collision polygon.
func _coastal_fish_cast(key: String) -> Variant:
	var geometry: Variant = _state.get("layout_geometry")
	if not geometry is Dictionary: return null
	var sites: Variant = geometry.get("fish_sites")
	if not sites is Array: return null
	for site: Variant in sites:
		if site is Dictionary and str(site.get("id", "")) == key and site.get("cast") is Vector2:
			var pos: Vector2 = site.cast
			if is_finite(pos.x) and is_finite(pos.y): return pos
	return null

func _draw_mine() -> void:
	var mine: Dictionary = _state.get("mine",{})
	var floor_number := int(mine.get("floor",1))
	var depth := 0 if floor_number <= 40 else 1 if floor_number <= 80 else 2
	var soil: Color = MINE_EARTH[depth]
	var wall_col: Color = MINE_WALL[depth]
	draw_rect(Rect2(-40,-16,240,144),wall_col.darkened(0.28))
	draw_rect(Rect2(16,24,128,64),soil)
	# Random seams and clustered chips avoid a checkerboard floor. The continuous
	# walk rectangle is the Core's exact room boundary, with crags outside it.
	for i: int in range(125):
		var h := _hash(i,floor_number,938)
		var p := Vector2(18+(h%247)*0.5,26+(_hash(i,42,floor_number)%119)*0.5)
		var size := Vector2(1+(h%5)*0.5,0.5)
		draw_rect(Rect2(p,size),soil.lightened(0.07) if i%3 else soil.darkened(0.12))
		if i%9==0: draw_rect(Rect2(p+Vector2(1,0.5),Vector2(2,0.5)),soil.darkened(0.09))
	# The floor shimmer marks the true cast point; it does not imply a
	# nonwalkable pool, alter the target, or render in the Skull scene.
	if str(_state.get("scene_key", "")) == "mine":
		var cast: Variant = _coastal_fish_cast("fish_mine")
		if cast is Vector2:
			var p: Vector2 = _snap_point(cast)
			draw_rect(Rect2(p + Vector2(-9,-4),Vector2(18,8)),Color("548889"))
			draw_rect(Rect2(p + Vector2(-7,-3),Vector2(14,6)),Color("78aaa5"))
			draw_rect(Rect2(p + Vector2(-6,-2),Vector2(6,0.5)),Color("b6d5c3"))
			draw_rect(Rect2(p + Vector2(2,1),Vector2(5,0.5)),Color("b6d5c3"))
	for i: int in range(21):
		var x := 12.0+i*6.5
		var h := 5.0+float(_hash(i,7,floor_number)%6)
		draw_rect(Rect2(x,24-h,7,h),wall_col)
		draw_rect(Rect2(x,24-h,6,1),wall_col.lightened(0.26))
		draw_rect(Rect2(x+1,24-h+2,4,0.5),wall_col.lightened(0.1))
	for side: float in [12.0,144.0]:
		for i: int in range(11):
			var h := 4.0+float(_hash(i,int(side),floor_number)%5)
			draw_rect(Rect2(side,24+i*6,4,h),wall_col)
			draw_rect(Rect2(side,24+i*6,0.5,h),wall_col.lightened(0.28))
	# Overlapping boulders sit outside the walkable floor. Their uneven crowns
	# soften the room boundary without hiding legal paths behind solid scenery.
	for i: int in range(10):
		var p := Vector2(19.0+i*13.0,23.0-float(_hash(i,31,floor_number)%3)*0.5)
		_add_object(_art.mine_prop(3,32),p,100,12.0+float(i%3),0.5,false,i%2==0)
	for side: float in [6.0,154.0]:
		for i: int in range(6):
			var p := Vector2(side,30.0+i*10+float(_hash(i,int(side),floor_number)%4))
			_add_object(_art.mine_prop(3,32),p,16,12.0+float(i%3),0.5,false,i%2==0)
	draw_rect(Rect2(16,88,128,5),wall_col)
	draw_rect(Rect2(70,86,20,5),Color("543d31"))
	for p: Vector2 in [Vector2(24,24),Vector2(137,24)]:
		_add_object(_art.mine_prop(10,24),p,100,12)
	_add_object(_art.mine_prop(2,28),mine.get("ladder",Vector2(120,36)),100,14)
	if str(_state.get("scene_key", "")) == "skull":
		pass
	elif int(mine.get("elevator",0)) >= 5:
		_add_object(_art.mine_prop(1,42),mine.get("lift",Vector2(80,56)),100,21,0.5,true)
	else:
		draw_rect(Rect2(74,52,12,4),soil.darkened(0.12))
		if _font != null: draw_string(_font,Vector2(74,53),"5",HORIZONTAL_ALIGNMENT_LEFT,-1,5,soil.lightened(0.3))
	for rock: Dictionary in mine.get("rocks",[]):
		var p: Vector2 = rock.get("pos",Vector2.ZERO)
		if bool(rock.get("broken",false)):
			draw_rect(Rect2(_snap_point(p-Vector2(2,1)),Vector2(2,0.5)),soil.darkened(0.22))
			draw_rect(Rect2(_snap_point(p+Vector2(1,-0.5)),Vector2(1.5,1)),soil.lightened(0.22))
		else:
			_add_object(_art.mine_prop(int(rock.get("sprite",3)),20),p,100,10)
	for mob: Dictionary in mine.get("mobs",[]):
		if bool(mob.get("dead",false)) or bool(mob.get("fled",false)): continue
		var p: Vector2 = mob.get("pos",Vector2.ZERO)
		var kind := int(mob.get("kind",0))
		var phase := float(mob.get("phase",0.0))
		var lift := 0.5 if kind>=5 and int(phase*5)%2 else 0.0
		_add_object(_art.mine_creature(kind,24),p-Vector2(0,lift),100,12,0.5,true,p.x>float((_state.get("player",Vector2.ZERO) as Vector2).x))
		if float(mob.get("windup",0))>0:
			var aim: Vector2 = _snap_point(mob.get("attack_target",p))
			draw_rect(Rect2(aim-Vector2(6,3),Vector2(12,6)),Color(0.92,0.49,0.22,0.24))
			draw_rect(Rect2(aim-Vector2(6,3),Vector2(12,6)),Color("ffd481"),false,0.5)
			draw_rect(Rect2(_snap_point(p-Vector2(0.5,17)),Vector2(1,3)),Color("ffdb83"))
		if bool(mob.get("fleeing",false)) and _font != null:
			draw_string(_font,_snap_point(p+Vector2(-3,-15)),"逃",HORIZONTAL_ALIGNMENT_LEFT,-1,5,Color("ffdd91"))
		if float(mob.get("hp",1)) < float(mob.get("max_hp",1)):
			var amount := clampf(float(mob.get("hp",0))/maxf(1,float(mob.get("max_hp",1))),0,1)
			draw_rect(Rect2(_snap_point(p+Vector2(-5,2)),Vector2(10,1)),Color("443039"))
			draw_rect(Rect2(_snap_point(p+Vector2(-5,2)),Vector2(_snap(10*amount),1)),Color("c4e35b"))

func _draw_mine_light() -> void:
	var player: Vector2 = _state.get("player", Vector2.ZERO)
	var radius := float((_state.get("mine", {}) as Dictionary).get("light_radius", 18))
	var r2 := radius * radius
	var inv_2r := 1.0 / (radius * 2.0)
	for y: int in range(24, 88, 4):
		var dy: float = float(y + 2) - player.y
		var dy2: float = dy * dy
		var run_x: int = -1
		var run_w: int = 0
		for x: int in range(16, 144, 4):
			var dx: float = float(x + 2) - player.x
			var d2: float = dx * dx + dy2
			if d2 <= r2:
				if run_w > 0:
					draw_rect(Rect2(run_x, y, run_w, 4), Color(0.1, 0.12, 0.2, 0.35))
					run_w = 0
				continue
			var opacity := minf((sqrt(d2) - radius) * inv_2r, 1.0) * 0.35
			if opacity >= 0.35:
				if run_w == 0:
					run_x = x
				run_w += 4
			else:
				if run_w > 0:
					draw_rect(Rect2(run_x, y, run_w, 4), Color(0.1, 0.12, 0.2, 0.35))
					run_w = 0
				draw_rect(Rect2(x, y, 4, 4), Color(0.1, 0.12, 0.2, opacity))
		if run_w > 0:
			draw_rect(Rect2(run_x, y, run_w, 4), Color(0.1, 0.12, 0.2, 0.35))

func _draw_mine_effect() -> void:
	if _mine_effect_age>0.22 or _mine_effect not in ["attack","pick"]: return
	var p := _snap_point(_mine_effect_at)
	var step := int(_mine_effect_age*30)
	var ink := Color("fff0bb") if _mine_effect=="attack" else Color("f4c66a")
	for i: int in range(4):
		var at := p+Vector2(-5+i*3,-12+abs(2-i)*2+step)
		draw_rect(Rect2(at,Vector2(3,1)),ink)
	var icon: Texture2D = _art.item(int((_state.get("mine",{}) as Dictionary).get("weapon_icon",6011)))
	if _mine_effect=="attack" and icon!=null:
		draw_texture_rect(icon,Rect2(p+Vector2(3,-11),Vector2(icon.get_width()*0.3,7)),false)
