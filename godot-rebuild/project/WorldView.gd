extends Node2D
class_name SampleWorldView
## The Core remains authoritative. All presentation pixels use half-world-unit
## steps, so the normal 4x camera displays a stable two-screen-pixel art grid.
const Grotto := preload("res://CavernPaint.gd")
const WaterwayPaint := preload("res://WaterwayPaint.gd")
const Rooms := preload("res://RoomPaint.gd")
var _works:=preload("res://WorksBoard.gd").new()
var _room := Rooms.new()
var _cinema := preload("res://CinemaRoom.gd").new()
var _pet_at := -100.0
var _staff := preload("res://CounterStaff.gd").new()
var _workshop := preload("res://CoastWorkshop.gd").new()
var _touch := preload("res://VillageTouch.gd").new()
var _invitations := preload("res://TalkMarks.gd").new()
var _seat := preload("res://DikeSeat.gd").new()
var _parcel := preload("res://NightParcel.gd").new()
var _festival := preload("res://FestivalPier.gd").new()
const SeaLight = preload("res://SeaLight.gd")
var _light: SeaLight
var _framing := false
var _through_lens := false
var _print_shadows := preload("res://PrintShadows.gd").new()
const CoastWater = preload("res://CoastWater.gd")
var _shelf: CoastWater
const VillageMotion := preload("res://VillageMotion.gd")
const StreetPainter := preload("res://VillageStreets.gd")
var _harbor := preload("res://HarborPaint.gd").new()
const CoastPaint = preload("res://CoastPaint.gd")
var _coast := CoastPaint.new()
var _orchard := preload("res://OrchardInk.gd").new()
var _yard_art := preload("res://VillageYards.gd").new()
var _courtyards := preload("res://CourtyardHouses.gd").new()
const ArtSource = preload("res://Art.gd")
const TideNotes = preload("res://TideNotes.gd")
const PIXEL: float = 0.5
const WORLD_FONT_NATIVE_PX: int = 12
const POPUP_OUTLINE_OFFSETS: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(0.0, 1.0)]
const EXCL_SEMI_KEYS: Array[String] = ["rocks", "bubbles", "drift", "plots", "places", "farm", "machines", "machine_sites"]
const CART_BUNTING_COLORS: Array[Color] = [Color("d94f3d"), Color("f5c756"), Color("489ca8")]
const FRUIT_TREE_STAGE_HEIGHTS: Array[float] = [5.0, 8.0, 13.0, 20.0]
const DESERT_OASIS_COLORS: Array[Color] = [Color("8d663f"), Color("c49b66"), Color("2f7e8e"), Color("54b5be")]
const DESERT_PAVER_POINTS: Array[Vector2] = [
	Vector2(82.0, 81.5), Vector2(88.5, 78.5), Vector2(95.0, 75.5),
	Vector2(101.5, 72.5), Vector2(108.0, 69.5), Vector2(114.5, 67.0), Vector2(119.0, 64.5)
]
const DESERT_PALM_SPOTS: Array[Vector2] = [Vector2(7.0, 36.0), Vector2(152.0, 42.0), Vector2(7.0, 74.0), Vector2(152.0, 78.0)]
const AUTUMN_LEAF_COLORS: Array[Color] = [Color("d96b38"), Color("e5a342"), Color("c44a35")]
const ROOM_NIGHT_STAR_OFFSETS: Array[Vector2] = [Vector2(4.0, 7.5), Vector2(11.5, 7.0), Vector2(14.5, 8.5)]

class _SeaBackdropCanvas extends Node2D:
	var owner_view: Node2D = null

	func _draw() -> void:
		if is_instance_valid(owner_view):
			owner_view.call("_draw_outdoors_backdrop", self)

class _PopupOverlayCanvas extends Node2D:
	var owner_view: Node2D = null

	func _draw() -> void:
		if is_instance_valid(owner_view):
			owner_view.call("_draw_symbols", self)
			owner_view.call("_draw_popups_on", self)
const TIMBER: Color = Color("81472c")
const SHADOW: Color = Color(0.14, 0.22, 0.10, 0.20)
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
var _terrain_cache_order: Array[String] = []
var _terrain_seed: int = -1
var _season: int = -1
var _terrain_geometry: Variant
var _terrain_has_greenhouse := false
var _coastal_plant_groups: Array[Dictionary] = []
var _coastal_trees: Array[Dictionary] = []
var _coastal_lamps: Array[Vector2] = []
var _coastal_road_props: Array[Dictionary] = []
var _coastal_flowerbeds: Array[Dictionary] = []
var _coastal_meadow_clusters: Array[Dictionary] = []
var _village_harbor_sites: Array[Dictionary] = []
var _village_harbor_selected_anchor: Variant
var _coastal_access_rows: Array[PackedVector2Array] = []
var _paved_pixels := PackedByteArray()
var _streets := StreetPainter.new()
var _cached_walk_surfaces_geom: Variant = null
var _cached_walk_surfaces: Array[Dictionary] = []
var _cached_farm_tiles_ref: Variant = null
var _cached_farm_corners: Array[Vector2] = []
var _cached_farm_geom_ref: Variant = null
var _cached_farm_edges: Array[PackedVector2Array] = []
var _has_scene_location: bool = false
var _last_scene_key: String = ""
var _last_mine_floor: int = 0
var _frame_vis_rect_tight: Rect2 = Rect2(-200.0, -100.0, 1040.0, 560.0)
var _frame_vis_rect: Rect2 = Rect2(-200.0, -100.0, 1040.0, 560.0)
var _inland_water_cache: Dictionary = {}
var _inland_water_cache_geom: Variant
var _inland_water_cache_levels_ref: Array = []
var _inland_water_cache_wl: float = NAN
var _cached_static_excl_geom: Variant
var _cached_static_excl_valid: bool = false
var _cached_static_excl_rects: Array = []
var _cached_static_excl_shore: Array[Rect2] = []
var _cached_semi_refs: Array = []
var _cached_semi_valid: bool = false
var _cached_semi_rects: Array = []
var _cached_semi_shore: Array[Rect2] = []
var _cached_semi_flats_rects: Array = []
var _cached_semi_version: int = 0
var _cached_full_excl_semi_ver: int = -1
var _cached_full_excl_result: Dictionary = {"valid": false, "rects": []}
var _drawn_people: Array[Dictionary] = []
var _harbor_occupied_scratch: Array[Rect2] = []
var _harbor_excl_scratch: Array = []
var _cached_decor_semi_ver: int = -1
var _cached_decor_seed: int = -1
var _cached_decor_season: int = -1
var _cached_decor_trees_ref: Variant = null
var _cached_decor_machines_ref: Variant = null
var _cached_decor_sites_ref: Variant = null
var _cached_visible_flowerbeds: Array[Dictionary] = []
var _cached_visible_meadow: Array[Dictionary] = []
var _cached_visible_trees: Array[Dictionary] = []
var _cached_visible_lamps: Array[Vector2] = []
var _cached_visible_road_props: Array[Dictionary] = []
var _cached_visible_plants: Array[Dictionary] = []
var _cached_visible_yards: Array[Vector2] = []
var _mine_light_cache: Dictionary = {}
var _mine_shell_cache: Dictionary = {}
var _mine_shell_order: Array[String] = []
var _room_shell_cache: Dictionary = {}
var _farm_soil_tex_cache: Dictionary = {}
var _desert_oasis_polys: Array[PackedVector2Array] = []
var _desert_dune_polys: Array[PackedVector2Array] = []
var _mine_pool_cache_cast: Vector2 = Vector2(NAN, NAN)
var _mine_pool_polys: Array[PackedVector2Array] = []
var _scratch_poly4: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _scratch_poly5: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _water_profile_xs: PackedFloat32Array = PackedFloat32Array()
var _water_profile_ys: PackedFloat32Array = PackedFloat32Array()
var _glow_tex: Texture2D
const WALK_SURFACE_OFFSETS: Array[Vector2] = [Vector2(-3.0, 0.0), Vector2(3.0, 0.0), Vector2(0.0, -2.5), Vector2(0.0, 2.5)]
const RAIN_PUDDLES: Array[Vector3] = [
	Vector3(64, 249, 4.5), Vector3(114, 224, 5.5), Vector3(136, 240, 5.0),
	Vector3(172, 249, 5.0), Vector3(212, 250, 4.5), Vector3(246, 304, 5.5),
	Vector3(282, 282, 5.0), Vector3(316, 236, 4.5), Vector3(368, 249, 5.0),
	Vector3(414, 244, 4.5), Vector3(458, 294, 5.5), Vector3(506, 292, 4.5),
	Vector3(266, 204, 4.0), Vector3(94, 278, 4.5),
]
const FOUNDATION_SPECS: Array = [
	["home", 44.0], ["shop", 48.0], ["saloon", 56.0], ["museum", 50.0],
	["smith", 54.0], ["hall", 50.0], ["movie", 48.0], ["joja", 46.0],
	["coop", 32.0], ["barn", 38.0], ["greenhouse", 40.0], ["carpenter", 35.0],
]
const FLOWERBED_BLOOMS: Array = [
	[Color("8ab4f8"), Color("f5a9bc"), Color("ffe074"), Color("fff7dc")],
	[Color("5e9cf2"), Color("f07464"), Color("ffca4b"), Color("c59df0")],
	[Color("eb9338"), Color("c94d42"), Color("f0c451"), Color("9d5b7a")],
	[Color("e8f3f8"), Color("d44848"), Color("7aa08e"), Color("bcd3e3")],
]
const BUILDING_WINDOWS: Dictionary = {
	"home": [Vector2(-13, -10), Vector2(13, -10)],
	"shop": [Vector2(-30, -13), Vector2(-18, -13)],
	"saloon": [Vector2(-13, -10), Vector2(13, -10), Vector2(-13, -28), Vector2(13, -28)],
	"hall": [Vector2(-15, -10), Vector2(15, -10)],
	"museum": [Vector2(-16, -11), Vector2(16, -11)],
	"smith": [Vector2(-17, -9), Vector2(16, -10)],
	"greenhouse": [Vector2(-9, -12), Vector2(9, -12)],
	"carpenter": [Vector2(-11.5, -11), Vector2(11, -11)],
	"movie": [Vector2(-13.5, -11), Vector2(13.5, -11), Vector2(0, -21)],
	"joja": [Vector2(-15, -13), Vector2(15, -13)],
}
const PIER_LAMP_POSITIONS: Array[Vector2] = [Vector2(98.5, 86.0), Vector2(109.5, 86.0), Vector2(98.5, 138.0), Vector2(109.5, 138.0)]
const CHIMNEY_SPECS: Array = [["home", Vector2(14, -35), false], ["saloon", Vector2(16, -42), false], ["smith", Vector2(-10, -36), true]]
const OUTDOOR_MAIN_BUILDINGS: Array = [
	["home", Vector2(72, 240), 50.0, 44.0, 0.5],
	["shop", Vector2(160, 232), 54.0, 44.0, 0.80],
	["saloon", Vector2(232, 228), 64.0, 55.0, 0.5],
]
const OUTDOOR_OPT_BUILDINGS: Array = [
	["museum", 0.5, 58.0, 44.0],
	["smith", 0.5, 62.0, 44.0],
	["hall", 0.5, 58.0, 42.0],
	["movie", 0.5, 54.0, 41.0],
]
const COMPACT_RETICLE_KINDS: Dictionary = {
	2: true, 3: true, 4: true, 5: true, 10: true, 11: true, 14: true, 16: true,
	32: true, 34: true, 41: true, 54: true, 55: true, 56: true, 57: true,
	58: true, 59: true, 71: true, 73: true, 75: true,
}
const ROOM_PALETTES: Dictionary = {
	"saloon": {
		"bg": Color("1f161a"), "wall": Color("c78852"), "wall_bot": Color("7d4728"),
		"boards": [Color("8e5735"), Color("965d39"), Color("824f2f"), Color("885231")],
		"hi": Color("ad6e42"), "nail": Color("5f361e"), "tile": false,
	},
	"museum": {
		"bg": Color("1f2936"), "wall": Color("ede2c4"), "wall_bot": Color("6c7c8d"),
		"boards": [Color("dfd6bd"), Color("5a7387")],
		"hi": Color("f3ecd7"), "nail": Color("7891a5"), "tile": true,
	},
	"smith": {
		"bg": Color("1c1e24"), "wall": Color("7f726a"), "wall_bot": Color("4b4544"),
		"boards": [Color("646c76"), Color("575f69"), Color("6c747e"), Color("5c646e")],
		"hi": Color("7e8690"), "nail": Color("444b53"), "tile": true,
	},
	"joja": {
		"bg": Color("1b2a38"), "wall": Color("dce8ef"), "wall_bot": Color("4c7291"),
		"boards": [Color("d0dfe8"), Color("bdd0dc")],
		"hi": Color("e9f3f8"), "nail": Color("92adc0"), "tile": true,
	},
	"coop": {
		"bg": Color("241e17"), "wall": Color("b97e46"), "wall_bot": Color("734725"),
		"boards": [Color("aa7442"), Color("a06c3c"), Color("b27b47"), Color("986537")],
		"hi": Color("c68e56"), "nail": Color("6b4222"), "tile": false,
	},
	"barn": {
		"bg": Color("241e17"), "wall": Color("b97e46"), "wall_bot": Color("734725"),
		"boards": [Color("aa7442"), Color("a06c3c"), Color("b27b47"), Color("986537")],
		"hi": Color("c68e56"), "nail": Color("6b4222"), "tile": false,
	},
	"greenhouse": {
		"bg": Color("1a302b"), "wall": Color("92ced1"), "wall_bot": Color("4c7a6c"),
		"boards": [Color("8fa190"), Color("819383"), Color("96a897"), Color("869887")],
		"hi": Color("b4c4b2"), "nail": Color("627364"), "tile": true,
	},
	"shop": {
		"bg": Color("1e2c3a"), "wall": Color("f3e5c3"), "wall_bot": Color("3b5d82"),
		"boards": [Color("e2c186"), Color("d9b679"), Color("e6c78d"), Color("d3af72")],
		"hi": Color("f4d89e"), "nail": Color("a88149"), "tile": false,
	},
	"hall": {
		"bg": Color("212b32"), "wall": Color("f6e3b5"), "wall_bot": Color("6f5335"),
		"boards": [Color("dca85e"), Color("d39e54"), Color("e1af65"), Color("ce974d")],
		"hi": Color("f1c27a"), "nail": Color("9c6a32"), "tile": false,
	},
	"_default": {
		"bg": ROOM_BG, "wall": ROOM_TRIM_FILL, "wall_bot": ROOM_TRIM_BOT,
		"boards": ROOM_BOARDS, "hi": ROOM_PLANK_HI, "nail": ROOM_NAIL, "tile": false,
	},
}
const MINE_TORCH_PALETTES: Array = [
	{"outer": Color("ff8c2e"), "core": Color("ffe985"), "ember": Color("ffb85c")},
	{"outer": Color("5ec8f2"), "core": Color("e8fbff"), "ember": Color("9ee6ff")},
	{"outer": Color("ff5c24"), "core": Color("fff08a"), "ember": Color("ff9e42")},
	{"outer": Color("c97aff"), "core": Color("fff2c4"), "ember": Color("e3b8ff")},
]
const HARBOR_OCC_KEYS: Array[String] = ["machines", "machine_sites", "fruit_trees", "plots"]
const HARBOR_PEBBLES: Array[Vector2] = [Vector2(2.5, 9.5), Vector2(14.5, 2.5), Vector2(12.5, 10.0), Vector2(3.0, 2.0)]
const SHELTER_KEYS: Array[String] = ["coop", "barn"]
const QUARRY_SPARK_OFFSETS: Array[Vector2] = [Vector2(-5.0, -3.5), Vector2(4.5, -2.0)]
const FARM_FERT_OFFSETS: Array[Vector2] = [Vector2(-2.5, -1.5), Vector2(1.5, 1.5)]
const FARM_FOCUS_CORNERS: Array[Vector2] = [Vector2(-4.0, -4.0), Vector2(3.0, -4.0), Vector2(-4.0, 3.0), Vector2(3.0, 3.0)]
const DESERT_CACTUS_POSITIONS: Array[Vector2] = [Vector2(1.5, 43.0), Vector2(152.0, 56.0), Vector2(34.0, 19.5), Vector2(142.0, 92.5)]
const HALL_FERN_POSITIONS: Array[Vector2] = [Vector2(139.,80.)]
const GREENHOUSE_FERN_POSITIONS: Array[Vector2] = [Vector2(11.5, 22.5), Vector2(148.5, 22.5), Vector2(11.5, 87.5), Vector2(148.5, 87.5)]
const GREENHOUSE_MULLION_XS: Array[float] = [24.0, 52.0, 80.0, 108.0, 136.0]
const BUOY_XS: Array[float] = [76.0, 248.0]
const DESERT_LAMP_XS: Array[float] = [69.5, 90.5]
const LEGACY_LAMP_POSITIONS: Array[Vector2] = [Vector2(72.0, 232.0), Vector2(147.0, 226.0), Vector2(232.0, 221.0)]
const DAWN_RAY_XS: Array[float] = [420.0, 485.0, 545.0]
const SEAWALL_EXT_SEGS: Array = [[-180.0, 180.0], [640.0, 180.0]]
const MINE_ELEVATOR_PLATE_STROKES: Array[Rect2] = [
	Rect2(78.0, 52.0, 1.5, 0.5), Rect2(78.0, 52.5, 0.5, 1.0), Rect2(78.0, 53.5, 1.5, 0.5),
	Rect2(79.0, 54.0, 0.5, 0.5), Rect2(78.0, 54.5, 1.5, 0.5), Rect2(80.5, 52.0, 0.5, 3.0),
	Rect2(81.0, 52.0, 1.0, 0.5), Rect2(81.0, 53.5, 1.0, 0.5),
]

static func _packed_vec2(value: Variant) -> PackedVector2Array:
	if value is PackedVector2Array:
		return value as PackedVector2Array
	if value is Array:
		return PackedVector2Array(value as Array)
	return PackedVector2Array()

static func _as_bool(value: Variant) -> bool:
	return value is bool and value == true

static func _safe_float(value: Variant, fallback: float) -> float:
	if value is float or value is int:
		var f: float = float(value)
		if is_finite(f):
			return f
	return fallback

static func _finite_vec2(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if value is Vector2:
		var v: Vector2 = value
		if v.is_finite():
			return v
	return fallback

static func _is_finite_vec2(value: Variant) -> bool:
	return value is Vector2 and (value as Vector2).is_finite()

func _visible_world_rect(pad: float = 48.0) -> Rect2:
	var vp := get_viewport()
	if vp == null or vp.get_camera_2d() == null:
		return Rect2(-200.0, -100.0, 1040.0, 560.0)
	var vis := vp.get_visible_rect()
	if not vis.has_area():
		return Rect2(-200.0, -100.0, 1040.0, 560.0)
	var inv := get_global_transform_with_canvas().affine_inverse()
	var tl := inv * vis.position
	var br := inv * vis.end
	var min_p := Vector2(minf(tl.x, br.x), minf(tl.y, br.y))
	var max_p := Vector2(maxf(tl.x, br.x), maxf(tl.y, br.y))
	return Rect2(min_p, max_p - min_p).grow(pad)

func _ensure_glow_tex() -> Texture2D:
	if _glow_tex != null: return _glow_tex
	var size := 64
	var data := PackedByteArray()
	data.resize(size * size * 4)
	var half := float(size) * 0.5
	for y: int in range(size):
		for x: int in range(size):
			var d := Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length() / (half - 0.5)
			var fall := clampf(1.0 - d, 0.0, 1.0)
			var a := fall * fall * (0.35 + 0.65 * fall)
			var idx := (y * size + x) * 4
			data[idx] = 255
			data[idx + 1] = 255
			data[idx + 2] = 255
			data[idx + 3] = int(roundf(a * 255.0))
	var img := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data)
	_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex
const ROAD_DETAIL_COLORS := {
	"village": [Color("9b8760"), Color("c2ab7f")],
	"farm": [Color("a58c5f"), Color("c9b180")],
	"mine": [Color("88806d"), Color("b2a68d")]
}
const COASTAL_STONE := Color("a79e86")
const COASTAL_SUNLIT_STONE := Color("c7bc9e")
const COASTAL_VERGE := Color("698751")
const COASTAL_GROUNDCOVER_TINT := Color("eef4e4")
# 14-color coastal ground palettes for C++ rasterizer:
# 0:grass_mid, 1:grass_light, 2:grass_dark, 3:grass_deep, 4:tuft_hi,
# 5:shore_lip, 6:sand_dry, 7:sand_mid, 8:sand_damp, 9:sand_hi, 10:sand_speck,
# 11:flower_a, 12:flower_b, 13:flower_c
const COASTAL_GROUND_PALETTE: Array = [
	["89b75a","9fc45e","78aa57","4c8755","c6d661","538d5d","f0d292","e6bd82","d5a676","fff0bd","b48062","fff6d3","ffd967","ffbb8f"],
	["6ca957","83b658","569d5b","367957","a3cd56","43855d","f3d693","eac184","d6a573","fff0be","b48062","fae094","ffbb8f","fff6da"],
	["be984b","c8a355","b08b42","967336","e0be6e","917038","d8be8e","c7ad7e","b49b6f","e8d4a7","917b56","d47c3e","e8ac50","ab5434"],
	["dce7ef","e7f0f6","cedde7","afc5d6","f7fbfc","9db6c8","d2cab7","c3baa6","b0a794","e6e1d3","8e8779","f8fbfc","bcd3e3","d0e2ee"]
]
var _grass: Array[Color] = []
var _dirt: Array[Color] = []
var _sea_ys: PackedFloat32Array = PackedFloat32Array()
var _sea_ys_raw: PackedFloat32Array = PackedFloat32Array()
var _sea_raw_count: int = 0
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
var _world_overlays: Array[Dictionary] = []
var _plants: Array[Dictionary] = []
var _mine_effect := ""
var _mine_effect_at := Vector2.ZERO
var _mine_effect_age := 1.0
var _last_hp := 100.0
var _hurt_age := 1.0
const NestShelf = preload("res://NestShelf.gd")
var _nursery := NestShelf.new()
var _hay := preload("res://HayBeds.gd").new()
var _produce_tag := preload("res://ProduceTag.gd").new()
var _herd_stage := preload("res://HerdStage.gd").new()
var _animal_positions: Dictionary = {}
var _animal_moving: Dictionary = {}
var _npc_motion: Dictionary = {}
var _keeper_last := Vector2.INF
var _keeper_stride := 0.
var _keeper_at := -1.
var _route_points: Array[Vector2] = []
var _footsteps: Array[Dictionary] = []
var _step_emit_accum: float = 0.0
var _popups: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _shake_time: float = 0.0
var _shake_duration: float = 0.0
var _shake_strength: float = 0.0
var _fx_seq: int = 0
var _world_hints: Dictionary = {}
var _mob_flash: Dictionary = {}
var _action_pose_age: float = 1.0
var _action_pose_dir: Vector2 = Vector2.DOWN
var _pickups:=preload("res://GatherRibbon.gd").new()
var _hold_item_icon: int = -1
var _hold_item_age: float = 1.0
var _dash_ratio := 1.0
var _dash_ready_flash := 0.0
var _dash_ghosts: Array[Dictionary] = []
var _crabs: Array[Dictionary] = []
var _butterflies: Array[Dictionary] = []
var _wildlife_seed := -1
var _atmo_layer: Node2D = null
var _atmo_checked: bool = false
var _atmo_has_stream_glow: bool = false
var _atmo_has_water_light: bool = false
var _atmo_has_water_profile: bool = false
var _atmo_has_sun_bloom: bool = false
var _sea_bg_node: _SeaBackdropCanvas = null
var _popup_node: _PopupOverlayCanvas = null
var _frame_emissives: Array = []

func _ready() -> void:
	_ensure_sea_backdrop()
	_ensure_popup_layer()
	_ensure_atmo_layer()

func _exit_tree() -> void:
	_clear_atmo_effects()
	if is_instance_valid(_sea_bg_node):
		_sea_bg_node.owner_view = null
	if is_instance_valid(_popup_node):
		_popup_node.owner_view = null
	_frame_emissives.clear()
	_objects.clear()
	_world_overlays.clear()
	_mine_light_cache.clear()
	_mine_shell_cache.clear()
	_mine_shell_order.clear()
	_room_shell_cache.clear()
	_farm_soil_tex_cache.clear()
	_terrain_cache.clear()
	_terrain_cache_order.clear()
	_desert_oasis_polys.clear()
	_desert_dune_polys.clear()
	_mine_pool_polys.clear()
	_mine_pool_cache_cast = Vector2(NAN, NAN)
	_water_profile_xs.clear()
	_water_profile_ys.clear()
	_harbor_occupied_scratch.clear()
	_harbor_excl_scratch.clear()
	if _art != null:
		_art.clear_polish_cache()
	_glow_tex = null
	_terrain = null
	_atmo_has_stream_glow = false
	_atmo_has_water_light = false
	_atmo_has_water_profile = false
	_atmo_has_sun_bloom = false

func _ensure_sea_backdrop() -> _SeaBackdropCanvas:
	if is_instance_valid(_sea_bg_node):
		return _sea_bg_node
	if not is_inside_tree():
		return null
	_sea_bg_node = _SeaBackdropCanvas.new()
	_sea_bg_node.name = "SeaBackdropCanvas"
	_sea_bg_node.owner_view = self
	_sea_bg_node.z_as_relative = false
	_sea_bg_node.z_index = -3
	_sea_bg_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sea_bg_node.visible = false
	add_child(_sea_bg_node)
	if DisplayServer.get_name() != "headless":
		_shelf = CoastWater.new()
		_sea_bg_node.add_child(_shelf)
		_light = SeaLight.new()
		add_child(_light)
	return _sea_bg_node

func _ensure_popup_layer() -> _PopupOverlayCanvas:
	if is_instance_valid(_popup_node):
		return _popup_node
	if not is_inside_tree():
		return null
	_popup_node = _PopupOverlayCanvas.new()
	_popup_node.name = "PopupOverlayCanvas"
	_popup_node.owner_view = self
	_popup_node.z_as_relative = false
	_popup_node.z_index = 25
	_popup_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_popup_node.visible = false
	add_child(_popup_node)
	return _popup_node

func portrait_mode(active: bool) -> void:
	_through_lens=active
	_herd_stage.set_portrait(active)
	if not active: _print_shadows.reset()
	_request_redraw()

func set_viewfinder(opened: bool) -> void:
	_framing = opened
	_request_redraw()

func _request_redraw() -> void:
	queue_redraw()
	if is_instance_valid(_sea_bg_node):
		var is_ow: bool = not _state.is_empty() and str(_state.get("scene_key", "overworld")) == "overworld"
		_sea_bg_node.visible = is_ow
		if is_ow:
			_sea_bg_node.queue_redraw()
	if is_instance_valid(_popup_node):
		var has_pops: bool = not _framing and not _state.is_empty()
		if has_pops or _popup_node.visible:
			_popup_node.visible = has_pops
			_popup_node.queue_redraw()

func _clear_atmo_effects() -> void:
	if is_instance_valid(_atmo_layer) and _atmo_layer.has_method("clear_effects"):
		_atmo_layer.call("clear_effects")

func _ensure_atmo_layer() -> Node2D:
	if is_instance_valid(_atmo_layer):
		return _atmo_layer
	if _atmo_checked or not is_inside_tree():
		return null
	_atmo_checked = true
	if ResourceLoader.exists("res://AtmosphereLayer.gd"):
		var res: Variant = load("res://AtmosphereLayer.gd")
		if res is GDScript:
			var inst: Variant = (res as GDScript).new()
			if inst is Node2D:
				_atmo_layer = inst as Node2D
				_atmo_has_stream_glow = _atmo_layer.has_method("begin_world_glows") and _atmo_layer.has_method("push_world_glow") and _atmo_layer.has_method("commit_world_glows")
				_atmo_has_water_light = _atmo_layer.has_method("configure_water_lighting")
				_atmo_has_water_profile = _atmo_layer.has_method("configure_water_profile")
				_atmo_has_sun_bloom = _atmo_layer.has_method("configure_sun_bloom")
				add_child(_atmo_layer)
	return _atmo_layer

func _has_add_glow() -> bool:
	return is_instance_valid(_atmo_layer) and (_atmo_has_stream_glow or _atmo_layer.has_method("configure_world_glows"))

func _push_emissive(pos: Vector2, radius: float, color: Color, alpha: float) -> void:
	if not pos.is_finite() or not is_finite(radius) or radius <= 0.0 or not is_finite(alpha) or alpha <= 0.005:
		return
	if not _frame_vis_rect.grow(radius).has_point(pos):
		return
	var clamped_a: float = clampf(alpha, 0.0, 1.0)
	if _atmo_has_stream_glow and is_instance_valid(_atmo_layer):
		_atmo_layer.call("push_world_glow", pos, radius, color, clamped_a)
		return
	_frame_emissives.append({
		"pos": pos,
		"radius": radius,
		"color": color,
		"alpha": clamped_a,
	})

func _polish_tex(key: String, target_h: int = 0) -> Texture2D:
	return _art.polish_tex(key, target_h)

static func _weather_code(weather: String) -> int:
	# Matches AtmosphereLayer & water_shimmer.gdshader: 0=Clear, 1=Cloudy, 2=Rain, 3=Storm, 4=Typhoon
	if weather.contains("台风"):
		return 4
	if weather.contains("雷") or weather.contains("风"):
		return 3
	if weather.contains("雨"):
		return 2
	if weather.contains("阴") or weather.contains("云"):
		return 1
	return 0

func _petal_light(position: Vector2, color: Color) -> Color:
	# Dappled light passes over fixed blooms. A thresholded half-unit
	# translation would move a tiny flower two screen pixels at once.
	var wave := .5+.5*sin(_time*1.38+position.x*.13+position.y*.06)
	return color.lerp(Color("fff1ce"),.079*wave*wave)

func set_atmosphere_mood(_tint: Color, _vignette: float, _warmth: float, _time_sec: float) -> void:
	# WorldView is the authoritative per-scene/per-weather AtmosphereLayer driver;
	# absorbing Main's 0.25s fallback hook prevents alpha=1.0 (0.42) fog flashes during hitstop/idle.
	if _state.is_empty():
		return
	_ensure_atmo_layer()
	_sync_atmosphere_grade(str(_state.get("scene_key", "overworld")))

func _sync_atmosphere_grade(scene: String) -> void:
	if not is_instance_valid(_atmo_layer) or not _atmo_layer.has_method("configure_atmosphere"):
		return
	var minute: float = _safe_float(_state.get("minute"), 720.0)
	var weather: String = str(_state.get("weather", "晴"))
	var wcode: int = _weather_code(weather)
	var cloudy: bool = wcode == 1
	var rainy: bool = wcode >= 2
	var season_idx: int = clampi(_season, 0, 3)
	var dawn: float = smoothstep(300.0, 380.0, minute) * (1.0 - smoothstep(400.0, 480.0, minute))
	var sunset: float = smoothstep(950.0, 1055.0, minute) * (1.0 - smoothstep(1090.0, 1185.0, minute))
	var night: float = maxf(smoothstep(1035.0, 1245.0, minute), 1.0 - smoothstep(295.0, 395.0, minute))
	var sun_x_norm: float = clampf((310.0 + sin(minute * 0.004) * 38.0) / 640.0, 0.14, 0.86)
	var tint: Color = Color(0.0, 0.0, 0.0, 0.0)
	var vig: float = 0.05
	var warmth: float = 0.0
	var sun_glow: float = 0.0
	var sun_uv := Vector2(sun_x_norm, 0.08)
	if scene == "overworld" or scene == "desert":
		var is_desert: bool = scene == "desert"
		if is_desert:
			tint = Color(1.0, 0.86, 0.56, 0.04)
			vig = 0.08
			warmth = 0.14
			sun_glow = 0.22
		elif season_idx == 2:
			tint = Color(1.0, 0.82, 0.50, 0.03)
			warmth = 0.08
		elif season_idx == 3:
			tint = Color(0.78, 0.90, 1.0, 0.03)
			warmth = -0.06
		var sky_scale: float = 0.0 if rainy else (0.55 if cloudy else 1.0)
		if sky_scale > 0.0:
			if dawn > 0.01:
				tint = _blend_over(tint, Color(1.0, 0.78, 0.56, dawn * 0.09 * sky_scale))
				vig = maxf(vig, 0.07 + dawn * 0.08)
				warmth += dawn * 0.24 * sky_scale
				sun_glow = maxf(sun_glow, dawn * 0.62 * sky_scale)
			if sunset > 0.01:
				tint = _blend_over(tint, Color(1.0, 0.62, 0.34, sunset * 0.11 * sky_scale))
				vig = maxf(vig, 0.08 + sunset * 0.10)
				warmth += sunset * (0.34 if is_desert else 0.28) * sky_scale
				sun_glow = maxf(sun_glow, sunset * 0.78 * sky_scale)
		if night > 0.01:
			tint = _blend_over(tint, Color(0.06, 0.12, 0.26, night * (0.14 if is_desert else 0.12)))
			vig = maxf(vig, 0.11 + night * 0.15)
			warmth = lerpf(warmth, -0.22, night)
			if not rainy:
				sun_glow = maxf(sun_glow * (1.0 - night * 0.5), night * 0.34)
		if rainy:
			var storm_add: float = 0.08 if wcode >= 4 else 0.05 if wcode >= 3 else 0.0
			tint = _blend_over(tint, Color(0.16, 0.25, 0.36, 0.09 + storm_add * 0.5))
			vig = clampf(maxf(vig, 0.15) + storm_add + night * 0.06, 0.0, 0.42)
			warmth = clampf(warmth - (0.16 + storm_add), -0.60, 0.60)
			sun_glow = 0.0
		elif cloudy and night < 0.35:
			tint = _blend_over(tint, Color(0.24, 0.32, 0.40, 0.04 * (1.0 - night)))
			vig = maxf(vig, 0.09)
			warmth -= 0.06 * (1.0 - night)
	elif scene in ["mine", "skull"]:
		var is_skull: bool = scene == "skull"
		var mine_v: Variant = _state.get("mine")
		var fl: int = int((mine_v as Dictionary).get("floor", 1)) if mine_v is Dictionary else 1
		if is_skull:
			tint = Color(0.18, 0.09, 0.26, 0.13)
			vig = 0.24
			warmth = -0.14
		elif fl > 80:
			tint = Color(0.26, 0.08, 0.06, 0.12)
			vig = 0.24
			warmth = 0.22
		elif fl > 40:
			tint = Color(0.06, 0.16, 0.26, 0.12)
			vig = 0.22
			warmth = -0.18
		else:
			tint = Color(0.06, 0.08, 0.13, 0.11)
			vig = 0.21
			warmth = 0.02
	elif scene == "saloon":
		tint = Color(1.0, 0.72, 0.38, 0.07)
		vig = 0.14
		warmth = 0.22
	elif scene == "smith":
		tint = Color(1.0, 0.56, 0.26, 0.07)
		vig = 0.15
		warmth = 0.24
	elif scene == "greenhouse":
		tint = Color(0.76, 0.96, 0.84, 0.04)
		vig = 0.08
		warmth = 0.08
		sun_glow = 0.24 if not rainy and night < 0.25 else 0.0
	elif scene in ["museum", "joja"]:
		tint = Color(0.84, 0.92, 1.0, 0.03)
		vig = 0.09
		warmth = -0.04
	else:
		tint = Color(1.0, 0.84, 0.58, 0.05)
		vig = 0.11
		warmth = 0.14
	if is_instance_valid(_light) and _light.visible:
		# The scene-aware pass replaces the flat full-screen wash.
		tint.a = 0.
		vig = 0.
		warmth = 0.
		sun_glow = 0.
	if _atmo_has_sun_bloom:
		_atmo_layer.call("configure_sun_bloom", sun_glow, sun_uv)
	_atmo_layer.call("configure_atmosphere", tint, vig, clampf(warmth, -1.0, 1.0), _time)

func _sync_atmosphere_layer(scene: String) -> void:
	if not is_instance_valid(_atmo_layer):
		return
	if _atmo_has_stream_glow:
		_atmo_layer.call("commit_world_glows")
	elif _atmo_layer.has_method("configure_world_glows"):
		_atmo_layer.call("configure_world_glows", _frame_emissives)
	var minute: float = _safe_float(_state.get("minute"), 720.0)
	var weather: String = str(_state.get("weather", "晴"))
	var wcode: int = _weather_code(weather)
	var cloudy: bool = wcode == 1
	var rainy: bool = wcode >= 2
	var season_idx: int = clampi(_season, 0, 3)
	var dawn: float = smoothstep(300.0, 380.0, minute) * (1.0 - smoothstep(400.0, 480.0, minute))
	var sunset: float = smoothstep(950.0, 1055.0, minute) * (1.0 - smoothstep(1090.0, 1185.0, minute))
	var night: float = maxf(smoothstep(1035.0, 1245.0, minute), 1.0 - smoothstep(295.0, 395.0, minute))
	var sun_x_norm: float = clampf((310.0 + sin(minute * 0.004) * 38.0) / 640.0, 0.14, 0.86)
	if _atmo_layer.has_method("configure_water_shimmer"):
		if scene == "overworld":
			_ensure_sea_cache()
			var max_wl: float = 0.0
			var prof_count: int = 0
			if _sea_ys.size() == 641:
				var need_left: bool = _frame_vis_rect.position.x < 0.0
				var need_right: bool = _frame_vis_rect.end.x > 640.0
				prof_count = 41 + (1 if need_left else 0) + (1 if need_right else 0)
				if _water_profile_xs.size() != prof_count:
					_water_profile_xs.resize(prof_count)
					_water_profile_ys.resize(prof_count)
				var pi: int = 0
				if need_left:
					_water_profile_xs[pi] = -180.0
					_water_profile_ys[pi] = _sea_ys[0]
					max_wl = maxf(max_wl, _sea_ys[0])
					pi += 1
				for xi: int in range(0, 641, 16):
					var wy: float = _sea_ys[xi]
					_water_profile_xs[pi] = float(xi)
					_water_profile_ys[pi] = wy
					max_wl = maxf(max_wl, wy)
					pi += 1
				if need_right:
					_water_profile_xs[pi] = 820.0
					_water_profile_ys[pi] = _sea_ys[640]
					max_wl = maxf(max_wl, _sea_ys[640])
			else:
				max_wl = maxf(0.0, _safe_float(_state.get("waterline"), 130.0))
				_water_profile_xs.clear()
				_water_profile_ys.clear()
			var tide_h: float = _safe_float(_state.get("tide_height"), 0.5)
			var w_left: float = _water_profile_xs[0] if prof_count >= 2 else 0.0
			var w_right: float = _water_profile_xs[prof_count - 1] if prof_count >= 2 else 640.0
			var water_rect := Rect2(w_left, 0.0, maxf(1.0, w_right - w_left), maxf(1.0, max_wl))
			var shimmer_on: bool = max_wl > 6.0 and _frame_vis_rect_tight.position.y < max_wl + 12.0
			if _atmo_has_water_light:
				var glint_tint := Color.WHITE
				var light_lvl: float = 1.0
				var shimmer_str: float = 1.0
				if not rainy:
					if dawn > 0.01:
						glint_tint = glint_tint.lerp(Color(1.0, 0.84, 0.64), dawn * (0.50 if cloudy else 0.82))
						light_lvl = minf(light_lvl, lerpf(1.0, 0.92, dawn))
					if sunset > 0.01:
						glint_tint = glint_tint.lerp(Color(1.0, 0.78, 0.48), sunset * (0.55 if cloudy else 0.90))
						light_lvl = minf(light_lvl, lerpf(1.0, 0.88, sunset))
				if night > 0.01:
					glint_tint = glint_tint.lerp(Color(0.76, 0.88, 1.0), night * 0.85)
					light_lvl = lerpf(light_lvl, 0.46, night)
					shimmer_str = lerpf(shimmer_str, 0.78, night)
				if rainy:
					glint_tint = glint_tint.lerp(Color(0.84, 0.92, 0.98), 0.72)
					light_lvl *= 0.75 if wcode == 2 else 0.65
					shimmer_str *= 1.08 if wcode >= 3 else 0.95
				_atmo_layer.call("configure_water_lighting", glint_tint, sun_x_norm, light_lvl, shimmer_str * (.22 if is_instance_valid(_shelf) else 1.))
			if _atmo_has_water_profile:
				_atmo_layer.call("configure_water_profile", _water_profile_xs, _water_profile_ys)
			_atmo_layer.call("configure_water_shimmer", water_rect, _time, season_idx, tide_h, wcode, shimmer_on)
		else:
			_atmo_layer.call("configure_water_shimmer", Rect2(), _time, season_idx, 0.0, wcode, false)
	_sync_atmosphere_grade(scene)

static func _sort_objects_by_y(a: Dictionary, b: Dictionary) -> bool:
	var af: Vector2 = a.get("meadow_depth", a["feet"]) as Vector2
	var bf: Vector2 = b.get("meadow_depth", b["feet"]) as Vector2
	# A building's last three units are the doorstep. A villager standing
	# on it belongs in front of the wall even if their feet are just north.
	var ay := af.y - 3.0 if a.has("facade") else af.y
	var by := bf.y - 3.0 if b.has("facade") else bf.y
	if ay != by:
		return ay < by
	if a.has("facade") != b.has("facade"):
		return a.has("facade")
	if af.x != bf.x:
		return af.x < bf.x
	return int(a["seq"]) < int(b["seq"])

static func _blend_over(dst: Color, src: Color) -> Color:
	if src.a <= 0.0001:
		return dst
	if dst.a <= 0.0001:
		return src
	var inv: float = 1.0 - src.a
	var out_a: float = src.a + dst.a * inv
	if out_a <= 0.0001:
		return Color(0.0, 0.0, 0.0, 0.0)
	var dst_w: float = dst.a * inv
	return Color(
		(src.r * src.a + dst.r * dst_w) / out_a,
		(src.g * src.a + dst.g * dst_w) / out_a,
		(src.b * src.a + dst.b * dst_w) / out_a,
		out_a
	)

func setup(font: Font) -> void:
	_font = font
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	y_sort_enabled = false
	_create_plant_layout()
	_ensure_sea_backdrop()
	_ensure_popup_layer()
	_ensure_atmo_layer()
	_request_redraw()

func set_dash_ratio(ratio: float) -> void:
	if not is_finite(ratio):
		return
	var next := clampf(ratio, 0.0, 1.0)
	if _dash_ratio < 0.999 and next >= 0.999:
		_dash_ready_flash = 0.22
	if not is_equal_approx(_dash_ratio, next):
		_dash_ratio = next
		_request_redraw()

func advance_time(delta: float) -> void:
	if not is_finite(delta):
		return
	var dt := maxf(delta, 0.0)
	_dash_ready_flash = maxf(0.0, _dash_ready_flash - dt)
	_herd_stage.advance(dt)
	_time += dt
	_mine_effect_age += dt
	_hurt_age += dt
	_action_pose_age += dt
	_pickups.advance(dt)
	_hold_item_age += dt
	if _hold_item_age >= 0.72:
		_hold_item_icon = -1
	if not _dash_ghosts.is_empty():
		var w_g: int = 0
		for i: int in range(_dash_ghosts.size()):
			var gh: Dictionary = _dash_ghosts[i]
			var gage: float = float(gh.get("age", 0.0)) + dt
			if gage < 0.24:
				gh["age"] = gage
				_dash_ghosts[w_g] = gh
				w_g += 1
		if w_g != _dash_ghosts.size():
			_dash_ghosts.resize(w_g)
	for nid: Variant in _npc_motion:
		var m: Dictionary = _npc_motion[nid]
		var mt := float(m.get("move_timer", 0.0))
		if mt > 0.0:
			m["move_timer"] = maxf(0.0, mt - dt)
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - dt)
	if not _mob_flash.is_empty():
		var expired_mobs: Array = []
		for mk: Variant in _mob_flash:
			var rem := float(_mob_flash[mk]) - dt
			if rem <= 0.0:
				expired_mobs.append(mk)
			else:
				_mob_flash[mk] = rem
		for ek: Variant in expired_mobs:
			_mob_flash.erase(ek)
	if not _popups.is_empty():
		var w_p: int = 0
		for i: int in range(_popups.size()):
			var pop: Dictionary = _popups[i]
			var age: float = float(pop.get("age", 0.0)) + dt
			if age < float(pop.get("ttl", 1.05)):
				pop["age"] = age
				_popups[w_p] = pop
				w_p += 1
		if w_p != _popups.size():
			_popups.resize(w_p)
	if not _particles.is_empty():
		var w_pt: int = 0
		for i: int in range(_particles.size()):
			var pt: Dictionary = _particles[i]
			var age: float = float(pt.get("age", 0.0)) + dt
			var ttl: float = float(pt.get("ttl", 0.45))
			if age < ttl:
				pt["age"] = age
				var pos: Vector2 = pt.get("pos", Vector2.ZERO)
				var vel: Vector2 = pt.get("vel", Vector2.ZERO)
				var grav: float = float(pt.get("grav", 0.0))
				pos += vel * dt
				vel.y += grav * dt
				pt["pos"] = pos
				pt["vel"] = vel
				_particles[w_pt] = pt
				w_pt += 1
		if w_pt != _particles.size():
			_particles.resize(w_pt)
	if not _footsteps.is_empty():
		var w_s: int = 0
		for i: int in range(_footsteps.size()):
			var step: Dictionary = _footsteps[i]
			var age: float = float(step.get("age", 0.0)) + dt
			if age < 0.55:
				step["age"] = age
				_footsteps[w_s] = step
				w_s += 1
		if w_s != _footsteps.size():
			_footsteps.resize(w_s)
	var scene_k := str(_state.get("scene_key", ""))
	var player_raw: Variant = _state.get("player")
	if _as_bool(_state.get("moving", false)) and not _as_bool(_state.get("in_boat", false)) and scene_k in ["overworld", "desert"] and _is_finite_vec2(player_raw):
		_step_emit_accum += dt
		if _step_emit_accum >= 0.18:
			_step_emit_accum = 0.0
			var p: Vector2 = player_raw
			var geom_var: Variant = _state.get("layout_geometry")
			var geom: Dictionary = geom_var if geom_var is Dictionary else {}
			var dike_y := float(geom.get("dike_top", 180.0))
			var wet := scene_k == "overworld" and p.y < dike_y and p.y >= _waterline(p.x) - 1.5
			var hard := scene_k == "overworld" and is_hard_surface(p)
			if _footsteps.size() >= 16:
				_footsteps.pop_front()
			_footsteps.append({"pos": p, "age": 0.0, "wet": wet, "hard": hard})
	else:
		_step_emit_accum = 0.12
	_update_wildlife(dt)
	if is_visible_in_tree() and (dt > 0.0 or _dash_ready_flash > 0.0):
		_request_redraw()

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

func clear_transient_fx() -> void:
	_objects.clear()
	_particles.clear()
	_popups.clear()
	_pickups.clear()
	if is_instance_valid(_popup_node):
		_popup_node.visible = false
		_popup_node.queue_redraw()
	_footsteps.clear()
	_dash_ghosts.clear()
	_mob_flash.clear()
	_mine_effect_age = 1.0
	_npc_motion.clear()
	_staff.clear()
	_keeper_last=Vector2.INF
	_keeper_at=-1.
	_hold_item_icon = -1
	_hold_item_age = 1.0
	_frame_emissives.clear()
	_clear_atmo_effects()

func update_state(state: Dictionary, delta: float) -> void:
	_ensure_sea_backdrop()
	_ensure_popup_layer()
	_ensure_atmo_layer()
	var scene_key: String = str(state.get("scene_key", "overworld"))
	var mine_var: Variant = state.get("mine")
	var mine_floor: int = int((mine_var as Dictionary).get("floor", 0)) if mine_var is Dictionary and (scene_key == "mine" or scene_key == "skull") else 0
	if _has_scene_location and (scene_key != _last_scene_key or mine_floor != _last_mine_floor):
		clear_transient_fx()
	_has_scene_location = true
	_last_scene_key = scene_key
	_last_mine_floor = mine_floor
	if not _animal_moving.is_empty():
		_animal_moving.clear()
	var husbandry_var: Variant = state.get("husbandry")
	var animals_var: Variant = (husbandry_var as Dictionary).get("animals") if husbandry_var is Dictionary else null
	if _state.get("day")!=state.get("day"):_pickups.clear()
	_herd_stage.observe(_art,scene_key,state,husbandry_var if husbandry_var is Dictionary else {})
	_herd_stage.advance(delta)
	if animals_var is Array and not (animals_var as Array).is_empty():
		var current_positions: Dictionary = {}
		for raw_animal: Variant in animals_var as Array:
			if not raw_animal is Dictionary:
				continue
			var animal: Dictionary = raw_animal
			var key: String = _animal_key(state, animal)
			var raw_pos: Variant = animal.get("actual_pos", animal.get("pos"))
			if _is_finite_vec2(raw_pos):
				var position: Vector2 = raw_pos as Vector2
				if _animal_positions.has(key) and _animal_positions[key] != position:
					_animal_moving[key] = true
				current_positions[key] = position
		_animal_positions = current_positions
	elif not _animal_positions.is_empty():
		_animal_positions.clear()
	if scene_key!="home" or _state.get("scene_key")!="home" or state.get("day")!=_state.get("day"):
		_pet_at=-100.
	elif state.get("pet_today",false) and not _state.get("pet_today",false):
		_pet_at=_time
	_track_keeper(state)
	_track_villagers(state,scene_key)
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
	var greenhouse := _as_bool(_state.get("has_greenhouse",false)) and _is_coastal_layout()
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
			_coastal_trees = cached["trees"]
			_coastal_lamps = cached["lamps"]
			_coastal_road_props = cached["road_props"]
			_coastal_flowerbeds = cached.get("flowerbeds", [])
			_coastal_meadow_clusters = cached.get("clusters", [])
			_village_harbor_sites = cached["harbor"]
			_coastal_access_rows = cached["access"]
			_paved_pixels = cached["paving"]
		else:
			_make_ground(world_seed)
			if not _terrain_cache.has(tkey):
				while _terrain_cache_order.size() >= 6:
					var oldest: String = _terrain_cache_order.pop_front()
					_terrain_cache.erase(oldest)
				_terrain_cache_order.append(tkey)
			_terrain_cache[tkey] = {
				"geometry": geometry,
				"terrain": _terrain,
				"plants": _coastal_plant_groups,
				"trees": _coastal_trees,
				"lamps": _coastal_lamps,
				"road_props": _coastal_road_props,
				"flowerbeds": _coastal_flowerbeds,
				"clusters": _coastal_meadow_clusters,
				"harbor": _village_harbor_sites,
				"access": _coastal_access_rows,
				"paving": _paved_pixels,
			}
	_request_redraw()

func _animal_key(state: Dictionary, animal: Dictionary) -> String:
	return "%s/%d/%d/%d" % [str(state.get("scene_key","")),int(animal.get("epoch",0)),int(animal.get("area_id",-1)),int(animal.get("index",-1))]

func workshop_picture(action: String) -> Texture2D:
	if action == "wood": return _workshop.picture("timber")
	if action == "clock": return null
	return _art.building("greenhouse")

func icon(id: int) -> Texture2D:
	return _art.item(id)

func animal_at(point: Vector2, products: bool) -> Dictionary:
	if _framing: return {}
	return _herd_stage.hit(point,_time,products)

func coop_fixture_at(point: Vector2) -> Vector2:
	if _state.get("scene_key")!="coop" or _framing: return Vector2.INF
	return _touch.fixture_at(_objects,point)

func herd_portrait(animal: Dictionary) -> Texture2D:
	if _as_bool(animal.get("incubating")):
		return _art.livestock_product(int(animal.get("incubation_icon",71)))
	if not animal.get("kind") is int: return null
	var pose: int = animal.get("portrait_pose",0) if animal.get("portrait_pose") is int else 0
	var fresh := _herd_stage.frames.texture(animal.kind,pose,animal.get("portrait_right")==true)
	if fresh: return fresh
	return _art.livestock_animal(animal.kind).get("texture") as Texture2D

func portrait(id: int) -> Texture2D:
	return _art.npc_portrait(id)

func set_route_points(points: Array) -> void:
	_route_points.clear()
	for pt: Variant in points:
		if pt is Vector2 and is_finite((pt as Vector2).x) and is_finite((pt as Vector2).y):
			_route_points.append(pt as Vector2)
	_request_redraw()

func _draw() -> void:
	if _state.is_empty():
		if is_instance_valid(_sea_bg_node):
			_sea_bg_node.visible = false
		if is_instance_valid(_light): _light.visible = false
		if is_instance_valid(_popup_node):
			_popup_node.visible = false
		return
	_coast.begin(_state, _season)
	_frame_vis_rect_tight = _visible_world_rect(0.0)
	_frame_vis_rect = _frame_vis_rect_tight.grow(48.0)
	_objects.clear()
	_world_overlays.clear()
	_frame_emissives.clear()
	if _atmo_has_stream_glow and is_instance_valid(_atmo_layer):
		_atmo_layer.call("begin_world_glows")
	_village_harbor_selected_anchor = null
	var scene: String = str(_state.get("scene_key", "overworld"))
	var has_sea_bg: bool = is_instance_valid(_sea_bg_node) and _sea_bg_node.is_inside_tree()
	if is_instance_valid(_sea_bg_node):
		_sea_bg_node.visible = (scene == "overworld")
	if scene == "overworld":
		if not has_sea_bg:
			_draw_outdoors_backdrop(self)
		_draw_outdoors()
		if _is_coastal_layout(): _draw_village_harbor_work()
	elif scene in ["mine", "skull"]:
		_draw_mine()
	elif scene == "desert":
		_draw_desert()
	else:
		_draw_room(scene)
	if not _through_lens: _draw_footsteps(scene)
	if not _framing: _draw_route_breadcrumbs(scene)
	_draw_coastal_wildlife_ground(scene)
	if not _framing: _draw_fishing_spots(scene)
	_draw_people(scene)
	_objects.sort_custom(_sort_objects_by_y)
	if _through_lens: _print_shadows.draw(self,_objects,scene,_coast)
	_coast.cast_shadows(self, _objects, scene)
	var frame_player_pos: Vector2 = _finite_vec2(_state.get("player"), Vector2(-9999.0, -9999.0))
	_drawn_people.clear()
	for object: Dictionary in _objects:
		_paint_object(object, frame_player_pos)
		if object.has("rim") or object.has("villager"): _drawn_people.append(object)
	_drawn_people.clear()
	_draw_world_overlays()
	_draw_fishing_line(scene)
	_draw_particles()
	_draw_coastal_butterflies(scene)
	if scene in ["mine", "skull"]:
		_draw_mine_light()
		_draw_mine_effect()
	if is_instance_valid(_light):
		_light.sync(self,scene)
	_draw_evening(scene)
	if not _framing and scene in ["overworld", "coop", "barn"]:
		_draw_husbandry_badges()
	_sync_atmosphere_layer(scene)
	if is_instance_valid(_popup_node) and _popup_node.is_inside_tree():
		var show_pops: bool = not _framing and not _state.is_empty()
		_popup_node.visible = show_pops
		if show_pops:
			_popup_node.queue_redraw()
	elif not _framing:
		_draw_symbols(self)
		_draw_popups()

func _draw_symbols(canvas: CanvasItem) -> void:
	if _state.is_empty(): return
	var scene := str(_state.get("scene_key","overworld"))
	_draw_target_reticle(scene,canvas)
	_draw_held_item(canvas)
	_draw_dash_indicator(canvas)
	_draw_world_bubbles(scene,canvas)

func _camera_zoom_scale() -> float:
	var vp: Viewport = get_viewport()
	if vp != null:
		var cam: Camera2D = vp.get_camera_2d()
		if cam != null and is_finite(cam.zoom.x) and absf(cam.zoom.x) > 0.1:
			return clampf(absf(cam.zoom.x), 1.0, 12.0)
	return 4.0 if str(_state.get("scene_key", "overworld")) == "overworld" else 6.0

func _draw_world_crisp_text_on(
	canvas: CanvasItem,
	world_pos: Vector2,
	text: String,
	color: Color,
	screen_mult: float = 1.0,
	centered: bool = true,
	outlined: bool = true,
	outline_col: Color = Color(0.12, 0.07, 0.04, 0.92),
	baseline_at_pos: bool = false
) -> void:
	if _font == null or text.is_empty() or not world_pos.is_finite():
		return
	var cam_z: float = _camera_zoom_scale()
	var px_mult: float = maxf(1.0, roundf(screen_mult))
	var txt_scale: float = px_mult / cam_z
	var tsize: Vector2 = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, WORLD_FONT_NATIVE_PX)
	var ascent: float = _font.get_ascent(WORLD_FONT_NATIVE_PX)
	var ox: float = world_pos.x - (tsize.x * 0.5 * txt_scale if centered else 0.0)
	var oy: float = world_pos.y - (ascent * txt_scale if baseline_at_pos else tsize.y * txt_scale)
	var snap_origin := Vector2(roundf(ox * cam_z) / cam_z, roundf(oy * cam_z) / cam_z)
	var base_pt := Vector2(0.0, ascent)
	canvas.draw_set_transform(snap_origin, 0.0, Vector2(txt_scale, txt_scale))
	if outlined and outline_col.a > 0.005:
		for off: Vector2 in POPUP_OUTLINE_OFFSETS:
			canvas.draw_string(_font, base_pt + off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, WORLD_FONT_NATIVE_PX, outline_col)
		var drop_col := Color(outline_col.r, outline_col.g, outline_col.b, outline_col.a * 0.72)
		canvas.draw_string(_font, base_pt + Vector2(0.0, 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, WORLD_FONT_NATIVE_PX, drop_col)
		canvas.draw_string(_font, base_pt + Vector2(1.0, 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, WORLD_FONT_NATIVE_PX, drop_col)
	elif outline_col.a > 0.005:
		canvas.draw_string(_font, base_pt + Vector2(0.0, 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, WORLD_FONT_NATIVE_PX, outline_col)
	canvas.draw_string(_font, base_pt, text, HORIZONTAL_ALIGNMENT_LEFT, -1, WORLD_FONT_NATIVE_PX, color)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _queue_overlay_rect(rect: Rect2, color: Color, filled: bool = true, width: float = -1.0) -> void:
	_world_overlays.append({"kind": "rect", "rect": rect, "color": color, "filled": filled, "width": width})

func _queue_overlay_tex(texture: Texture2D, rect: Rect2, tint: Color = Color.WHITE) -> void:
	if texture == null:
		return
	_world_overlays.append({"kind": "tex", "texture": texture, "rect": rect, "tint": tint})

func _queue_overlay_string(pos: Vector2, text: String, size: int, color: Color) -> void:
	if _font == null or text.is_empty():
		return
	_world_overlays.append({"kind": "text", "pos": pos, "text": text, "size": size, "color": color})

func _draw_world_overlays() -> void:
	for ov: Dictionary in _world_overlays:
		var kind: String = str(ov.get("kind", ""))
		if kind == "rect":
			draw_rect(ov["rect"] as Rect2, ov["color"] as Color, _as_bool(ov.get("filled", true)), float(ov.get("width", -1.0)))
		elif kind == "tex":
			draw_texture_rect(ov["texture"] as Texture2D, ov["rect"] as Rect2, false, ov.get("tint", Color.WHITE) as Color)
		elif kind == "text" and _font != null:
			var ov_pos: Vector2 = ov["pos"] as Vector2
			var ov_txt: String = str(ov["text"])
			var ov_col: Color = ov["color"] as Color
			var is_dark: bool = ov_col.get_luminance() < 0.36
			var contrast_col: Color = Color(0.98, 0.93, 0.80, ov_col.a * 0.65) if is_dark else Color(0.12, 0.07, 0.04, ov_col.a * 0.88)
			_draw_world_crisp_text_on(self, ov_pos, ov_txt, ov_col, 1.0, false, not is_dark, contrast_col, true)

func _snap(value: float) -> float:
	return roundf(value / PIXEL) * PIXEL

func _snap_point(point: Vector2) -> Vector2:
	return Vector2(_snap(point.x), _snap(point.y))

func _hash(x: int, y: int, seed_value: int) -> int:
	return (x * 73856093 ^ y * 19349663 ^ seed_value * 83492791) & 0x7fffffff

func _road_y(x: float) -> float:
	return _snap(248.0 + sin(x * 0.014 + 0.4) * 3.0 + sin(x * 0.031) * 1.5)

func _pack_rgb(colors: Array[Color]) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(colors.size() * 3)
	for i: int in range(colors.size()):
		var c: Color = colors[i]
		out[i * 3] = c.r8
		out[i * 3 + 1] = c.g8
		out[i * 3 + 2] = c.b8
	return out

func _make_ground(world_seed: int) -> void:
	var broad: FastNoiseLite = FastNoiseLite.new()
	broad.seed = world_seed % 2147483647
	broad.frequency = 0.018
	broad.fractal_octaves = 1
	_coastal_plant_groups = []
	_coastal_trees = []
	_coastal_lamps = []
	_coastal_road_props = []
	_coastal_flowerbeds = []
	_coastal_meadow_clusters = []
	_village_harbor_sites = []
	_coastal_access_rows = []
	_paved_pixels = PackedByteArray()
	if _is_coastal_layout():
		var geometry_var: Variant = _state.get("layout_geometry")
		var geometry: Dictionary = geometry_var as Dictionary if geometry_var is Dictionary else {}
		var image: Image = _make_coastal_ground(geometry, broad, world_seed)
		_terrain = ImageTexture.create_from_image(image)
		return
	var season_dict: Dictionary = SEASON_GROUND[_season]
	var sand_col := Color(season_dict["sand"])
	var sand_dark_col := sand_col.darkened(0.025)
	var edge_col := Color(season_dict["edge"])
	var dark_col := Color(season_dict["dark"])
	var light_col := Color(season_dict["light"])
	var coast_edges := PackedFloat32Array(); coast_edges.resize(1280)
	for x: int in range(1280):
		coast_edges[x] = _snap(201.0 + broad.get_noise_2d(float(x) * PIXEL, 181.0) * 5.0)
	var noise_img: Image = broad.get_image(1280, 720, false, false)
	var pal_bytes := _pack_rgb([
		_grass[0], _grass[1], _grass[2],
		_dirt[0], _dirt[1], _dirt[2],
		sand_col, sand_dark_col, SAND_SPECK, edge_col,
		ROAD_BORDER, ROAD_EDGE, dark_col, light_col, FLECK_LIGHT, FLECK_DARK
	])
	var data: PackedByteArray = TideGameBridge.generate_ground_rgb8(world_seed, _season, noise_img.get_data(), coast_edges, pal_bytes)
	var image := Image.create_from_data(1280, 720, false, Image.FORMAT_RGB8, data)
	_terrain = ImageTexture.create_from_image(image)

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
		var rdict: Dictionary = road as Dictionary
		var id: String = str(rdict.get("id", ""))
		if id in ["harbor_work_yard","boatyard_street_link","main_street","sea_boardwalk"]:
			paths[id] = _packed_vec2(rdict.get("points", []))
	var yard: PackedVector2Array = _packed_vec2(paths.get("harbor_work_yard"))
	var spur: PackedVector2Array = _packed_vec2(paths.get("boatyard_street_link"))
	var street: PackedVector2Array = _packed_vec2(paths.get("main_street"))
	var boardwalk: PackedVector2Array = _packed_vec2(paths.get("sea_boardwalk"))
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
			var polygon: PackedVector2Array = _packed_vec2(surface.get("polygon", []))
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
		for y: int in range(first.y,last.y):
			for x: int in range(first.x,last.x):
				var point := Vector2(x,y)*PIXEL
				if point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point,a,b)) <= radius*radius:
					mask.set_pixel(x,y,Color.WHITE)

func _ground_clear(mask: Image, area: Rect2) -> bool:
	var start := Vector2i((area.position / PIXEL).floor())
	var finish := Vector2i((area.end / PIXEL).ceil())
	if start.x < 0 or start.y < 0 or finish.x > mask.get_width() or finish.y > mask.get_height(): return false
	for y: int in range(start.y,finish.y):
		for x: int in range(start.x,finish.x):
			if mask.get_pixel(x,y).r > 0.5: return false
	return true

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
	var open_runs: Dictionary = {}
	# Convert local blocked cells to vertically merged Rect2 runs for Art's guard.
	# The same raster excludes the exterior while searching for a placement.
	for y: int in range(first.y, last.y):
		var next_runs: Dictionary = {}
		var left: int = -1
		for x: int in range(first.x, last.x + 1):
			if x < last.x and mask.get_pixel(x, y).r > 0.5:
				if left < 0: left = x
			elif left >= 0:
				var span_key: int = (left << 16) | (x - left)
				if open_runs.has(span_key):
					var r: Rect2 = open_runs[span_key] as Rect2
					r.size.y += PIXEL
					next_runs[span_key] = r
					open_runs.erase(span_key)
				else:
					next_runs[span_key] = Rect2(Vector2(left, y) * PIXEL, Vector2(x - left, 1) * PIXEL)
				left = -1
			if x < last.x and not Geometry2D.is_point_in_polygon(Vector2(x, y) * PIXEL, polygon):
				mask.set_pixel(x, y, Color.WHITE)
		for closed: Variant in open_runs.values():
			exclusions.append(closed)
		open_runs = next_runs
	for rem: Variant in open_runs.values():
		exclusions.append(rem)
	var center := bounds.get_center()
	var candidates: Array[Vector2] = []
	for y: int in range(ceili(bounds.position.y+6.0),floori(bounds.end.y-6.0)+1):
		for x: int in range(ceili(bounds.position.x+9.0),floori(bounds.end.x-9.0)+1):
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
	var any_visible: bool = false
	for site: Dictionary in _village_harbor_sites:
		if _frame_vis_rect.intersects(site["bounds"] as Rect2):
			any_visible = true
			break
	if not any_visible:
		return
	_harbor_occupied_scratch.clear()
	for key: String in HARBOR_OCC_KEYS:
		var entities: Variant = _state.get(key)
		if not entities is Array: return
		for row: Variant in entities:
			if not row is Dictionary or not _is_finite_vec2((row as Dictionary).get("pos")): return
			var rpos: Vector2 = (row as Dictionary).get("pos") as Vector2
			_harbor_occupied_scratch.append(Rect2(rpos, Vector2.ZERO).grow(8.0))
	# Outdoor objects are queued but not painted yet. Use their actual
	# destination rectangles, with the same crop, scale and anchor as paint.
	for object: Dictionary in _objects:
		if object.has("animal") or object.has("villager") or object.has("rim"): continue
		var orect: Rect2 = object["rect"] as Rect2 if object.has("rect") else _object_rect(object)
		_harbor_occupied_scratch.append(orect.abs().grow(1.0))
	for site: Dictionary in _village_harbor_sites:
		var site_bounds: Rect2 = site["bounds"] as Rect2
		if not _frame_vis_rect.intersects(site_bounds):
			continue
		var static_exclusions: Array = site["exclusions"] as Array
		for point: Vector2 in site["candidates"]:
			if not point.is_finite(): continue
			var footprint := _harbor_footprint(point)
			var blocked: bool = false
			for ex_area: Variant in static_exclusions:
				if ex_area is Rect2 and footprint.intersects(ex_area as Rect2):
					blocked = true
					break
			if not blocked:
				for occ_area: Rect2 in _harbor_occupied_scratch:
					if footprint.intersects(occ_area):
						blocked = true
						break
			if blocked: continue
			# Soft organic worn-earth & coastal-pebble ground patch beneath net/crates (no flat box).
			var p0 := footprint.position
			var sz := footprint.size
			draw_rect(Rect2(p0 + Vector2(2.0, 1.5), Vector2(sz.x - 4.0, sz.y - 3.0)), Color(0.70, 0.59, 0.42, 0.45))
			draw_rect(Rect2(p0 + Vector2(1.0, 2.5), Vector2(sz.x - 2.0, sz.y - 5.0)), Color(0.76, 0.65, 0.47, 0.40))
			draw_rect(Rect2(p0 + Vector2(3.5, 2.5), Vector2(sz.x - 7.0, sz.y - 5.0)), Color(0.84, 0.74, 0.56, 0.42))
			for peb: Vector2 in HARBOR_PEBBLES:
				draw_rect(Rect2(p0 + peb, Vector2(1.0, 0.5)), Color("9e967e"))
			var harbor_tex: Texture2D = _polish_tex("harbor_crates_nets", 0)
			if harbor_tex != null:
				_add_object(harbor_tex, point + Vector2(0.0, 3.5), 17.5, 13.0, 0.5, false)
			else:
				_harbor_excl_scratch.clear()
				for ex_v: Variant in static_exclusions:
					_harbor_excl_scratch.append(ex_v)
				for occ_area: Rect2 in _harbor_occupied_scratch:
					if occ_area.intersects(site_bounds):
						_harbor_excl_scratch.append(occ_area)
				_art.draw_village_harbor_work(self, point, site["polygon"] as PackedVector2Array, _harbor_excl_scratch, true)
			_village_harbor_selected_anchor = point
			return

func _make_coastal_ground(geometry: Dictionary, broad: FastNoiseLite, world_seed: int) -> Image:
	var land_y := clampf(float(geometry.get("village_top",200.0)),0.0,360.0)
	var edge_ys := PackedFloat32Array(); edge_ys.resize(1280)
	for x: int in range(1280):
		edge_ys[x] = _snap(land_y + broad.get_noise_2d(float(x) * PIXEL, land_y) * 2.5)
	var noise_img: Image = broad.get_image(1280, 720, false, false)
	var pal_colors: Array[Color] = []
	for hex: String in COASTAL_GROUND_PALETTE[_season]:
		pal_colors.append(Color(hex))
	var pal_bytes := _pack_rgb(pal_colors)
	var rgb: PackedByteArray = TideGameBridge.generate_coastal_ground_rgb8(world_seed, _season, land_y, noise_img.get_data(), edge_ys, pal_bytes)
	var roads: Variant = geometry.get("roads")
	var image: Image = Image.create_from_data(1280, 720, false, Image.FORMAT_RGB8, rgb)
	# Earth color reaches under the road. Only solid-looking plants need
	# the wider mandatory road clearance.
	var mask := _coastal_ground_exclusion_mask(geometry,land_y,image.get_size(),false)
	var landmarks := {}
	for point: Variant in geometry.get("landmarks",[]):
		if point is Dictionary and point.get("pos") is Vector2:
			landmarks[str(point.get("id",""))] = point.pos
	_coastal_access_rows = _coastal_access_thresholds(geometry)
	if roads is Array:
		_exclude_coastal_roads(mask,roads)
		_cache_harbor_work(geometry,roads,mask)
	var road_segs: Array[Dictionary] = _road_segments(roads) if roads is Array else []
	for point: Vector2 in landmarks.values():
		_mark_ground_rect(mask,Rect2(point-Vector2(8,8),Vector2(16,16)))
	if landmarks.get("pond") is Vector2:
		_mark_ground_rect(mask,Rect2(landmarks["pond"]-Vector2(22,20),Vector2(44,30)))
	CoastPaint.finish_ground(image,_season,world_seed,land_y)
	preload("res://VillageGround.gd").new().lay(image,geometry,_state.get("farm",[]),_season,world_seed)
	var crest := _safe_float(geometry.get("dike_top"),land_y)
	_streets.paint(image,mask,road_segs,landmarks,_season,world_seed,crest,_terrain_has_greenhouse)
	_paved_pixels = _streets.paved_pixels
	_yard_art.reserve(self,mask,geometry)
	_seed_coastal_plant_groups(mask,broad,land_y,world_seed,landmarks)
	return image

# A clear footprint alone can put the wick inside a wall, especially
# behind the left-hand counter of the shop. Use each facade's art anchor.
func _facade_bounds(landmarks: Dictionary) -> Array[Rect2]:
	var entries: Array[Rect2] = []
	for id: String in ["home","shop","saloon","smith","museum","hall","movie","joja","barn","coop","greenhouse","board","bus","mine"]:
		if not landmarks.get(id) is Vector2: continue
		if id=="greenhouse" and not _terrain_has_greenhouse: continue
		var sprite: Texture2D
		match id:
			"board": sprite = _art.notice_board()
			"bus": sprite = _art.travel_bus()
			"mine": sprite = _art.mine_entrance()
			_: sprite = _art.building(id)
		if not sprite: continue
		var origin: Vector2 = landmarks[id]
		if id=="bus": origin.y+=2.5
		var scale := sprite.get_size()*PIXEL
		var pivot := Vector2(.80 if id=="shop" else .50,1.)
		entries.append(Rect2(origin-scale*pivot,scale))
	return entries

static func _lamp_clear(point: Vector2, fronts: Array[Rect2]) -> bool:
	var mask := Rect2(point-Vector2(5.,16.),Vector2(10.,16.))
	for front: Rect2 in fronts:
		if front.intersects(mask): return false
	return true

func _seed_coastal_plant_groups(mask: Image, broad: FastNoiseLite, land_y: float, world_seed: int, landmarks: Dictionary) -> void:
	# 1. Lush seasonal coastal shade trees in verified clear meadow pockets (never over bases, roads, farm, or landmarks).
	var tree_candidates: Array[Vector2] = [
		Vector2(23,214), Vector2(199,293), Vector2(235,317), Vector2(267,320),
		Vector2(316,294), Vector2(368,284), Vector2(427,222), Vector2(449,216),
		Vector2(515,337), Vector2(556,339), Vector2(600,222), Vector2(618,326),
		Vector2(78,344), Vector2(174,344), Vector2(266,346), Vector2(307,350),
		Vector2(352,347), Vector2(18,304), Vector2(152,286), Vector2(438,313),
		Vector2(14,260), Vector2(14,338), Vector2(120,346), Vector2(575,343)
	]
	for idx: int in range(tree_candidates.size()):
		var pt := _snap_point(tree_candidates[idx])
		if pt.y < land_y + 10.0 or pt.x < 12.0 or pt.x > 628.0 or pt.y > 352.0: continue
		var base_fp := Rect2(pt - Vector2(9, 10), Vector2(18, 12))
		if not _ground_clear(mask, base_fp): continue
		var too_close := false
		for existing: Dictionary in _coastal_trees:
			if pt.distance_squared_to(existing.pos) < 576.0:
				too_close = true
				break
		if too_close: continue
		var tree_id := 3 if idx % 3 == 0 else 4
		var tree_h := 38.0 + float(posmod(_hash(idx, 53, world_seed), 8))
		# The low side of the pond and the beach wrack line stay in sight.
		if pt==Vector2(307,350):
			tree_h=41.
			tree_id=5
		if pt==Vector2(449,216): tree_h=31.
		_coastal_trees.append({"pos": pt, "id": tree_id, "height": tree_h, "footprint": base_fp})
		# Mark the tree base so shrubs/lamps stay cleanly beside it.
		_mark_ground_rect(mask, Rect2(pt - Vector2(6, 5), Vector2(12, 7)))
	# 2. Vintage coastal harbor & village street lamp posts cleanly framing boulevards & plazas (glow warmly at dusk/night).
	var fronts := _facade_bounds(landmarks)
	var lamp_spots: Array[Vector2] = [
		Vector2(91,239), Vector2(95,207), Vector2(145,208), Vector2(219,251),
		Vector2(224,306), Vector2(290,239), Vector2(311,278), Vector2(356,226),
		Vector2(370,308), Vector2(430,239), Vector2(440,281), Vector2(498,302),
		Vector2(522,277), Vector2(581,279), Vector2(423,330)
	]
	var spiral: Array[Vector2] = [
		Vector2.ZERO, Vector2(0, -4), Vector2(0, 4), Vector2(-4, 0), Vector2(4, 0),
		Vector2(-7, -4), Vector2(7, -4), Vector2(-7, 4), Vector2(7, 4), Vector2(0, -8), Vector2(0, 8)
	]
	for base_lp: Vector2 in lamp_spots:
		for nudge: Vector2 in spiral:
			var lp := _snap_point(base_lp + nudge)
			if lp.y < land_y + 5.0 or lp.x < 12.0 or lp.x > 628.0 or lp.y > 348.0: continue
			if not _lamp_clear(lp,fronts) or not _ground_clear(mask, Rect2(lp - Vector2(2, 2), Vector2(4, 4))): continue
			var near_lamp := false
			for other: Vector2 in _coastal_lamps:
				if lp.distance_squared_to(other) < 576.0:
					near_lamp = true
					break
			if not near_lamp:
				_coastal_lamps.append(lp)
				_mark_ground_rect(mask, Rect2(lp - Vector2(3, 4), Vector2(6, 5)))
				break
	# 2b. Storytelling roadside props: wayfinding signposts, mooring bollards, benches & flower planters.
	var prop_candidates: Array = [
		["signpost", Vector2(214, 261), Vector2(4,4), "market"],
		["signpost", Vector2(435, 304), Vector2(4,4), "foundry"],
		["signpost", Vector2(525, 293), Vector2(4,4), "bus"],
		["bollard", Vector2(116,205), Vector2(3,3)],
		["bollard", Vector2(218,205), Vector2(3,3)],
		["bench", Vector2(130,207), Vector2(8,4)],
		["bench", Vector2(268,245), Vector2(8,4)],
		["bench", Vector2(403,259), Vector2(8,4)],
		["bench", Vector2(358,306), Vector2(8,4)],
		["bench", Vector2(605,300), Vector2(8,4)],
		["planter", Vector2(224,290), Vector2(7,3.5)],
		["planter", Vector2(360,312), Vector2(7,3.5)]
	]
	for item: Array in prop_candidates:
		var kind: String = str(item[0])
		var target: Vector2 = item[1]
		var sz: Vector2 = item[2]
		for nudge: Vector2 in spiral:
			var pt := _snap_point(target + nudge)
			if pt.y < land_y + 5.0 or pt.x < 12.0 or pt.x > 628.0 or pt.y > 348.0: continue
			var fp := Rect2(pt - Vector2(sz.x * 0.5, sz.y * 0.75), sz)
			if not _ground_clear(mask, fp): continue
			if kind=="signpost" and not _lamp_clear(pt,fronts): continue
			var too_close := false
			for lamp_pt: Vector2 in _coastal_lamps:
				if pt.distance_squared_to(lamp_pt) < 196.0:
					too_close = true
					break
			if too_close: continue
			for existing: Dictionary in _coastal_road_props:
				var min_d := 36.0 if kind == "signpost" and existing.kind == "signpost" else 10.0
				if pt.distance_squared_to(existing.pos) < min_d * min_d:
					too_close = true
					break
			if too_close: continue
			_coastal_road_props.append({"kind": kind, "pos": pt, "footprint": fp, "lane": item[3] if item.size()>3 else ""})
			_mark_ground_rect(mask, fp.grow(1.5))
			break
	# 2c. Seasonal raised stone & cedar flowerbeds along avenues, yards & lawns.
	var bed_candidates: Array = [
		["stone_round",Vector2(274,248),Vector2(16,10),0],
		["timber_rect",Vector2(36,244),Vector2(14,7),1],
		["timber_rect",Vector2(82,242),Vector2(12,7),2],
		["stone_rect",Vector2(189,274),Vector2(13,7),0],
		["timber_rect",Vector2(212,291),Vector2(11,6),2],
		["stone_rect",Vector2(338,227),Vector2(12,6),0],
		["stone_rect",Vector2(363,276),Vector2(14,7),1],
		["stone_rect",Vector2(390,253),Vector2(14,7),2],
		["timber_rect",Vector2(469,317),Vector2(14,7),1],
		["timber_rect",Vector2(535,235),Vector2(14,7),0],
		["timber_rect",Vector2(76,315),Vector2(13,7),2]
	]
	for bspec: Array in bed_candidates:
		var bkind: String = str(bspec[0])
		var btarget: Vector2 = bspec[1]
		var bsz: Vector2 = bspec[2]
		var bvar: int = int(bspec[3])
		for nudge: Vector2 in spiral:
			var pt := _snap_point(btarget + nudge)
			if pt.y < land_y + 8.0 or pt.x < 14.0 or pt.x > 626.0 or pt.y > 348.0: continue
			var fp := Rect2(pt - bsz * 0.5, bsz)
			if not _ground_clear(mask, fp.grow(1.0)): continue
			var near_bed := false
			for existing: Dictionary in _coastal_flowerbeds:
				if pt.distance_squared_to(existing.pos) < 196.0:
					near_bed = true
					break
			if near_bed: continue
			_coastal_flowerbeds.append({"kind": bkind, "pos": pt, "size": bsz, "variant": bvar, "footprint": fp})
			_mark_ground_rect(mask, fp.grow(1.5))
			break
	# 3. Flowering coastal bushes, purple shore blossoms, and sea-oats clusters.
	for row: Array in [
		["boatyard",Vector2(39,6)],["boatyard",Vector2(-27,20)],
		["hall",Vector2(-37,12)],["museum",Vector2(25,-15)],["smith",Vector2(27,8)],
		["home",Vector2(-26,23)],["coop",Vector2(32,-8)],["barn",Vector2(-9,18)],
		["greenhouse",Vector2(33,14)],["minecart",Vector2(-23,-4)],["quarry",Vector2(-22,14)],
		["saloon",Vector2(28,14)],["shop",Vector2(-26,-12)],["pond",Vector2(18,10)]
	]:
		if row[0] == "greenhouse" and not _terrain_has_greenhouse: continue
		var anchor: Variant = landmarks.get(row[0])
		if not anchor is Vector2: continue
		var center: Vector2 = anchor + row[1]
		for i: int in range(6):
			var offset := Vector2(posmod(_hash(i,19,int(center.x)+world_seed),39)-19,posmod(_hash(i,77,int(center.y)+world_seed),25)-12)
			var point := _snap_point(center+offset)
			if point.y < land_y+6.0 or broad.get_noise_2d(point.x,point.y) < -0.58: continue
			var is_flower := (i == 1 or i == 4) and _season != 3
			var plant_id: int = 12 if is_flower else [0, 1, 0, 2, 0, 1][i]
			var height: float = 6.5 if is_flower else [7.0, 5.5, 6.5, 6.0, 7.5, 5.0][i]
			var footprint := Rect2(point-Vector2(6,height),Vector2(12,height+2))
			if not _ground_clear(mask,footprint): continue
			# Keep the low pasture below the barn clear of tall blossoms.
			if row[0]=="barn" and point.y>328.: continue
			var near_existing := false
			for plant: Dictionary in _coastal_plant_groups:
				var spacing := 18. if is_flower and plant.prop else 8.
				if point.distance_squared_to(plant.pos) < spacing*spacing:
					near_existing = true
					break
			if not near_existing:
				_coastal_plant_groups.append({"pos":point,"height":height,"footprint":footprint,"id":plant_id,"prop":is_flower})
	# 4. Small coastal fieldstone & wildflower/clover clusters dotting wide open meadows.
	var cluster_spots: Array[Vector2] = [
		Vector2(28, 224), Vector2(18, 286), Vector2(126, 266), Vector2(150, 294),
		Vector2(180, 326), Vector2(214, 308), Vector2(218, 220), Vector2(246, 326),
		Vector2(308, 302), Vector2(362, 214), Vector2(378, 304), Vector2(414, 260),
		Vector2(466, 214), Vector2(492, 316), Vector2(548, 240), Vector2(588, 260),
		Vector2(560, 326), Vector2(498, 224), Vector2(422, 336), Vector2(148, 262)
	]
	for idx: int in range(cluster_spots.size()):
		if _coastal_meadow_clusters.size() >= 16:
			break
		var target_c := cluster_spots[idx]
		for nudge: Vector2 in spiral:
			var cp := _snap_point(target_c + nudge)
			if cp.y < land_y + 10.0 or cp.x < 16.0 or cp.x > 624.0 or cp.y > 346.0: continue
			var cfp := Rect2(cp - Vector2(3.0, 2.0), Vector2(6.0, 4.0))
			if not _ground_clear(mask, cfp.grow(1.0)): continue
			var too_near := false
			for ex: Dictionary in _coastal_meadow_clusters:
				if cp.distance_squared_to(ex.pos) < 484.0:
					too_near = true
					break
			if too_near: continue
			_coastal_meadow_clusters.append({"pos": cp, "footprint": cfp, "variant": posmod(_hash(idx, 37, world_seed), 3)})
			_mark_ground_rect(mask, cfp.grow(1.0))
			break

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

func _draw_inland_water_above_tide(polygon: PackedVector2Array, lake: bool = false, body_id: String = "") -> void:
	var geometry: Variant = _state.get("layout_geometry")
	var raw_levels: Variant = _state.get("waterline_samples", [])
	var levels: Array = raw_levels if raw_levels is Array else []
	var fallback_raw: float = float(_state.get("waterline", 130.0))
	var fallback: float = fallback_raw if is_finite(fallback_raw) else 130.0
	var cache_ok := is_same(geometry, _inland_water_cache_geom) and (
		(levels.size() > 1 and is_same(levels, _inland_water_cache_levels_ref)) or
		(levels.size() <= 1 and _inland_water_cache_levels_ref.is_empty() and fallback == _inland_water_cache_wl)
	)
	if not cache_ok:
		_inland_water_cache.clear()
		_inland_water_cache_geom = geometry
		_inland_water_cache_levels_ref = levels if levels.size() > 1 else []
		_inland_water_cache_wl = fallback
	if not lake and not body_id.is_empty() and is_instance_valid(_shelf) and _shelf.visible and _shelf.river_id == body_id:
		return
	var key := body_id if not body_id.is_empty() else str(polygon.size())
	var rows: Array[PackedVector2Array]
	if _inland_water_cache.has(key):
		rows = _inland_water_cache[key]
	else:
		rows = _inland_water_row_segments(polygon)
		_inland_water_cache[key] = rows
	if rows.is_empty():
		return
	var vis_rect: Rect2 = _frame_vis_rect_tight.grow(16.0)
	var geom: Dictionary = geometry if geometry is Dictionary else {}
	var minute_w: float = float(_state.get("minute", 720.0))
	var rainy_w: bool = _weather_code(str(_state.get("weather", "晴"))) >= 2
	if lake and body_id=="lake" and _art.pools.garden(self,rows,_season,vis_rect,_time,rainy_w,minute_w):
		return
	WaterwayPaint.draw_inland_water(self, rows, lake, geom, _season, minute_w, rainy_w, _time, vis_rect)

# Materials are keyed to the Core road catalogue. Unknown roads use the
# village treatment and are still drawn with their projected point and width.
func _road_style(road_id: String) -> String:
	match road_id:
		"market_rise","main_street","sea_boardwalk","harbor_work_yard","boatyard_street_link","shop_front_link","market_approach","market_south","saloon_front_link","market_lane","civic_connector","civic_street","hall_board_link","smith_front_link","east_avenue","market_museum_connector","museum_front_link","museum_door_link","joja_front_link","joja_door_link":
			return "village"
		"farm_gate_link","western_daily_loop","home_front_link","home_door_link","greenhouse_link","coop_front_link","coop_door_link","barn_front_link","barn_door_link":
			return "farm"
		"foundry_lane","east_mountain","mine_service_yard","minecart_service_link","quarry_link":
			return "mine"
		_:
			return "footpath"

func _road_segments(roads: Array) -> Array[Dictionary]:
	var segments: Array[Dictionary] = []
	for road: Variant in roads:
		if not road is Dictionary: continue
		var rdict: Dictionary = road as Dictionary
		var points: PackedVector2Array = _packed_vec2(rdict.get("points", []))
		var width: float = _safe_float(rdict.get("width"), 0.0)
		if width <= 0.0: continue
		for i: int in range(points.size()-1):
			var a: Vector2 = points[i]
			var b: Vector2 = points[i+1]
			if is_finite(a.x) and is_finite(a.y) and is_finite(b.x) and is_finite(b.y) and a.distance_to(b) > 0.001:
				var id := str(rdict.get("id",""))
				segments.append({"a":a,"b":b,"width":width,"id":id,"style":_road_style(id)})
	return segments

func _coastal_access_thresholds(geometry: Dictionary) -> Array[PackedVector2Array]:
	var rows: Array[PackedVector2Array] = []
	var crest: float = _safe_float(geometry.get("dike_top"), NAN)
	var village: float = _safe_float(geometry.get("village_top"), NAN)
	if not is_finite(crest) or not is_finite(village) or crest >= village: return rows
	for surface: Dictionary in geometry.get("walk_surfaces",[]):
		if str(surface.get("id", "")) != "sea_pier": continue
		var polygon: PackedVector2Array = _packed_vec2(surface.get("polygon", []))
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
		var blocked_span: bool = false
		for area_v: Variant in reserved:
			if area_v is Rect2 and (area_v as Rect2).intersects(footprint):
				blocked_span = true
				break
		if blocked_span: continue
		# The highest value of this piecewise linear curve is at an
		# endpoint or a live sample knot inside the strip.
		var deepest := maxf(_waterline(left.x),_waterline(right.x))
		var first := maxi(0,ceili(left.x/spacing))
		var last := mini(samples.size()-1,floori(right.x/spacing))
		for index: int in range(first,last+1):
			deepest = maxf(deepest,float(samples[index]))
		if is_finite(deepest) and deepest < footprint.position.y:
			draw_line(left,right,COASTAL_STONE,PIXEL)

func _ensure_walk_surface_cache(geometry: Dictionary) -> void:
	if is_same(geometry, _cached_walk_surfaces_geom):
		return
	_cached_walk_surfaces_geom = geometry
	_cached_walk_surfaces.clear()
	var surfaces_var: Variant = geometry.get("walk_surfaces", [])
	if not surfaces_var is Array:
		return
	for surface: Variant in surfaces_var as Array:
		if not surface is Dictionary:
			continue
		var polygon: PackedVector2Array = _packed_vec2((surface as Dictionary).get("polygon", []))
		if polygon.size() < 3:
			continue
		var bounds := Rect2(polygon[0], Vector2.ZERO)
		for pt: Vector2 in polygon:
			if pt.is_finite():
				bounds = bounds.expand(pt)
		_cached_walk_surfaces.append({"polygon": polygon, "bounds": bounds, "grown": bounds.grow(3.5)})

func _point_on_walk_surface(point: Vector2) -> bool:
	var geometry: Variant = _state.get("layout_geometry")
	if not geometry is Dictionary: return false
	_ensure_walk_surface_cache(geometry as Dictionary)
	for entry: Dictionary in _cached_walk_surfaces:
		if not (entry["grown"] as Rect2).has_point(point):
			continue
		var polygon: PackedVector2Array = entry["polygon"] as PackedVector2Array
		if Geometry2D.is_point_in_polygon(point, polygon): return true
		for off: Vector2 in WALK_SURFACE_OFFSETS:
			if Geometry2D.is_point_in_polygon(point + off, polygon): return true
	return false

static func _rock_variant(foot: Vector2) -> int:
	return posmod(floori(foot.x*.5)+floori(foot.y*.3),4)

func _tidal_rock_center(foot: Vector2) -> Vector2:
	# ResourceFoot guarantees a valid interaction point outside the deck.
	# Decoration padding must not cull a real rock. Keep its small sprite
	# beside the planks without changing the prompt, collision or save.
	var geometry: Variant = _state.get("layout_geometry")
	if not geometry is Dictionary: return foot
	_ensure_walk_surface_cache(geometry)
	for surface: Dictionary in _cached_walk_surfaces:
		var bounds: Rect2 = surface.bounds
		if not bounds.grow(5.0).has_point(foot): continue
		var polygon: PackedVector2Array = surface.polygon
		var nearest := Vector2.INF
		for i: int in range(polygon.size()):
			var edge := Geometry2D.get_closest_point_to_segment(foot, polygon[i-1], polygon[i])
			if foot.distance_squared_to(edge) < foot.distance_squared_to(nearest): nearest = edge
		var outward := foot - nearest
		if outward.length_squared() < 25.0 and not outward.is_zero_approx():
			return nearest + outward.normalized() * 5.0
	return foot

func is_hard_surface(point: Vector2) -> bool:
	if not (is_finite(point.x) and is_finite(point.y)):
		return false
	if _point_on_walk_surface(point):
		return true
	var geometry: Variant = _state.get("layout_geometry")
	if geometry is Dictionary:
		var geom: Dictionary = geometry as Dictionary
		var beach_v: Variant = geom.get("beach_top")
		var dike_v: Variant = geom.get("dike_top")
		var village_v: Variant = geom.get("village_top")
		if (beach_v is float or beach_v is int) and (dike_v is float or dike_v is int) and (village_v is float or village_v is int):
			var sea_edge := maxf(float(beach_v), float(dike_v) - 2.0)
			var toe := minf(float(village_v), float(dike_v) + 8.0)
			if point.y >= sea_edge and point.y <= toe:
				return true
		if _is_coastal_layout():
			# Footfalls use the actual laid stone, including its curves
			# and cut corners. No parallel rectangle list to go out of sync.
			if point.x<0. or point.y<0. or point.x>=640. or point.y>=360.: return false
			var i := floori(point.y/PIXEL)*1280+floori(point.x/PIXEL)
			return (i>>3)<_paved_pixels.size() and (_paved_pixels[i>>3] & (1<<(i&7)))!=0
	elif point.y >= 178.0 and point.y <= 198.0:
		return true
	return false

func _draw_projected_water_and_paths(mask: Dictionary = {}) -> void:
	var geometry_var: Variant = _state.get("layout_geometry")
	var geometry: Dictionary = geometry_var as Dictionary if geometry_var is Dictionary else {}
	var vis_dike: Rect2 = _frame_vis_rect_tight.grow(8.0)
	# The band positions come from Core. Raised surfaces below cover the
	# seawall only where Core projects a real bridge or other walk surface.
	if not is_instance_valid(_shelf) or not _shelf.visible:
		_art.draw_coastal_dike(self, geometry, 640.0, vis_dike)
	for body: Variant in geometry.get("water_bodies", []):
		if not body is Dictionary or int((body as Dictionary).get("kind", -1)) not in [1,2]: continue
		var bdict: Dictionary = body as Dictionary
		var polygon: PackedVector2Array = _packed_vec2(bdict.get("polygon", []))
		if polygon.size() >= 3: _draw_inland_water_above_tide(polygon, int(bdict.get("kind", -1)) == 2, str(bdict.get("id", "")))
	_ensure_walk_surface_cache(geometry)
	for entry: Dictionary in _cached_walk_surfaces:
		_art.draw_coastal_walk_surface(self, entry["polygon"] as PackedVector2Array, vis_dike)
	_art._seawall.draw_culvert_arch_overlay(self, geometry, _season, vis_dike)
	_draw_coastal_access_thresholds(mask)

func _draw_rain_puddles() -> void:
	if _season == 3:
		return
	var weather := str(_state.get("weather", "晴"))
	if not (weather.contains("雨") or weather.contains("风")):
		return
	var vis_rect: Rect2 = _frame_vis_rect_tight.grow(16.0)
	for i: int in range(RAIN_PUDDLES.size()):
		var spec: Vector3 = RAIN_PUDDLES[i]
		var p := _snap_point(Vector2(spec.x, spec.y))
		if not vis_rect.has_point(p):
			continue
		var rx := spec.z
		var ry := rx * 0.45
		draw_rect(Rect2(p - Vector2(rx, ry), Vector2(rx * 2.0, ry * 2.0)), Color(0.28, 0.44, 0.58, 0.36))
		draw_rect(Rect2(p - Vector2(rx * 0.72, ry * 0.65), Vector2(rx * 1.44, ry * 1.30)), Color(0.56, 0.76, 0.88, 0.38))
		draw_rect(Rect2(p - Vector2(rx * 0.45, ry * 0.35), Vector2(rx * 0.65, PIXEL)), Color(0.84, 0.94, 0.98, 0.42))
		var rphase := fposmod(_time * 2.4 + float(i) * 0.37, 1.0)
		var ring_r := 1.0 + rphase * (rx * 0.75)
		var alpha := (1.0 - rphase) * 0.52
		draw_rect(Rect2(_snap_point(p - Vector2(ring_r, ring_r * 0.45)), Vector2(ring_r * 2.0, ring_r * 0.90)), Color(0.84, 0.95, 0.99, alpha), false, PIXEL)

func _draw_outdoors_backdrop(canvas: CanvasItem) -> void:
	if _state.is_empty() or str(_state.get("scene_key", "overworld")) != "overworld":
		return
	var s_idx: int = clampi(_season, 0, 3)
	var meadow_bg := Color(COASTAL_GROUND_PALETTE[s_idx][0])
	var beach_bg := Color(COASTAL_GROUND_PALETTE[s_idx][6])
	var geom_var: Variant = _state.get("layout_geometry")
	var geom: Dictionary = geom_var if geom_var is Dictionary else {}
	var dike_top_y: float = float(geom.get("dike_top", 180.0))
	var vis_tight: Rect2 = _visible_world_rect(0.0)
	var vis_rect: Rect2 = vis_tight.grow(48.0)
	# Seamless horizon & margin extensions outside 0..640 x 0..360 so edge cameras show natural coast, never void.
	canvas.draw_rect(Rect2(-180, -90, 1000, 560), meadow_bg)
	var wl_l: float = _waterline(0.0)
	var wl_r: float = _waterline(640.0)
	var draw_left_ext: bool = vis_rect.position.x < 0.0
	var draw_right_ext: bool = vis_rect.end.x > 640.0
	for side_idx: int in range(2):
		if (side_idx == 0 and not draw_left_ext) or (side_idx == 1 and not draw_right_ext):
			continue
		var ex: float = -180.0 if side_idx == 0 else 640.0
		var ew: float = 180.0
		var ewl: float = wl_l if side_idx == 0 else wl_r
		canvas.draw_rect(Rect2(ex, -90.0, ew, maxf(0.0, ewl - 12.0) + 90.0), SEA_BAND_COLORS[0])
		canvas.draw_rect(Rect2(ex, ewl - 12.0, ew, 8.0), SEA_BAND_COLORS[1])
		canvas.draw_rect(Rect2(ex, ewl - 4.0, ew, 4.0), SEA_BAND_COLORS[2])
		if dike_top_y > ewl:
			canvas.draw_rect(Rect2(ex, ewl, ew, dike_top_y - ewl), beach_bg)
	if _terrain != null:
		canvas.draw_texture_rect(_terrain,Rect2(0,0,640,360),false)
		# Wide framing may reach past the playfield. Reflect the *outer*
		# texel across each join so the road and verge meet at the edge.
		if vis_tight.position.x<0. or vis_tight.end.x>640.:
			for side: int in [-1,1]:
				var edge := 0. if side<0 else 640.
				var source := Rect2(0. if side<0 else 1216.,0.,64.,720.)
				for i: int in 6:
					var x := edge+side*(i+.5)*32.
					if x+16.<vis_tight.position.x or x-16.>vis_tight.end.x: continue
					canvas.draw_texture_rect_region(_terrain,Rect2(x-16.,0.,-32. if i%2==0 else 32.,360.),source)
		if vis_tight.end.y>360.:
			for j: int in 16:
				var strength := 1.-smoothstep(0.,15.,float(j))
				canvas.draw_texture_rect_region(_terrain,Rect2(0.,360.+j*.5,640.,.5),
					Rect2(0.,719.-j,1280.,1.),Color(1.,1.,1.,strength))
	if is_instance_valid(_shelf):
		if _is_coastal_layout() and _sea_raw_count >= 2 and dike_top_y > 0.0:
			if _sea_ys_raw.size()==641:
				_art.draw_coastal_dike(canvas,geom,640.,vis_tight.grow(8.))
			_shelf.estuary(geom,_art)
			_shelf.sync(_sea_ys_raw,dike_top_y,_time,_safe_float(_state.get("minute"),720.0),
					_weather_code(str(_state.get("weather","晴"))),s_idx)
			if _shelf.visible: return
		_shelf.visible = false
	# Continue coastal water bands & surf line seamlessly outside 0..640 matching Art.draw_coastal_water.
	for side_idx: int in range(2):
		if (side_idx == 0 and not draw_left_ext) or (side_idx == 1 and not draw_right_ext):
			continue
		var ex: float = -180.0 if side_idx == 0 else 640.0
		var ew: float = 180.0
		var raw_ewl: float = wl_l if side_idx == 0 else wl_r
		var ewl: float = roundf(maxf(0.0, raw_ewl) * 2.0) * 0.5
		if _art.has_method("coastal_water_bands"):
			var bands: PackedFloat32Array = _art.coastal_water_bands(ewl, 0.0 if ex < 0.0 else 640.0, floorf(_time * 4.0) * 0.25)
			var prev_top: float = -90.0
			for b: int in range(mini(5, bands.size())):
				var b_bot: float = roundf(float(bands[b]) * 2.0) * 0.5
				if b_bot > prev_top:
					var bcol: Color = _art.water_band_color(b) if _art.has_method("water_band_color") else _art.WATER_BAND_COLORS[b]
					canvas.draw_rect(Rect2(ex, prev_top, ew, b_bot - prev_top), bcol)
				prev_top = b_bot
		if ewl > 0.0:
			canvas.draw_rect(Rect2(ex, ewl, ew, 1.5), _art.WATER_WET_INNER)
			canvas.draw_rect(Rect2(ex, ewl + 1.5, ew, 1.0), _art.WATER_WET_OUTER)
			canvas.draw_rect(Rect2(ex, maxf(0.0, ewl - 1.0), ew, 1.0), _art.WATER_FOAM_SOFT)
			canvas.draw_rect(Rect2(ex, maxf(0.0, ewl - 0.5), ew, 0.5), _art.WATER_FOAM_CREST)
	var samples_var: Variant = _state.get("waterline_samples", [])
	var samples: Array = samples_var if samples_var is Array else []
	var vis_coastal: Rect2 = vis_tight.grow(16.0)
	if samples.size() > 1 and _art.has_method("draw_coastal_water"):
		_art.draw_coastal_water(canvas, samples, float(_state.get("waterline", 130.0)), _time, 640.0, vis_coastal)
	else:
		_draw_sea_on(canvas, vis_coastal)

func _draw_outdoors() -> void:
	var geom_var: Variant = _state.get("layout_geometry")
	var geom: Dictionary = geom_var if geom_var is Dictionary else {}
	var dike_top_y: float = float(geom.get("dike_top", 180.0))
	var vis_rect: Rect2 = _frame_vis_rect
	var draw_left_ext: bool = vis_rect.position.x < 0.0
	var draw_right_ext: bool = vis_rect.end.x > 640.0
	var samples_var: Variant = _state.get("waterline_samples", [])
	var samples: Array = samples_var if samples_var is Array else []
	var vis_coastal: Rect2 = _frame_vis_rect_tight.grow(16.0)
	_draw_sea_shimmer()
	_draw_living_coastal_shore(vis_coastal)
	var mask := _coastal_decoration_exclusions()
	if _is_coastal_layout() and _as_bool(mask.get("valid", false)) and samples.size() > 1:
		var flats_excl: Array = mask.get("flats_rects", mask.get("rects", []))
		_art.draw_coastal_flats(self, samples, float(_state.get("waterline",130.0)), int(_state.get("seed",0)), float(geom.get("dike_top",NAN)), 640.0, flats_excl, true, vis_coastal)
		_draw_wrack_line(mask, dike_top_y, vis_coastal)
	if _is_coastal_layout() and _season != 3:
		_draw_coastal_headland_palms(dike_top_y, draw_left_ext, draw_right_ext)
	if _is_coastal_layout():
		_draw_projected_water_and_paths(mask)
		_draw_edge_seawall_extensions(geom)
		_draw_rain_puddles()
		_draw_building_foundations()
		_coast.village(self,vis_rect)
		_courtyards.row(self,geom.get("building_bases",[]),vis_rect)
		_yard_art.paint(self,geom,vis_rect)
	else:
		_draw_dike()
	if _is_coastal_layout():
		var mc_pos: Variant = _optional_place("minecart")
		var mn_pos: Variant = _optional_place("mine")
		if _is_finite_vec2(mc_pos) and _is_finite_vec2(mn_pos):
			var mc: Vector2 = mc_pos
			var mn: Vector2 = mn_pos
			var spur_dir: Vector2 = (mn - mc).normalized()
			var spur_end: Vector2 = mc + spur_dir * 18.0
			var perp := Vector2(-spur_dir.y, spur_dir.x)
			for ti: int in range(5):
				var tp: Vector2 = mc.lerp(spur_end, float(ti) / 4.0)
				draw_line(tp - perp * 3.5, tp + perp * 3.5, Color("6d4227"), 1.0)
			for side: float in [-2.0, 2.0]:
				draw_line(mc + perp * side, spur_end + perp * side, Color("6d7b8c"), 0.75)
	_draw_community_rewards()
	# Core/Bridge landmark coordinates are authoritative; these offsets only
	# align the measured art threshold with that gameplay interaction point.
	var joja_door := _place("joja", Vector2(360,300))
	var bus_stop := _place("bus", Vector2(600,280))
	var shop_front := _objects.size()
	_add_object(_art.building("joja"),joja_door,54.0,40.0,0.5,true)
	if _objects.size() > shop_front: _objects[shop_front].facade = "joja"
	var facade_slot := _objects.size()
	_add_object(_art.travel_bus(),bus_stop + Vector2(0,2.5),100,28,0.5,true)
	if _objects.size()>facade_slot: _objects[facade_slot].facade="bus"
	if _font != null:
		if not _is_coastal_layout():
			_queue_overlay_string(joja_door + Vector2(-6,-16), "潮贸", 5, Color("fff2cb"))
		_queue_overlay_string(bus_stop + Vector2(-4.5,-16), "荒滩车", 5, Color("fff2b4"))
	var previous := _objects.size()
	_add_object(_art.mine_entrance(), _place("mine", Vector2(568, 292)), 46.0, 34.0, 0.5, true)
	if _objects.size()>previous:
		_objects[previous].cutaway = true
		_push_emissive(_objects[previous].feet+Vector2(-5.5,-14.5),8.,Color("ffad46"),.38+.08*sin(_time*2.5))
	if not _is_coastal_layout(): _draw_legacy_pier()
	var has_boat: bool = _as_bool(_state.get("has_boat"))
	if has_boat and not _as_bool(_state.get("in_boat")):
		var boat_pos: Variant = _coastal_moored_boat_position() if _is_coastal_layout() else _place("boat_dock", Vector2(112, 224))
		var bob := Vector2(0, sin(_time * 2.2) * 0.45)
		if _is_finite_vec2(boat_pos):
			var bpos := boat_pos as Vector2
			var wake := _snap_point(bpos + bob + Vector2(0.0, 1.5))
			var spread := sin(_time * 1.4)
			for side: float in [-1.0, 1.0]:
				draw_line(wake + Vector2(side * 4.0, 0.5), wake + Vector2(side * (10.0 + spread), 0.0), Color(0.83, 0.95, 0.96, 0.38), 0.5)
				draw_line(wake + Vector2(side * 3.0, 1.5), wake + Vector2(side * (6.0 - spread), 1.5), Color(0.78, 0.91, 0.94, 0.22), 0.5)
			_add_object(_art.moored_boat(), bpos, 32.0, 26.0, 0.5, true)
	for entry: Array in OUTDOOR_MAIN_BUILDINGS:
		var feet: Vector2 = _place(str(entry[0]), entry[1] as Vector2)
		var count := _objects.size()
		var elevation:=str(entry[0])
		if elevation=="shop" and _state.has("tackle_receiving") and not _state.tackle_receiving:
			elevation="shop_late" if _state.get("tackle_open",false) else "shop_packed"
		_add_object(_art.building(elevation), feet, float(entry[2]), float(entry[3]), float(entry[4]), true)
		if _objects.size() > count: _objects[count].facade = str(entry[0])
	for entry: Array in OUTDOOR_OPT_BUILDINGS:
		var feet: Variant = _optional_place(str(entry[0]))
		if _is_finite_vec2(feet):
			var count := _objects.size()
			_add_object(_art.building(str(entry[0])), feet as Vector2, float(entry[2]), float(entry[3]), float(entry[1]), true)
			if _objects.size() > count: _objects[count].facade = str(entry[0])
	var carpenter: Variant = _coastal_building_base_position("carpenter")
	if _is_finite_vec2(carpenter) and _optional_place("carpenter") == carpenter:
		var workshop_front := _objects.size()
		_add_object(_workshop.picture("front", _season), carpenter, 43.0, 30.0, 0.5, true)
		if _objects.size() > workshop_front: _objects[workshop_front].facade = "carpenter"
	# Draw an identifiable entrance only when Bridge supplies the Core point.
	var greenhouse_door: Variant = _greenhouse_entrance()
	if _is_finite_vec2(greenhouse_door):
		var gh_tex: Texture2D = _art.building("greenhouse")
		if gh_tex != null:
			facade_slot = _objects.size()
			_add_object(gh_tex, greenhouse_door + Vector2(0, 0.5), 48.0, 38.0, 0.5, true)
			if _objects.size()>facade_slot: _objects[facade_slot].facade="greenhouse"
		else:
			var g: Vector2 = _snap_point(greenhouse_door)
			draw_rect(Rect2(g-Vector2(15,20),Vector2(30,20)),Color("8b6342"))
			draw_rect(Rect2(g-Vector2(13,18),Vector2(26,16)),Color("9cd1bd"))
			for x: float in [-8.0,0.0,8.0]: draw_rect(Rect2(g+Vector2(x,-18),Vector2(1,16)),Color("deedcc"))
			draw_rect(Rect2(g-Vector2(3,7),Vector2(6,7)),Color("735239"))
	# A boatyard sprite implies a solid structure. Only show it when Core
	# also supplies the matching building base and authoritative entrance.
	if _is_coastal_layout():
		var boatyard_base: Variant = _coastal_building_base_position("boatyard")
		if _is_finite_vec2(boatyard_base):
			# Weathered flagstone slipway apron & wooden boat-launch skids anchoring the boatyard to the quay.
			var by := _snap_point(boatyard_base)
			draw_rect(Rect2(by + Vector2(-28.0, -5.0), Vector2(56.0, 9.0)), Color("8f8670"))
			draw_rect(Rect2(by + Vector2(-27.0, -4.5), Vector2(54.0, 8.0)), Color("b2a88e"))
			draw_rect(Rect2(by + Vector2(-27.0, -4.5), Vector2(54.0, 0.5)), Color("d5ccb0"))
			for rx: float in [-9.0, 7.5]:
				draw_rect(Rect2(by + Vector2(rx, -9.0), Vector2(1.5, 9.0)), Color("74492d"))
				draw_rect(Rect2(by + Vector2(rx, -9.0), Vector2(0.5, 9.0)), Color("b57b45"))
			var slot := _objects.size()
			_add_object(_art.building("boatyard"), boatyard_base, 70.0, 46.0, 0.5, true)
			if _objects.size() > slot: _objects[slot].facade = "boatyard"
	for key: String in SHELTER_KEYS:
		if _is_coastal_layout():
			var shelter_tex := _art.building(key)
			if shelter_tex != null:
				facade_slot = _objects.size()
				_add_object(shelter_tex, _place(key, Vector2.ZERO), 36.0 if key == "coop" else 44.0, 28.5 if key == "coop" else 33.0, 0.5, true)
				if _objects.size()>facade_slot: _objects[facade_slot].facade=key
				continue
		var building: Dictionary = _art.livestock_building(key)
		var raw_btex: Variant = building.get("texture")
		var texture: Texture2D = raw_btex as Texture2D if raw_btex is Texture2D else null
		if texture != null:
			facade_slot = _objects.size()
			_add_object(texture,_place(key,Vector2.ZERO),texture.get_width()*PIXEL,texture.get_height()*PIXEL,_safe_float(building.get("anchor"),0.5),true)
			if _objects.size()>facade_slot: _objects[facade_slot].facade=key
	if _is_coastal_layout():
		_harbor.pier(self,vis_rect,PIER_LAMP_POSITIONS,_time)
		var basket_tex: Texture2D = _polish_tex("pier_fishing_basket", 0)
		if basket_tex != null:
			var basket_pos := Vector2(115.5, 198.0)
			if vis_rect.has_point(basket_pos):
				_add_object(basket_tex, basket_pos, 10.5, 9.0, 0.5, false)
	_festival.street(self, _state)
	var ship_tex := _art.shipping_bin()
	if ship_tex != null:
		_add_object(ship_tex, _place("shipping", Vector2(20, 248)), 12.0, 11.0, 0.5, false)
	else:
		_furniture(3, _place("shipping", Vector2(20, 248)), 12, 11)
	if int(_state.get("shipping_count", 0)) > 0:
		var sp := _snap_point(_place("shipping", Vector2(20, 248)))
		_queue_overlay_rect(Rect2(sp + Vector2(-2.5, -9.5), Vector2(5.0, 1.5)), Color("e5a94c"))
		_queue_overlay_rect(Rect2(sp + Vector2(-2.0, -9.5), Vector2(4.0, PIXEL)), Color("fff1be"))
		if sin(_time * 3.6) > 0.35:
			var sg := _snap_point(sp + Vector2(2.0, -11.5))
			_queue_overlay_rect(Rect2(sg - Vector2(0.5, 0.0), Vector2(1.5, PIXEL)), Color("fff9d6"))
			_queue_overlay_rect(Rect2(sg - Vector2(0.0, 0.5), Vector2(PIXEL, 1.5)), Color("ffd966"))
	var board_tex := _art.notice_board()
	if board_tex != null:
		_add_object(board_tex, _place("board", Vector2(188, 214)), 22.0, 19.0, 0.5, true)
	else:
		_furniture(11,_place("board",Vector2(188,214)),19,17)
	if _as_bool(_state.get("cart_today",false)):
		_add_object(_art.travel_cart(), _place("cart", Vector2(300, 204)), 44.0, 30.0, 0.5, true)
		var cp := _snap_point(_place("cart", Vector2(300, 204)))
		_queue_overlay_rect(Rect2(cp + Vector2(-13.0, -25.0), Vector2(26.0, PIXEL)), Color("74492d"))
		for bi: int in range(5):
			var tx := cp.x - 12.0 + float(bi) * 6.0
			var sag := 1.0 if (bi == 1 or bi == 3) else 1.5 if bi == 2 else 0.5
			var sway := _snap(sin(_time * 4.5 + float(bi)) * 0.5)
			var bp := _snap_point(Vector2(tx + sway, cp.y - 24.5 + sag))
			_queue_overlay_rect(Rect2(bp + Vector2(-1.0, 0.0), Vector2(2.0, 1.5)), CART_BUNTING_COLORS[bi % 3])
			_queue_overlay_rect(Rect2(bp + Vector2(-0.5, 1.5), Vector2(1.0, 1.0)), CART_BUNTING_COLORS[bi % 3])
	for plant: Dictionary in ([] if _is_coastal_layout() else _plants):
		_add_object(_art.plant(int(plant["id"])),plant["p"],100,32.0 if int(plant["id"])>=3 else (6.0 if int(plant["id"])==2 else 7.0),0.5,int(plant["id"])>=3)
	for i: int in range(0 if _is_coastal_layout() else 19):
		var point: Vector2 = Vector2(18+((i*83+31)%605),118+((i*29+13)%57))
		if point.y >= _waterline(point.x)+2:
			_add_object(_art.plant(1),point,100,8)
	if _is_coastal_layout():
		_draw_coastal_fruit_trees()
		_draw_coastal_flowerbeds(mask)
		_draw_coastal_meadow_clusters(mask)
		_draw_coastal_plant_groups(mask)
	else:
		_draw_yards()
	if _is_coastal_layout(): _draw_coastal_farm_boundary()
	_draw_farm()
	_draw_machines()
	_draw_husbandry_contents()
	var rocks_var: Variant = _state.get("rocks", [])
	if rocks_var is Array:
		for raw_rock: Variant in rocks_var:
			if not raw_rock is Dictionary: continue
			var rock: Dictionary = raw_rock
			var rpos: Variant = rock.get("pos")
			if not _is_finite_vec2(rpos): continue
			var p: Vector2 = _snap_point(rpos as Vector2)
			if not vis_rect.has_point(p): continue
			if not TideNotes.rock_exposed(_state, p): continue
			var center := _snap_point(_tidal_rock_center(rpos as Vector2))
			var near_pier := center != p
			p = center
			var flipped := _as_bool(rock.get("flipped",false))
			var searched := not flipped and _as_bool(rock.get("looted"))
			var form := _rock_variant(rpos)
			var rock_tex := _art.tidal_rock(flipped,form)
			if rock_tex != null:
				# Water at the lip breaks into short ripples and dries to
				# damp sand. Leave the actual contact to the sprite.
				var wet := 1.-smoothstep(4.,24.,p.y-_waterline(p.x))
				var wash := Color("b78659").lerp(Color("5b9fa2"),wet)
				var width := 8. if near_pier else 11.
				draw_rect(Rect2(p-Vector2(width*.5,.5),Vector2(width,1.5)),Color(wash,.33))
				draw_rect(Rect2(p+Vector2(-3.+form,1.),Vector2(3.,.5)),Color(.98,.95,.79,.35+.45*wet))
				var tint := Color("a9bcc0") if searched else Color.WHITE
				_add_object(rock_tex, p + Vector2(0, 1.0), 9.0 if near_pier else 12.0, 9.5, 0.5, false, flipped, 0.88 if flipped else 1.0, tint,0.,Contact.BAKED)
				if flipped and not _framing:
					# Mark a stone left open even after walking away from its prompt.
					var flag := p + Vector2(0, -7.5 if near_pier else -10.0)
					_queue_overlay_rect(Rect2(flag + Vector2(-2.0, -0.5), Vector2(4, 1.5)), Color("633b2b"))
					_queue_overlay_rect(Rect2(flag + Vector2(-1.0, 1.0), Vector2(2, 1)), Color("633b2b"))
					_queue_overlay_rect(Rect2(flag + Vector2(-1.5, 0), Vector2(3, 0.5)), Color("ffd87a"))
					_queue_overlay_rect(Rect2(flag + Vector2(-0.5, 0.5), Vector2(1, 1)), Color("ffd87a"))
			else:
				var base: Color = Color("7f877a") if flipped else Color("9b9a83")
				draw_rect(Rect2(p-Vector2(3,1.5),Vector2(6,2)),Color("62705f"))
				draw_rect(Rect2(p-Vector2(2.5,2.5),Vector2(5,2.5)),base)
				draw_rect(Rect2(p-Vector2(1.5,3),Vector2(3,0.5)),Color("d1c9a1"))
	var bubbles_var: Variant = _state.get("bubbles", [])
	if bubbles_var is Array:
		for raw_bubble: Variant in bubbles_var:
			if not raw_bubble is Dictionary: continue
			var bubble: Dictionary = raw_bubble
			if _as_bool(bubble.get("dug",false)): continue
			var bpos: Variant = bubble.get("pos")
			if not _is_finite_vec2(bpos): continue
			var p: Vector2 = _snap_point(bpos as Vector2)
			if not vis_rect.has_point(p): continue
			if p.y < _waterline(p.x): continue
			# Bubbles lift and dissolve above a fixed siphon in wet sand.
			draw_rect(Rect2(p-Vector2(2.5,.5),Vector2(5,1)),Color(.48,.37,.26,.39))
			draw_rect(Rect2(p-Vector2(1,.5),Vector2(2,1)),Color("527478"))
			for i: int in 3:
				var phase := fposmod(_time*.64+p.x*.31+i/3.,1.)
				var alpha := sin(phase*PI)
				var center := p+Vector2((i-1)*1.5,-.5-phase*3.)
				var size := Vector2.ONE*(1.5 if i==1 else 1.)
				draw_rect(Rect2(center-size*.5,size),Color(.47,.76,.78,alpha*.85))
				draw_rect(Rect2(center-size*.5,Vector2(PIXEL,PIXEL)),Color(.99,.98,.87,alpha))
	var drift_var: Variant = _state.get("drift", [])
	if drift_var is Array:
		for raw_bit: Variant in drift_var:
			if not raw_bit is Dictionary: continue
			var bit: Dictionary = raw_bit
			if _as_bool(bit.get("taken",false)): continue
			var dpos: Variant = bit.get("pos")
			if not _is_finite_vec2(dpos): continue
			var p: Vector2 = dpos as Vector2
			if not vis_rect.has_point(p): continue
			if p.y >= _waterline(p.x):
				var id := int(bit.get("icon",6))
				var variant := posmod(roundi(p.x)+roundi(p.y),4)
				var prop := _art.shore_marks.salvage(id,variant)
				if prop==null:
					_add_object(_art.item(id),p,7,7)
				else:
					var sole := _snap_point(p)
					_pixel_shadow(sole-Vector2(0,.5),3.5,.5,Color(.32,.21,.19,.23))
					draw_texture_rect(prop,Rect2(sole-Vector2(5,6.5),Vector2(10,6.5)),false)
				var light := smoothstep(.35,.98,sin(_time*2.8+p.x*.13))
				if light>0.0 and not _framing:
					var dg := _snap_point(p+Vector2(1.5,-5.0))
					_queue_overlay_rect(Rect2(dg-Vector2(.5,0),Vector2(1.5,PIXEL)),Color(1.,.99,.93,light))
					_queue_overlay_rect(Rect2(dg-Vector2(0,.5),Vector2(PIXEL,1.5)),Color(1.,.94,.65,light))
	var plots_var: Variant = _state.get("plots", [])
	if plots_var is Array:
		for raw_plot: Variant in plots_var:
			if not raw_plot is Dictionary: continue
			var plot: Dictionary = raw_plot
			var ppos: Variant = plot.get("pos")
			if not _is_finite_vec2(ppos): continue
			var p: Vector2 = _snap_point(ppos as Vector2)
			if not vis_rect.has_point(p): continue
			var kind := int(plot.get("kind",0))
			var occupied := _as_bool(plot.get("occupied",false))
			var deep := kind==3 or kind==4
			var height := p.y-_waterline(p.x)
			if deep:
				if not occupied and not _as_bool(_state.get("has_boat")) and not _as_bool(_state.get("in_boat")): continue
			elif height<0.: continue
			var growth := _safe_float(plot.get("growth"),0.)
			var stage := 0 if not occupied else 3 if growth >= .98 else 2 if growth > .45 else 1
			var cut := posmod(floori(p.x/16.)+2*floori(p.y/16.),4)
			var rack_tex := _art.tidal_plot(kind,stage,cut,int(_time*6+p.x+p.y))
			if rack_tex==null: continue
			var dry := 1. if deep else smoothstep(0.,5.,height)
			var ink := 1. if occupied or deep else .87
			# The little pegs and floats have their contact shadows in the
			# cell. Keep their bases on the sand beneath a passerby's feet.
			draw_texture_rect(rack_tex,Rect2(p-Vector2(8,9),Vector2(16,11.5)),false,Color(1.,1.,1.,ink*dry))
			if stage == 3 and not _framing and dry>.0:
				var rg := 0.5 + 0.5 * sin(_time * 3.2 + p.x * 0.15)
				var gp := _snap_point(p + Vector2(0.0, -6.5))
				_queue_overlay_rect(Rect2(gp - Vector2(0.5, 0.0), Vector2(1.5, PIXEL)), Color(0.68, 0.96, 0.88, dry*(0.55 + 0.35 * rg)))
				_queue_overlay_rect(Rect2(gp - Vector2(0.0, 0.5), Vector2(PIXEL, 1.5)), Color(1.0, 0.92, 0.55, dry*(0.45 + 0.35 * rg)))

func _ensure_sea_cache() -> void:
	var levels_var: Variant = _state.get("waterline_samples", [])
	var levels: Array = levels_var if levels_var is Array else []
	var fallback_raw: float = float(_state.get("waterline", 130.0))
	var fallback: float = fallback_raw if is_finite(fallback_raw) else 130.0
	if not _sea_ys.is_empty():
		if levels.size() > 1 and is_same(levels, _sea_cache_levels_ref):
			return
		if levels.size() <= 1 and _sea_cache_levels_ref.is_empty() and fallback == _sea_cache_waterline:
			return
	_sea_cache_levels_ref = levels if levels.size() > 1 else []
	_sea_cache_waterline = fallback
	_sea_ys.resize(641)
	_sea_ys_raw.resize(641)
	var valid_samples := levels.size() > 1
	if valid_samples:
		for s: Variant in levels:
			if not (s is float or s is int) or not is_finite(float(s)):
				valid_samples = false
				break
	_sea_raw_count = levels.size() if valid_samples else 0
	if valid_samples and levels.size() == 641:
		for x: int in range(641):
			var raw_v: float = float(levels[x])
			_sea_ys_raw[x] = raw_v
			_sea_ys[x] = _snap(raw_v)
	elif valid_samples:
		var spacing: float = 640.0 / float(levels.size() - 1)
		for x: int in range(641):
			var index: int = clampi(int(float(x) / spacing), 0, levels.size() - 2)
			var raw_v: float = lerpf(float(levels[index]), float(levels[index + 1]), clampf((float(x) - float(index) * spacing) / spacing, 0.0, 1.0))
			_sea_ys_raw[x] = raw_v
			_sea_ys[x] = _snap(raw_v)
	else:
		var snapped_fb: float = _snap(fallback)
		for x: int in range(641):
			_sea_ys_raw[x] = fallback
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
	var mc_unlocked: bool = rewards.get("minecart_unlocked") is bool and rewards.get("minecart_unlocked") == true
	var q_unlocked: bool = rewards.get("quarry_unlocked") is bool and rewards.get("quarry_unlocked") == true
	var pond_ready: bool = rewards.get("pond_ready") is bool and rewards.get("pond_ready") == true
	var pond_upgraded: bool = rewards.get("pond_upgraded") is bool and rewards.get("pond_upgraded") == true
	var pond_fish_id := int(rewards.get("pond_fish_id", 0)) if rewards.get("pond_fish_id") is int else 0
	var cart: Variant = _optional_place("minecart")
	if cart is Vector2 and is_finite(cart.x) and is_finite(cart.y) and rewards.get("minecart_unlocked") is bool:
		_art.draw_community_minecart(self,_snap_point(cart),rewards.minecart_unlocked)
		if mc_unlocked:
			var lamp := _snap_point((cart as Vector2) + Vector2(-4.0, -5.0))
			lamp.x += _snap(sin(_time * 1.6) * 0.5)
			var pulse := 0.55 + 0.12 * sin(_time * 2.1)
			if _has_add_glow():
				_push_emissive(lamp, 7.5, Color(1.0, 0.72, 0.30), pulse * 0.62)
			else:
				draw_texture_rect(_ensure_glow_tex(), Rect2(lamp - Vector2(4, 4), Vector2(8, 8)), false, Color(1.0, 0.72, 0.32, pulse))
			draw_rect(Rect2(lamp, Vector2.ONE), Color("ffce79"))
	var quarry: Variant = _optional_place("quarry")
	if quarry is Vector2 and is_finite(quarry.x) and is_finite(quarry.y) and rewards.get("quarry_unlocked") is bool:
		_art.draw_community_quarry(self,_snap_point(quarry),rewards.quarry_unlocked)
		if q_unlocked:
			var rock := _snap_point(quarry as Vector2)
			var vein_tex: Texture2D = _polish_tex("quarry_ore_vein", 0)
			if vein_tex != null:
				_add_object(vein_tex, rock + Vector2(12.5, -1.0), 12.0, 10.5, 0.5, false)
			for offset: Vector2 in QUARRY_SPARK_OFFSETS:
				var flash := maxf(0.0, sin(_time * 2.0 + offset.x) * 3.0 - 2.0)
				if flash > 0.0:
					_draw_reward_star(rock + offset, Color(0.84, 0.96, 1.0, flash))
	var pond: Variant = _optional_place("pond")
	if pond is Vector2 and is_finite(pond.x) and is_finite(pond.y) and rewards.get("pond_ready") is bool and rewards.get("pond_fish_id") is int and rewards.get("pond_upgraded") is bool and pond_upgraded == rewards.get("pond_upgraded"):
		_art.draw_community_pond(self,_snap_point(pond),pond_fish_id,pond_ready,pond_upgraded,_time)
		if pond_ready:
			var roe := _snap_point((pond as Vector2) + Vector2(6.,-4.5))
			var glow := .65+.28*sin(_time*2.2)
			if _has_add_glow():
				_push_emissive(roe, 6.5, Color(1.0, 0.90, 0.56), 0.45)
			else:
				_queue_overlay_tex(_ensure_glow_tex(), Rect2(roe - Vector2(4, 4), Vector2(8, 8)), Color(1.0, 0.91, 0.67, 0.48))
			_queue_overlay_rect(Rect2(roe - Vector2(1.25, 0.25), Vector2(2.5, 0.5)), Color(Color("ffda80"),glow))
			_queue_overlay_rect(Rect2(roe - Vector2(0.25, 1.25), Vector2(0.5, 2.5)), Color(Color("ffda80"),glow))

func _draw_reward_star(center: Vector2, tint: Color) -> void:
	draw_rect(Rect2(center - Vector2(1.25, 0.25), Vector2(2.5, 0.5)), tint)
	draw_rect(Rect2(center - Vector2(0.25, 1.25), Vector2(0.5, 2.5)), tint)

func _greenhouse_entrance() -> Variant:
	if not _as_bool(_state.get("has_greenhouse", false)): return null
	return _optional_place("greenhouse")

func _coastal_moored_boat_position() -> Variant:
	if _as_bool(_state.get("in_boat", false)): return null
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
	if not is_same(geometry, _cached_static_excl_geom):
		_cached_static_excl_geom = geometry
		_cached_static_excl_valid = false
		_cached_static_excl_rects = []
		_cached_static_excl_shore = []
		_cached_semi_refs = []
		_cached_full_excl_semi_ver = -1
		var static_areas: Variant = geometry.get("decor_exclusions")
		if static_areas is Array:
			var ok := true
			for area: Variant in static_areas:
				if not area is Rect2 or not area.has_area() or not is_finite(area.position.x) or not is_finite(area.position.y) or not is_finite(area.size.x) or not is_finite(area.size.y):
					ok = false; break
				_cached_static_excl_rects.append(area)
			if ok:
				for key: String in ["roads", "walk_surfaces", "water_bodies"]:
					var rows: Variant = geometry.get(key)
					if not rows is Array: ok = false; break
					for row: Variant in rows:
						if not row is Dictionary: ok = false; break
						var points: Variant = row.get("points" if key == "roads" else "polygon")
						if not points is Array or points.size() < (2 if key == "roads" else 3): ok = false; break
						for point: Variant in points:
							if not point is Vector2 or not is_finite(point.x) or not is_finite(point.y): ok = false; break
						if not ok: break
						if key == "roads":
							var width := float(row.get("width", 0.0))
							if not is_finite(width) or width <= 0: ok = false; break
							for i: int in range(points.size() - 1):
								_cached_static_excl_rects.append(Rect2(points[i], Vector2.ZERO).expand(points[i+1]).grow(width * 0.5 + 8.0))
						else:
							if key == "water_bodies" and int(row.get("kind", -1)) == 0: continue
							var rect := Rect2(points[0], Vector2.ZERO)
							for point: Vector2 in points: rect = rect.expand(point)
							_cached_static_excl_rects.append(rect.grow(8.0))
					if not ok: break
			if ok:
				var sites: Variant = geometry.get("fish_sites")
				if not sites is Array: ok = false
				else:
					for site: Variant in sites:
						if not site is Dictionary: ok = false; break
						for field: String in ["standing", "cast"]:
							var point: Variant = site.get(field)
							if not point is Vector2 or not is_finite(point.x) or not is_finite(point.y): ok = false; break
							var area := Rect2(point - Vector2(16,16), Vector2(32,32))
							_cached_static_excl_rects.append(area)
							_cached_static_excl_shore.append(area)
						if not ok: break
			_cached_static_excl_valid = ok
	if not _cached_static_excl_valid:
		return {"valid":false, "rects":[]}
	var semi_n_keys: int = EXCL_SEMI_KEYS.size()
	var trees_var: Variant = _state.get("fruit_trees", [])
	var semi_same: bool = _cached_semi_refs.size() == semi_n_keys + 1 and is_same(trees_var, _cached_semi_refs[semi_n_keys])
	if semi_same:
		for i: int in range(semi_n_keys):
			if not is_same(_state.get(EXCL_SEMI_KEYS[i]), _cached_semi_refs[i]):
				semi_same = false
				break
	if not semi_same:
		if _cached_semi_refs.size() != semi_n_keys + 1:
			_cached_semi_refs.resize(semi_n_keys + 1)
		for i: int in range(semi_n_keys):
			_cached_semi_refs[i] = _state.get(EXCL_SEMI_KEYS[i])
		_cached_semi_refs[semi_n_keys] = trees_var
		_cached_semi_valid = true
		_cached_semi_rects = _cached_static_excl_rects.duplicate()
		_cached_semi_shore = _cached_static_excl_shore.duplicate()
		for i: int in range(semi_n_keys):
			var entities: Variant = _cached_semi_refs[i]
			if not entities is Array:
				_cached_semi_valid = false
				break
			var is_shore_key: bool = i < 4
			for row: Variant in entities:
				if not row is Dictionary or not _is_finite_vec2((row as Dictionary).get("pos")):
					_cached_semi_valid = false
					break
				var position: Vector2 = (row as Dictionary).pos
				var area := Rect2(position - Vector2(16,16), Vector2(32,32))
				_cached_semi_rects.append(area)
				if is_shore_key:
					_cached_semi_shore.append(area)
			if not _cached_semi_valid:
				break
		if _cached_semi_valid:
			if not trees_var is Array:
				_cached_semi_valid = false
			else:
				for tree: Variant in trees_var:
					if not tree is Dictionary or not _is_finite_vec2((tree as Dictionary).get("pos")):
						_cached_semi_valid = false
						break
					var point: Vector2 = (tree as Dictionary).pos
					_cached_semi_rects.append(Rect2(point - Vector2(12,22), Vector2(24,26)))
		var semi_dike_y: float = float((geometry as Dictionary).get("dike_top", 180.0))
		_cached_semi_flats_rects = []
		if _cached_semi_valid:
			for area_v: Variant in _cached_semi_rects:
				if area_v is Rect2:
					var r: Rect2 = area_v as Rect2
					if r.position.y < semi_dike_y and r.end.y > 0.0:
						_cached_semi_flats_rects.append(r)
		_cached_semi_version += 1
	if not _cached_semi_valid:
		return {"valid":false, "rects":[]}
	# Ground cover is below all actors. A passing foot must not rebuild
	# the grass, seaweed or pool mask. Keep gameplay object clearances.
	if _cached_full_excl_semi_ver != _cached_semi_version:
		_cached_full_excl_semi_ver = _cached_semi_version
		_cached_full_excl_result = {
			"valid":true, "rects":_cached_semi_rects, "semi_rects":_cached_semi_rects,
			"semi_version":_cached_semi_version, "shore_targets":_cached_semi_shore,
			"flats_rects":_cached_semi_flats_rects, "version":_cached_semi_version,
		}
	return _cached_full_excl_result

func _draw_sea() -> void:
	_draw_sea_on(self, _frame_vis_rect_tight.grow(16.0))

func _draw_sea_on(canvas: CanvasItem, vis_rect: Rect2) -> void:
	# Solid palette bands and discrete reflected pixels; no smooth depth gradient.
	_ensure_sea_cache()
	var span_count: int = _sea_spans.size()
	for band: int in range(3):
		var color: Color = SEA_BAND_COLORS[band]
		for i: int in range(0, span_count, 3):
			var sx: float = _sea_spans[i]
			var sw: float = _sea_spans[i + 1]
			if sx + sw < vis_rect.position.x or sx > vis_rect.end.x:
				continue
			var water_y: float = _sea_spans[i + 2]
			var top: float = 0.0 if band == 0 else water_y - (12.0 if band == 1 else 4.0)
			var height: float = maxf(0.0, water_y - 12.0) if band == 0 else (8.0 if band == 1 else 4.0)
			if height > 0.0:
				canvas.draw_rect(Rect2(sx, top, sw, height), color)
	var foam_phase: int = int(_time * 2.0)
	var x0 := maxi(0, int(floorf(vis_rect.position.x / 2.0)) * 2)
	var x1 := mini(640, int(ceilf(vis_rect.end.x)))
	for x: int in range(x0, x1, 2):
		if (x / 2 + foam_phase) % 5 < 3:
			canvas.draw_rect(Rect2(x, _sea_ys[x] - 0.5, 1.5, 0.5), SEA_FOAM_COLOR)
	var sparkle_phase: int = int(_time * 1.5)
	for i: int in range(160):
		var xi: int = (i * 79 + 27) % 635
		if float(xi) + 3.0 < vis_rect.position.x or float(xi) > vis_rect.end.x:
			continue
		var y: float = float((i * 23 + 17) % 175)
		if y >= _sea_ys[xi] - 6.0 or y < vis_rect.position.y or y > vis_rect.end.y:
			continue
		var step: float = float((sparkle_phase + i) % 3) * PIXEL
		var sx: float = float(xi) + step
		canvas.draw_rect(Rect2(sx, y, 2.0, PIXEL), SEA_SPARKLE_COLOR)
		if i % 4 == 0:
			canvas.draw_rect(Rect2(sx + PIXEL, y - PIXEL, PIXEL, PIXEL), SEA_SPARKLE_TOP)

func _draw_living_coastal_shore(vis_coastal: Rect2) -> void:
	_ensure_sea_cache()
	if _sea_ys_raw.size()!=641: return
	var x0: int = clampi(int(floorf(vis_coastal.position.x / 4.0)) * 4, 0, 636)
	var x1: int = clampi(int(ceilf(vis_coastal.end.x)), 0, 640)
	if x1 <= x0:
		return
	var minute: float = float(_state.get("minute", 720.0))
	var weather: String = str(_state.get("weather", "晴"))
	var rainy: bool = _weather_code(weather) >= 2
	var golden_dawn: float = smoothstep(340.0, 375.0, minute) * (1.0 - smoothstep(435.0, 465.0, minute))
	var golden_sunset: float = smoothstep(1015.0, 1050.0, minute) * (1.0 - smoothstep(1125.0, 1160.0, minute))
	var golden: float = 0.0 if rainy else maxf(golden_dawn, golden_sunset)
	# Tide height controls exposure, never the position of a stalk or
	# a reflected fleck. The continuous samples avoid half-cell popping.
	var world_seed := int(_state.get("seed",20261106))
	for k: int in 26:
		var kx := 16.+float(posmod(k*97+world_seed*13,608))
		var ky := 36.+float(posmod(k*29+world_seed,99))
		if not vis_coastal.grow(4.).has_point(Vector2(kx,ky)): continue
		var depth := _sea_ys_raw[int(kx)]-ky
		var a := smoothstep(2.,8.,depth)*(1.-smoothstep(9.,28.,depth))
		if a<=0.: continue
		var sway := sin(_time*1.35+k*1.7+kx*.03)*.52
		draw_rect(Rect2(kx-2.,ky+.5,4.5,1.),Color(.11,.30,.32,.22*a))
		draw_rect(Rect2(kx-1.5+sway,ky-1.,1.5,2.),Color(.14,.38,.34,.24*a))
		draw_rect(Rect2(kx+.5+sway,ky-1.5,1.5,2.),Color(.18,.44,.36,.20*a))
	# The crest spreads and dissolves into a second line of foam.
	var crest := Color("effcf9").lerp(Color("fff5e0"),golden)
	var lace := Color("c7efeb").lerp(Color("f2debd"),golden)
	for x: int in range(x0,x1,4):
		var wy := _sea_ys_raw[x]
		if wy<=2. or wy+4.<vis_coastal.position.y or wy-6.>vis_coastal.end.y: continue
		var wave := sin(_time*1.45+x*.045)
		var y := wy-.5+wave*.9
		var width := 1.5+1.6*smoothstep(-.5,.55,wave)
		var a := smoothstep(-.45,.4,wave)
		draw_rect(Rect2(x,y,width,PIXEL),Color(crest,.7*a))
		draw_rect(Rect2(x+.5,y+PIXEL,width-.5,PIXEL),Color(lace,.42*smoothstep(0.,.7,wave)))
		var wash := sin(_time*1.45-1.35+x*.038)
		var back := wy-2.-wash*1.5
		if wash>0. and back>1.:
			draw_rect(Rect2(x+.5,back,2.5,PIXEL),Color(crest,wash*.44))
	var daylight := smoothstep(335.,390.,minute)*(1.-smoothstep(1115.,1170.,minute))
	if rainy or daylight<=0.: return
	var glint := Color("f2fcff").lerp(Color("ffd680"),golden)
	var soft := Color("c2f2fa").lerp(Color("ffbd5c"),golden)
	for i: int in 48:
		var x := 12+posmod(i*103+19,616)
		var y := 8+posmod(i*37+13,134)
		var point := Vector2(x,y)
		if not vis_coastal.grow(2.).has_point(point): continue
		var lit := daylight*smoothstep(5.,15.,_sea_ys_raw[x]-y)
		if lit<=0.: continue
		var pulse := sin(_time*(2.2+(i%3)*.55)+i*1.9)
		var a := smoothstep(-.25,1.,pulse)*lit
		draw_rect(Rect2(x,y,1.5,PIXEL),Color(soft,.36*a))
		draw_rect(Rect2(x+PIXEL,y,PIXEL,PIXEL),Color(glint,.72*a))
		draw_rect(Rect2(x+PIXEL,y-PIXEL,PIXEL,1.5),Color(glint,.66*smoothstep(.64,1.,pulse)*lit))

# Drift left behind along a few stretches of the last high-water line.
# Anchors stay in world space even as the water advances up the flats.
func _draw_wrack_line(mask: Dictionary, crest: float, bounds: Rect2) -> void:
	if not is_finite(crest) or crest < 40.0: return
	var reserved: Variant = mask.get("flats_rects",mask.get("rects"))
	if not reserved is Array: return
	var seed_value := int(_state.get("seed",0))
	# Little uneven hollows on the open stretch to the east. There is
	# no hollow if a digging spot, salvage or other target would overlap.
	for place: Vector3 in [Vector3(54.,62.,0.),Vector3(365.,37.,1.),
			Vector3(419.,52.,3.),Vector3(538.,49.,2.),Vector3(603.,32.,1.)]:
		var p := Vector2(place.x,crest-place.y)
		var rect := Rect2(p-Vector2(18.,7.5),Vector2(36.,15.))
		if not bounds.intersects(rect) or _art._coastal_blocked(rect,reserved): continue
		var edge := maxf(_waterline(p.x),maxf(_waterline(p.x-17.),_waterline(p.x+17.)))
		var alpha := smoothstep(6.,17.,p.y-edge)*(1.-.45*smoothstep(26.,70.,p.y-edge))
		if alpha>0.:
			draw_texture_rect(_art.shore_marks.hollow(int(place.z)),rect,false,Color(1.,1.,1.,alpha*.72))
	for i: int in range(13):
		var salt := CoastPaint._hash(i,7,seed_value)
		var x := 22.0+i*49.0+float(salt%21)-10.0
		var y := crest-10.5-float((salt/31)%17)-5.0*sin(x*.044)
		var p := _snap_point(Vector2(x,y))
		if not bounds.has_point(p): continue
		var rect := Rect2(p-Vector2(10.5,4),Vector2(21,8))
		var blocked := false
		for area: Variant in reserved:
			if not area is Rect2 or rect.intersects(area):
				blocked = true
				break
		if blocked: continue
		var tide := maxf(_waterline(p.x),maxf(_waterline(p.x-10),_waterline(p.x+10)))
		var strength := smoothstep(3.0,9.0,p.y-tide)
		if strength>0.:
			draw_texture_rect(_art.shore_marks.line_remnant(i+seed_value),rect,false,Color(1.,1.,1.,strength*.84))

func _draw_coastal_headland_palms(dike_top_y: float, draw_left_ext: bool, draw_right_ext: bool) -> void:
	var palm_tex: Texture2D = _polish_tex("island_palm_clump", 0)
	var spots: Array[Vector2] = []
	if draw_left_ext:
		spots.append(Vector2(-18.0, dike_top_y + 18.0))
	if draw_right_ext:
		spots.append(Vector2(656.0, dike_top_y + 18.0))
	for sp: Vector2 in spots:
		if palm_tex != null:
			_add_object(palm_tex, sp, 30.0, 26.0, 0.5, false)
		else:
			var p: Vector2 = _snap_point(sp)
			draw_rect(Rect2(p + Vector2(-1.5, -9.0), Vector2(2.0, 9.0)), Color("7d5133"))
			draw_rect(Rect2(p + Vector2(1.5, -7.0), Vector2(1.5, 7.0)), Color("6d442a"))
			draw_rect(Rect2(p + Vector2(-6.5, -12.0), Vector2(13.0, 3.5)), Color("3d7a42"))
			draw_rect(Rect2(p + Vector2(-4.5, -13.5), Vector2(9.0, 2.0)), Color("6ca84c"))

func _waterline(x: float) -> float:
	_ensure_sea_cache()
	if not is_finite(x):
		return _sea_cache_waterline
	if _sea_raw_count <= 1 or _sea_ys_raw.size() != 641:
		return _sea_cache_waterline
	var cx: float = clampf(x, 0.0, 640.0)
	var idx: int = clampi(int(cx), 0, 639)
	return lerpf(_sea_ys_raw[idx], _sea_ys_raw[idx + 1], cx - float(idx))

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
	if not _as_bool(mask.get("valid", false)): return []
	var check_rects: Array = mask.get("semi_rects", mask.get("rects", []))
	var result: Array = []
	for key: String in ["home", "shop", "saloon"]:
		var anchor: Variant = _optional_place(key)
		if not anchor is Vector2: continue
		for offset: Vector2 in [Vector2(-32, -4), Vector2(32, -4), Vector2(-30, 18), Vector2(30, 18)]:
			var point: Vector2 = anchor + offset
			var footprint := Rect2(point - Vector2(4, 7), Vector2(8, 8))
			if footprint.position.x < 0 or footprint.end.x > 640 or footprint.position.y < 0 or footprint.end.y > 360: continue
			var blocked := false
			for area_v: Variant in check_rects:
				if area_v is Rect2 and (area_v as Rect2).intersects(footprint):
					blocked = true
					break
			if not blocked: result.append(point)
	return result

# The drawing and picking paths share the same texture and half-unit grid.
func _tree_texture(tree: Dictionary) -> Texture2D:
	if tree.stage==3: return _orchard.picture(_season, tree)
	return _orchard.young(_season,int(tree.stage),int(tree.get("index",0)))

func orchard_at(point: Vector2) -> Vector2:
	if not point.is_finite() or not _is_coastal_layout(): return Vector2.INF
	var trees: Variant = _state.get("fruit_trees")
	if not trees is Array: return Vector2.INF
	for row: Variant in trees:
		if not row is Dictionary or not _is_finite_vec2(row.get("pos")): continue
		var stage := int(row.get("stage",-1))
		if stage<0 or stage>=FRUIT_TREE_STAGE_HEIGHTS.size(): continue
		var foot: Vector2 = row.pos
		var delta := point-foot
		if absf(delta.x)>9.5 or delta.y>0.5 or delta.y < -FRUIT_TREE_STAGE_HEIGHTS[stage]-.5: continue
		# Headless input or an immediate click after entering the village
		# can arrive before the next draw. Use the same pixel mask then.
		var tex := _tree_texture(row)
		var size := tex.get_size()*PIXEL
		var origin := _snap_point(_snap_point(foot)-Vector2(size.x*.5,size.y))
		if not _touch._is_ink({"texture":tex,"rect":Rect2(origin,size)},point): continue
		return _touch.tree_visible_at(_objects, point, _snap_point(foot)) if not _objects.is_empty() else foot
	return Vector2.INF

func _draw_coastal_fruit_trees() -> void:
	var trees: Variant = _state.get("fruit_trees", [])
	if not trees is Array: return
	for tree: Variant in trees:
		if not tree is Dictionary or not (tree as Dictionary).get("pos") is Vector2: continue
		var tdict: Dictionary = tree as Dictionary
		var point: Vector2 = tdict["pos"] as Vector2
		if not is_finite(point.x) or not is_finite(point.y): continue
		var stage: int = int(tdict.get("stage", -1))
		if stage < 0 or stage > 3: continue
		var prev_count: int = _objects.size()
		_add_object(_tree_texture(tdict),point,18.,FRUIT_TREE_STAGE_HEIGHTS[stage],.5,stage>=2,false,1.,Color.WHITE,0.,Contact.ROOTS)
		if _objects.size() > prev_count:
			_objects[prev_count]["orchard"] = point
			var fruit_ready: bool = _as_bool(tdict.get("fruit_ready"))
			var sap_ready: bool = _as_bool(tdict.get("sap_ready"))
			var blocked: bool = stage < 3 and _as_bool(tdict.get("blocked"))
			if fruit_ready or sap_ready or blocked:
				_objects[prev_count]["fruit_tree_meta"] = {
					"index": int(tdict.get("index", 0)),
					"fruit_ready": fruit_ready,
					"sap_ready": sap_ready,
					"blocked": blocked,
				}

func _draw_fruit_tree_overlay_for(feet: Vector2, meta: Dictionary, opacity: float) -> void:
	var p := _snap_point(feet)
	var idx := int(meta.get("index",0))
	var blocked := _as_bool(meta.get("blocked"))
	var a := clampf(opacity,0.,1.)
	var pulse := sin(_time*2.8+float(idx)*1.7)
	# Short, staggered highlights. A full bowl still reads when motion is frozen.
	if _as_bool(meta.get("fruit_ready")) and pulse>.60:
		_tree_glint(p+Vector2(4.,-16.), Color(Color("fff6d3"),a*smoothstep(.60,.95,pulse)))
	if _as_bool(meta.get("sap_ready")) and pulse<-.52:
		_tree_glint(p+Vector2(5.,-5.5), Color(Color("ffec96"),a*smoothstep(.52,.95,-pulse)))
	if blocked:
		var cue: Vector2 = p + Vector2(0.0, -9.5)
		var amber := Color(Color("efb350"), (0.68 + 0.16 * pulse) * a)
		draw_rect(Rect2(cue, Vector2(PIXEL, 1.5)), amber)
		draw_rect(Rect2(cue + Vector2(0, 2), Vector2(PIXEL, PIXEL)), amber)

func _tree_glint(at: Vector2, ink: Color) -> void:
	draw_rect(Rect2(at-Vector2(1,0),Vector2(2.5,PIXEL)),ink)
	draw_rect(Rect2(at-Vector2(0,1),Vector2(PIXEL,2.5)),ink)

func _ensure_coastal_decor_visibility_cache(mask: Dictionary) -> void:
	var semi_ver: int = int(mask.get("semi_version", -1))
	var trees_var: Variant = _state.get("fruit_trees", [])
	var machines_var: Variant = _state.get("machines", [])
	var sites_var: Variant = _state.get("machine_sites", [])
	if _cached_decor_semi_ver == semi_ver and _cached_decor_seed == _terrain_seed and _cached_decor_season == _season and is_same(trees_var, _cached_decor_trees_ref) and is_same(machines_var, _cached_decor_machines_ref) and is_same(sites_var, _cached_decor_sites_ref):
		return
	_cached_decor_semi_ver = semi_ver
	_cached_decor_seed = _terrain_seed
	_cached_decor_season = _season
	_cached_decor_trees_ref = trees_var
	_cached_decor_machines_ref = machines_var
	_cached_decor_sites_ref = sites_var
	var entity_occ: Array[Rect2] = []
	# The painted ground mask already checked the exact path footprint.
	# The wide route bounds used for travel would cull every window box.
	# Recheck only player-owned objects that can change after baking.
	for rows_var: Variant in [trees_var, machines_var, sites_var]:
		if not rows_var is Array:
			continue
		for row_var: Variant in rows_var:
			if row_var is Dictionary and _is_finite_vec2((row_var as Dictionary).get("pos")):
				var point: Vector2 = (row_var as Dictionary).pos
				entity_occ.append(Rect2(point - Vector2(8, 13), Vector2(16, 16)))
	_cached_visible_trees = []
	for tree: Dictionary in _coastal_trees:
		var fp: Rect2 = tree.footprint
		var blocked := false
		for area: Rect2 in entity_occ:
			if area.intersects(fp):
				blocked = true
				break
		if not blocked:
			_cached_visible_trees.append(tree)
	_cached_visible_lamps = []
	for lp: Vector2 in _coastal_lamps:
		var lfp := Rect2(lp - Vector2(4, 6), Vector2(8, 8))
		var blocked := false
		for area: Rect2 in entity_occ:
			if area.intersects(lfp):
				blocked = true
				break
		if not blocked:
			_cached_visible_lamps.append(lp)
	_cached_visible_road_props = []
	for rp: Dictionary in _coastal_road_props:
		var fp: Rect2 = rp.footprint
		var blocked := false
		for area: Rect2 in entity_occ:
			if area.intersects(fp):
				blocked = true
				break
		if not blocked:
			_cached_visible_road_props.append(rp)
	_cached_visible_plants = []
	for plant: Dictionary in _coastal_plant_groups:
		var fp: Rect2 = plant.footprint
		var blocked := false
		for area: Rect2 in entity_occ:
			if area.intersects(fp):
				blocked = true
				break
		if not blocked:
			_cached_visible_plants.append(plant)
	_cached_visible_yards = []
	for point: Vector2 in _coastal_yard_candidates(mask):
		var near_group := false
		for plant: Dictionary in _coastal_plant_groups:
			if point.distance_squared_to(plant.pos) < 64.0:
				near_group = true
				break
		if not near_group:
			_cached_visible_yards.append(point)
	_cached_visible_flowerbeds = []
	for bed: Dictionary in _coastal_flowerbeds:
		var fp: Rect2 = bed.footprint
		var blocked := false
		for area: Rect2 in entity_occ:
			if area.intersects(fp):
				blocked = true
				break
		if not blocked:
			_cached_visible_flowerbeds.append(bed)
	_cached_visible_meadow = []
	for cl: Dictionary in _coastal_meadow_clusters:
		var fp: Rect2 = cl.footprint
		var blocked := false
		for area: Rect2 in entity_occ:
			if area.intersects(fp):
				blocked = true
				break
		if not blocked:
			_cached_visible_meadow.append(cl)

# Late flower heads can otherwise hide a whole duck. Keep the same plant,
# shadow and foot pixel while sorting low foliage behind the grazing animal.
func _clear_meadow_sightline(added: int) -> void:
	if _objects.size() <= added: return
	var herd: Variant = _state.get("husbandry")
	if not herd is Dictionary or not herd.get("animals") is Array: return
	var plant: Dictionary = _objects[added]
	var feet: Vector2 = plant.feet
	var depth := feet.y
	for animal: Variant in herd.animals:
		if not animal is Dictionary or not _is_finite_vec2(animal.get("pos")): continue
		var pos: Vector2 = _herd_stage.feet(animal)
		var animal_bounds := _herd_stage.body(animal) if _through_lens else Rect2(pos - Vector2(6.,10.),Vector2(12.,10.))
		if pos.y <= depth and plant.rect.intersects(animal_bounds):
			depth = pos.y - .5
	if depth < feet.y: plant.meadow_depth = Vector2(feet.x,depth)

func _draw_coastal_plant_groups(mask: Dictionary) -> void:
	_ensure_coastal_decor_visibility_cache(mask)
	var vis_rect: Rect2 = _frame_vis_rect
	for tree: Dictionary in _cached_visible_trees:
		var tpos: Vector2 = tree["pos"] as Vector2
		if vis_rect.has_point(tpos):
			_coast.coastal_tree(self,tpos,float(tree.get("height",38.)),int(tree.get("id",4)))
	var lamp_tex := _art.lamp_post()
	for lp: Vector2 in _cached_visible_lamps:
		if vis_rect.has_point(lp): _add_object(lamp_tex, lp, 11.0, 16.5, 0.5, false)
	for rp: Dictionary in _cached_visible_road_props:
		var raw_rp_pos: Variant = rp.get("pos")
		if not _is_finite_vec2(raw_rp_pos):
			continue
		var rp_pos: Vector2 = raw_rp_pos as Vector2
		if not vis_rect.has_point(rp_pos):
			continue
		var kind: String = str(rp.get("kind", ""))
		var rtex: Texture2D = null
		var rw: float = 10.0
		var rh: float = 10.0
		match kind:
			"signpost":
				rtex = _art.road_signpost(str(rp.get("lane","")))
				rw = 10.5
				rh = 12.0
			"bollard":
				rtex = _art.mooring_bollard()
				rw = 7.5
				rh = 7.5
			"bench":
				rtex = _art.road_bench()
				rw = 13.0
				rh = 8.5
			"planter":
				rtex = _art.road_planter()
				rw = 8.0
				rh = 8.0
		if rtex != null:
			var at := _objects.size()
			_add_object(rtex, rp_pos, rw, rh, 0.5, false)
			if _objects.size()>at and kind=="signpost": _objects[at].lane=rp.lane
	for plant: Dictionary in _cached_visible_plants:
		var ppos: Vector2 = plant["pos"] as Vector2
		if vis_rect.has_point(ppos):
			var tex: Texture2D = _art.flower_bush() if _as_bool(plant.get("prop", false)) else _art.plant(int(plant.get("id", 0)))
			var added := _objects.size()
			_add_object(tex, ppos, 14.0, float(plant.get("height", 6.0)), 0.5, false, false, 1.0, Color.WHITE)
			_clear_meadow_sightline(added)
	for point: Vector2 in _cached_visible_yards:
		if vis_rect.has_point(point):
			var added := _objects.size()
			_add_object(_art.plant(0), point, 10.0, 6.0, 0.5, false, false, 1.0, Color.WHITE)
			_clear_meadow_sightline(added)

func _flowerbed_blooms() -> Array:
	return FLOWERBED_BLOOMS[clampi(_season, 0, 3)]

func _draw_coastal_flowerbeds(mask: Dictionary) -> void:
	if _coastal_flowerbeds.is_empty():
		return
	_ensure_coastal_decor_visibility_cache(mask)
	var vis_rect: Rect2 = _frame_vis_rect_tight.grow(32.0)
	var blooms: Array = _flowerbed_blooms()
	for bed: Dictionary in _cached_visible_flowerbeds:
		if not vis_rect.has_point(bed.pos): continue
		var tex:=_yard_art.flower_box(bed,_season,blooms)
		var size:=tex.get_size()*.5
		_add_object(tex,bed.pos+Vector2(0.,bed.size.y*.5),size.x,size.y)

func _draw_edge_seawall_extensions(geom: Dictionary) -> void:
	if not geom.has("beach_top") or not geom.has("dike_top") or not geom.has("village_top"):
		return
	var b_v: Variant = geom.get("beach_top")
	var c_v: Variant = geom.get("dike_top")
	var v_v: Variant = geom.get("village_top")
	if not (b_v is float or b_v is int) or not (c_v is float or c_v is int) or not (v_v is float or v_v is int):
		return
	var beach := float(b_v)
	var crest := float(c_v)
	var village := float(v_v)
	if not is_finite(beach) or not is_finite(crest) or not is_finite(village) or beach >= crest or crest >= village:
		return
	var vis_rect: Rect2 = _frame_vis_rect_tight.grow(16.0)
	var sea_edge := maxf(beach, crest - 2.0)
	var toe := minf(village, crest + 8.0)
	if toe <= sea_edge or vis_rect.end.y < sea_edge - 2.0 or vis_rect.position.y > toe + 3.0:
		return
	for seg: Array in SEAWALL_EXT_SEGS:
		var ex := float(seg[0])
		var ew := float(seg[1])
		if ex + ew <= vis_rect.position.x or ex >= vis_rect.end.x:
			continue
		_art._seawall.draw_seawall_band(self, ex, ew, sea_edge, crest, toe, _season)

func _draw_building_foundations() -> void:
	var vis_rect: Rect2 = _frame_vis_rect
	var tuft_dark: Color = Color("9bb3c4") if _season == 3 else Color("846934") if _season == 2 else Color("427433")
	var tuft_hi: Color = Color("dce9f2") if _season == 3 else Color("caa554") if _season == 2 else Color("77b052")
	for spec: Array in FOUNDATION_SPECS:
		var key: String = str(spec[0])
		if key == "greenhouse" and not _as_bool(_state.get("has_greenhouse", false)):
			continue
		var anchor: Variant = _optional_place(key)
		if not _is_finite_vec2(anchor):
			continue
		var p := _snap_point(anchor as Vector2)
		if key=="shop": p.x-=14.5
		if not vis_rect.has_point(p):
			continue
		var w := float(spec[1])
		var hw := w * 0.5
		# Grounded shadow apron + subtle recessed masonry sill + grassy corner tufts.
		draw_rect(Rect2(_snap_point(p + Vector2(-hw * 0.94, -0.5)), Vector2(w * 0.94, 2.5)), Color(0.14, 0.22, 0.10, 0.22))
		draw_rect(Rect2(_snap_point(p + Vector2(-hw * 0.88, -1.5)), Vector2(w * 0.88, 1.5)), Color(0.50, 0.45, 0.36, 0.45))
		for side: float in [-1.0, 1.0]:
			var tx := p.x + side * (hw * 0.86)
			draw_rect(Rect2(_snap_point(Vector2(tx - 1.0, p.y)), Vector2(2.0, 0.5)), tuft_dark)
			draw_rect(Rect2(_snap_point(Vector2(tx - 0.5, p.y - 0.5)), Vector2(1.0, 0.5)), tuft_hi)

func _draw_coastal_meadow_clusters(mask: Dictionary) -> void:
	if _coastal_meadow_clusters.is_empty():
		return
	_ensure_coastal_decor_visibility_cache(mask)
	var vis_rect: Rect2 = _frame_vis_rect_tight.grow(24.0)
	var blooms: Array = _flowerbed_blooms()
	var grass_d: Color = Color("9bb3c4") if _season == 3 else Color("846934") if _season == 2 else Color("427433")
	var grass_h: Color = Color("dce9f2") if _season == 3 else Color("caa554") if _season == 2 else Color("7eb44d")
	for cl: Dictionary in _cached_visible_meadow:
		var p: Vector2 = _snap_point(cl.pos)
		if not vis_rect.has_point(p):
			continue
		var v := int(cl.get("variant", 0))
		# Tiny mossy coastal stone + soft clover & flower sprigs
		draw_rect(Rect2(p + Vector2(-2.5, 0.5), Vector2(5.0, 1.0)), Color(0.14, 0.22, 0.10, 0.20))
		draw_rect(Rect2(p + Vector2(-2.0, -0.5), Vector2(2.5, 1.5)), Color("8b826d"))
		draw_rect(Rect2(p + Vector2(-1.5, -1.0), Vector2(2.0, 1.0)), Color("cfc098"))
		draw_rect(Rect2(p + Vector2(0.0, 0.0), Vector2(2.0, 1.0)), grass_d)
		draw_rect(Rect2(p + Vector2(0.5, -1.0), Vector2(1.5, 1.0)), grass_h)
		var bc: Color = blooms[posmod(v, blooms.size())]
		draw_rect(Rect2(p + Vector2(1.0, -1.5), Vector2(1.0, 1.0)), _petal_light(p,bc))
		if v == 0:
			draw_rect(Rect2(p + Vector2(-1.5, -1.5), Vector2(1.0, 0.5)), blooms[posmod(v + 2, blooms.size())])

# Corner markers come from the centers of the actual farming cells.
func _coastal_farm_corners() -> Array[Vector2]:
	var tiles: Variant = _state.get("farm")
	if is_same(tiles, _cached_farm_tiles_ref):
		return _cached_farm_corners
	_cached_farm_tiles_ref = tiles
	_cached_farm_geom_ref = null
	var points: Array[Vector2] = []
	if not tiles is Array or (tiles as Array).size() < 2:
		_cached_farm_corners = points
		return points
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for tile: Variant in tiles as Array:
		if not tile is Dictionary or not (tile as Dictionary).get("pos") is Vector2:
			_cached_farm_corners = []
			return _cached_farm_corners
		var p: Vector2 = (tile as Dictionary).pos
		if not is_finite(p.x) or not is_finite(p.y):
			_cached_farm_corners = []
			return _cached_farm_corners
		low.x = minf(low.x, p.x); low.y = minf(low.y, p.y)
		high.x = maxf(high.x, p.x); high.y = maxf(high.y, p.y)
	if low.x >= high.x or low.y >= high.y:
		_cached_farm_corners = []
		return _cached_farm_corners
	# Three units from each corner cell centre remains within the 8-unit cell.
	points.assign([low + Vector2(-3, -3), Vector2(high.x + 3, low.y - 3), Vector2(low.x - 3, high.y + 3), high + Vector2(3, 3)])
	_cached_farm_corners = points
	return _cached_farm_corners

func _coastal_farm_boundary() -> Array[PackedVector2Array]:
	var corners := _coastal_farm_corners()
	var raw_geometry: Variant = _state.get("layout_geometry", {})
	if is_same(raw_geometry, _cached_farm_geom_ref):
		return _cached_farm_edges
	_cached_farm_geom_ref = raw_geometry
	var edges: Array[PackedVector2Array] = []
	if corners.size() != 4 or not (raw_geometry is Dictionary):
		_cached_farm_edges = edges
		return edges
	var northwest := corners[0]
	var northeast := corners[1]
	var southwest := corners[2]
	var southeast := corners[3]
	var geometry: Dictionary = raw_geometry as Dictionary
	var gate: Variant
	var best := pow(float(geometry.get("cell_size",8.0))*0.75,2.0)
	var raw_roads: Variant = geometry.get("roads", [])
	if raw_roads is Array:
		for raw_row: Variant in raw_roads as Array:
			if not (raw_row is Dictionary): continue
			var row: Dictionary = raw_row as Dictionary
			if row.get("id") != "farm_gate_link": continue
			var raw_points: Variant = row.get("points", [])
			if not (raw_points is Array): break
			var points := PackedVector2Array(raw_points as Array)
			if points.size() < 2: break
			for at: Vector2 in [points[0],points[-1]]:
				if not at.is_finite(): continue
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
	_cached_farm_edges = edges
	return _cached_farm_edges

var _fence_image: Texture2D
var _fence_key := -1

func _draw_coastal_farm_boundary() -> void:
	var corners := _coastal_farm_corners()
	if corners.size()!=4: return
	var edges := _coastal_farm_boundary()
	if edges.is_empty(): return
	var area := Rect2(corners[0]-Vector2(7,12),corners[3]-corners[0]+Vector2(14,19))
	if not area.intersects(_frame_vis_rect_tight): return
	var stamp := hash([edges,_season])
	if stamp!=_fence_key or _fence_image==null:
		if area.size.x>640. or area.size.y>360.: return
		var maker := preload("res://VillageProps.gd").new()
		maker.season = _season
		_fence_image = ImageTexture.create_from_image(maker.boundary(edges,area))
		_fence_key = stamp
	draw_texture_rect(_fence_image,area,false)

func _farm_view_data() -> Dictionary:
	var raw_focus: Variant = _state.get("farm_focus")
	var focused: Dictionary = raw_focus if raw_focus is Dictionary else {}
	var greenhouse := str(_state.get("scene_key", "")) == "greenhouse"
	var domain := str(focused.get("domain", ""))
	if (greenhouse and domain != "greenhouse") or (not greenhouse and domain not in ["", "outdoor"]): focused = {}
	var raw_tiles: Variant = _state.get("greenhouse_farm") if greenhouse else _state.get("farm")
	var tiles: Array = raw_tiles if raw_tiles is Array else []
	return {"tiles":tiles, "focus":focused, "greenhouse":greenhouse}

func _get_farm_soil_tex(wet: bool, greenhouse: bool) -> Texture2D:
	var key: int = (2 if greenhouse else 0) | (1 if wet else 0)
	if _farm_soil_tex_cache.has(key):
		return _farm_soil_tex_cache[key] as Texture2D
	var w_px: int = 14 if greenhouse else 16
	var h_px: int = 12 if greenhouse else 14
	var img: Image = Image.create(w_px, h_px, false, Image.FORMAT_RGBA8)
	img.fill(FARM_SOIL_BORDER)
	var soil_col: Color = FARM_SOIL_WET if wet else FARM_SOIL_DRY
	var furrow_col: Color = FARM_FURROW_WET if wet else FARM_FURROW_DRY
	img.fill_rect(Rect2i(1, 1, w_px - 2, h_px - 2), soil_col)
	var cx: int = w_px / 2
	var cy: int = h_px / 2
	for dy_px: int in [-4, 0, 4]:
		img.fill_rect(Rect2i(cx - 6, cy + dy_px, 12, 1), furrow_col)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_farm_soil_tex_cache[key] = tex
	return tex

func _draw_farm() -> void:
	var farm_view := _farm_view_data()
	var focused: Dictionary = farm_view.focus
	var greenhouse: bool = _as_bool(farm_view.get("greenhouse"))
	var tiles: Array = farm_view.tiles
	var vis_rect: Rect2 = _frame_vis_rect_tight.grow(32.0)
	var farm_minute: float = float(_state.get("minute", 720.0))
	var early_dew: bool = not greenhouse and farm_minute >= 300.0 and farm_minute <= 540.0
	for raw_tile: Variant in tiles:
		if not raw_tile is Dictionary: continue
		var tile: Dictionary = raw_tile
		var idx := int(tile.get("index", 0))
		var raw_pos: Variant = tile.get("pos")
		if not _is_finite_vec2(raw_pos): continue
		var p := _snap_point(raw_pos as Vector2)
		if not greenhouse and not vis_rect.has_point(p): continue
		var wet: bool = _as_bool(tile.get("watered"))
		var is_tilled: bool = _as_bool(tile.get("tilled")) or int(tile.get("crop", 0)) > 0
		if greenhouse and not is_tilled:
			# Leave half a world unit on each side so the adjacent 8-unit
			# cells remain individually legible without inventing new geometry.
			draw_rect(Rect2(p - Vector2(3.5, 3), Vector2(7, 6)), Color("865d38"))
			draw_rect(Rect2(p - Vector2(3, 2.5), Vector2(6, 5)), Color("b48b59"))
		if is_tilled:
			var outer: Rect2 = Rect2(p - Vector2(3.5, 3), Vector2(7, 6)) if greenhouse else Rect2(p - Vector2(4, 3.5), Vector2(8, 7))
			draw_texture_rect(_get_farm_soil_tex(wet, greenhouse), outer, false)
			if wet:
				var sheen := 0.5 + 0.5 * sin(_time * 2.4 + float(idx) * 1.3)
				draw_rect(Rect2(p + Vector2(-1.5, 0.0), Vector2(1.5, PIXEL)), Color(0.76, 0.89, 0.90, 0.16 + sheen * 0.22))
				draw_rect(Rect2(p + Vector2(2, -2), Vector2(PIXEL, PIXEL)), FARM_WET_DROP)
			if _as_bool(tile.get("fertilized")):
				for offset: Vector2 in FARM_FERT_OFFSETS:
					draw_rect(Rect2(p + offset, Vector2(PIXEL, PIXEL)), FARM_FERT_SPECK)
			var crop_id := int(tile.get("crop",0))
			if crop_id>0:
				var ratio := float(tile.get("stage",0))/maxf(1,float(tile.get("need",1)))
				if _as_bool(tile.get("ready")):
					var halo_a := 0.15 + 0.09 * sin(_time * 3.0 + float(idx))
					var halo_col := Color(1.0, 0.87, 0.44, halo_a)
					draw_rect(Rect2(p + Vector2(-3.0, -1.0), Vector2(6.0, 2.5)), halo_col)
					draw_rect(Rect2(p + Vector2(-2.0, -1.5), Vector2(4.0, 3.5)), halo_col)
					var giant: bool = _as_bool(tile.get("giant"))
					var native_height := 28 if giant else 14
					_add_object(_art.crop(crop_id,native_height),p+Vector2(0.0, 1.0),100,float(native_height)*PIXEL)
					var glint := sin(_time * 3.6 + float(tile.get("index", 0)) * 1.9)
					if glint > 0.42:
						var gp := _snap_point(p + Vector2(-2.5 + float(int(tile.get("index", 0)) % 3) * 2.0, -7.5 - glint * 1.5))
						_queue_overlay_rect(Rect2(gp - Vector2(0.5, 0), Vector2(1.5, 0.5)), Color("fff6c7"))
						_queue_overlay_rect(Rect2(gp - Vector2(0, 0.5), Vector2(0.5, 1.5)), Color("ffd966"))
				elif ratio>=0.65:
					_add_object(_art.crop(crop_id,10),p+Vector2(0, 1.0),100,5)
				else:
					var height := 1.5+floorf(ratio*4)*PIXEL
					draw_rect(Rect2(p-Vector2(PIXEL,height),Vector2(PIXEL,height)),FARM_STEM)
					draw_rect(Rect2(p-Vector2(1.5,height),Vector2(1.5,PIXEL)),FARM_LEAF_A)
					draw_rect(Rect2(p+Vector2(0,-height-PIXEL),Vector2(1.5,PIXEL)),FARM_LEAF_B)
				# Early-morning dewdrop sparkles on freshly watered outdoor crops.
				if early_dew and wet:
					var dew_twinkle: float = sin(_time * 3.4 + float(idx) * 2.3 + p.x * 0.17)
					if dew_twinkle > 0.38:
						var dp_off: Vector2 = Vector2(-1.5 + float(idx % 3) * 1.5, -4.0 - float(idx % 2) * 1.5)
						var dew_p: Vector2 = _snap_point(p + dp_off)
						var dew_a: float = clampf((dew_twinkle - 0.38) * 1.4, 0.25, 0.88)
						_queue_overlay_rect(Rect2(dew_p, Vector2(PIXEL, PIXEL)), Color(0.95, 1.0, 1.0, dew_a))
						if dew_twinkle > 0.72:
							_queue_overlay_rect(Rect2(dew_p + Vector2(-PIXEL, 0.0), Vector2(1.5, PIXEL)), Color(0.76, 0.96, 1.0, dew_a * 0.65))
							_queue_overlay_rect(Rect2(dew_p + Vector2(0.0, -PIXEL), Vector2(PIXEL, 1.5)), Color(0.76, 0.96, 1.0, dew_a * 0.65))
		var tier := int(tile.get("sprinkler_tier", 0))
		if tier > 0:
			_add_object(_art.farm_prop(2+tier,12),p,100,6)
			var m_time := float(_state.get("minute", 720.0))
			if wet or (m_time >= 300.0 and m_time < 480.0):
				var drops := 2 + mini(tier, 3)
				var center := p + Vector2(0.0, -1.5)
				for i: int in range(drops):
					var angle := _time * 2.2 + float(idx) + TAU * float(i) / float(drops)
					var drop := _snap_point(center + Vector2(cos(angle) * 5.0, sin(angle) * 3.0))
					_queue_overlay_rect(Rect2(drop, Vector2(PIXEL, PIXEL)), Color(0.76, 0.94, 0.98, 0.72 + 0.2 * sin(angle)))
		if not focused.is_empty() and int(focused.get("index",-1))==int(tile.get("index",-2)):
			# Only the current reachable cell is outlined; uncultivated land keeps
			# its natural ground rather than becoming a permanent checkerboard.
			for corner: Vector2 in FARM_FOCUS_CORNERS:
				_queue_overlay_rect(Rect2(p+corner,Vector2(1,1)),FOCUS_CORNER)
	if not greenhouse and _as_bool(_state.get("scarecrow")):
		var scare_base: Vector2 = _place("scarecrow", Vector2(20, 268))
		if _is_finite_vec2(scare_base):
			var scare_pos: Vector2 = scare_base
			var scare_tex := _art.scarecrow()
			_add_object(scare_tex, scare_pos, 18.0, 18.5)
			var s_min: float = _safe_float(_state.get("minute"), 720.0)
			if s_min >= 1040.0 or s_min < 360.0:
				var lantern_off: Vector2 = Vector2(5.0,-7.5)
				var lpos: Vector2 = _snap_point(scare_pos + lantern_off)
				var s_alpha: float = 0.35 + 0.08 * sin(_time * 2.7)
				if _has_add_glow():
					_push_emissive(lpos, 9.0, Color(1.0, 0.76, 0.32), s_alpha * 1.15)
				else:
					_queue_overlay_tex(_ensure_glow_tex(), Rect2(lpos - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(1.0, 0.78, 0.34, s_alpha))
				_queue_overlay_rect(Rect2(lpos, Vector2(PIXEL, PIXEL)), Color("ffe382"))

func _draw_machines() -> void:
	var vis_rect: Rect2 = _frame_vis_rect_tight.grow(32.0)
	var sites_var: Variant = _state.get("machine_sites", [])
	if sites_var is Array:
		for raw_site: Variant in sites_var:
			if not raw_site is Dictionary:
				continue
			var site: Dictionary = raw_site
			if _as_bool(site.get("occupied")):
				continue
			var raw_pos: Variant = site.get("pos")
			if not _is_finite_vec2(raw_pos):
				continue
			var position: Vector2 = _snap_point(raw_pos as Vector2)
			if not vis_rect.has_point(position):
				continue
			var have_kit: bool = _as_bool(site.get("have_kit"))
			if have_kit:
				_add_object(_art.machine(int(site.get("kind",0)),28),position,100,14,0.5,false,false,0.45)
				# Paint the four corners and a stationary glint. The machine
				# stays at the same footing before and after placement.
				var pulse := .5+.5*sin(_time*2.1+position.x*.36)
				var ink := Color(1.,.88,.55,.52+.20*pulse)
				for corner: Vector2 in [Vector2(-5.,-3.),Vector2(5.,-3.),Vector2(-5.,2.),Vector2(5.,2.)]:
					var point := position+corner
					draw_rect(Rect2(point-Vector2(1.5 if corner.x>0. else 0.,0.),Vector2(2.,PIXEL)),ink)
					draw_rect(Rect2(point-Vector2(0.,1. if corner.y>0. else 0.),Vector2(PIXEL,1.5)),ink)
				var at := position-Vector2(.5,15.5)
				_queue_overlay_rect(Rect2(at-Vector2(0.,1.),Vector2(PIXEL,2.5)),ink)
				_queue_overlay_rect(Rect2(at-Vector2(1.,0.),Vector2(2.5,PIXEL)),ink)
			else:
				var kind := int(site.get("kind",-1))
				var at := _objects.size()
				_add_object(_art.machine_plan(kind),position,13.,8.)
				if _objects.size()>at: _objects[at].plan=kind
	var machines_var: Variant = _state.get("machines", [])
	if machines_var is Array:
		for raw_machine: Variant in machines_var:
			if not raw_machine is Dictionary:
				continue
			var machine: Dictionary = raw_machine
			var raw_pos: Variant = machine.get("pos")
			if not _is_finite_vec2(raw_pos):
				continue
			var p: Vector2 = raw_pos as Vector2
			if not vis_rect.has_point(p):
				continue
			var is_ready: bool = _as_bool(machine.get("ready"))
			var is_working: bool = not is_ready and int(machine.get("output", 0)) > 0
			if is_working:
				var wphase := sin(_time * 6.4 + p.x * 0.3)
				_add_object(_art.machine(int(machine.get("kind", 0)), 28), p, 100, 14, 0.5, true)
				var wt := fposmod(_time * 0.7 + p.x * 0.17, 1.0)
				var wp := _snap_point(p + Vector2(sin(_time * 2.5 + p.x) * 1.2, -13.0 - wt * 4.5))
				_queue_overlay_rect(Rect2(wp, Vector2(1.0, 1.0)), Color(0.98, 0.94, 0.80, (1.0 - wt) * 0.50))
				var wt2 := fposmod(_time * 0.7 + p.x * 0.17 + 0.5, 1.0)
				var wp2 := _snap_point(p + Vector2(-sin(_time * 2.5 + p.x) * 1.1, -13.0 - wt2 * 4.5))
				_queue_overlay_rect(Rect2(wp2, Vector2(1.0, 1.0)), Color(0.98, 0.94, 0.80, (1.0 - wt2) * 0.42))
				var wbp := _snap_point(p + Vector2(-3.0, 0.5))
				var fill_w := 2.5 + _snap(2.5 * (0.5 + 0.5 * wphase))
				_queue_overlay_rect(Rect2(wbp, Vector2(6.0, 1.5 + PIXEL)), Color("3b2418"))
				_queue_overlay_rect(Rect2(wbp + Vector2(0.5, 0.5), Vector2(fill_w, 2.0 * PIXEL)), Color("f0b44c"))
				_queue_overlay_rect(Rect2(wbp + Vector2(0.5, 0.5), Vector2(fill_w, PIXEL)), Color("fff3cc"))
			else:
				_add_object(_art.machine(int(machine.get("kind", 0)), 28), p, 100, 14, 0.5, true)
			if is_ready:
				var ha := 0.14 + 0.08 * sin(_time * 3.4 + p.x * 0.2)
				draw_rect(Rect2(_snap_point(p + Vector2(-4.0, -1.5)), Vector2(8.0, 2.5)), Color(1.0, 0.86, 0.42, ha))
				var bp := _snap_point(p - Vector2(0, 17.0))
				_queue_overlay_rect(Rect2(bp - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), Color("81472c"))
				_queue_overlay_rect(Rect2(bp - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color("f6c85f"))
				_queue_overlay_rect(Rect2(bp - Vector2(2.5, 2.5), Vector2(5.0, 5.0)), Color("fff5d4"))
				if sin(_time * 4.2 + p.x * 0.3) > 0.4:
					var sp := _snap_point(bp + Vector2(3.0, -3.5))
					_queue_overlay_rect(Rect2(sp, Vector2(1.0, PIXEL)), Color("fff9d6"))
					_queue_overlay_rect(Rect2(sp + Vector2(PIXEL * 0.5, -PIXEL * 0.5), Vector2(PIXEL, 1.5)), Color("ffd966"))
				var icon_tex: Texture2D = _art.item_small(int(machine.get("output_icon", -1)), 10)
				if icon_tex != null and icon_tex.get_height() > 0:
					var iratio: float = minf(100.0 / float(icon_tex.get_width()), 5.0 / float(icon_tex.get_height()))
					var isize := Vector2(_snap(float(icon_tex.get_width()) * iratio), _snap(float(icon_tex.get_height()) * iratio))
					var irect := Rect2(_snap_point(p - Vector2(isize.x * 0.5, 14.5 + isize.y)), isize)
					_queue_overlay_tex(icon_tex, irect, Color.WHITE)

func _ensure_desert_oasis_polys() -> void:
	if not _desert_oasis_polys.is_empty():
		return
	var oasis_c := Vector2(1.5, 56.0)
	var specs: Array = [
		[9.0, 11.0, Vector2.ZERO],
		[7.8, 9.6, Vector2.ZERO],
		[6.4, 8.0, Vector2(0.0, 0.4)],
		[5.0, 6.4, Vector2(-0.4, 0.0)],
	]
	for spec_v: Variant in specs:
		var spec: Array = spec_v as Array
		var rx: float = float(spec[0])
		var ry: float = float(spec[1])
		var off: Vector2 = spec[2] as Vector2
		var poly := PackedVector2Array()
		poly.resize(12)
		for k: int in range(12):
			var ang: float = TAU * float(k) / 12.0
			poly[k] = oasis_c + off + Vector2(cos(ang) * rx, sin(ang) * ry)
		_desert_oasis_polys.append(poly)

func _ensure_desert_dune_polys() -> void:
	if not _desert_dune_polys.is_empty():
		return
	for i: int in range(10):
		var dy: float = -48.0 + float(i) * 24.0
		_desert_dune_polys.append(PackedVector2Array([
			Vector2(-120, dy), Vector2(0, dy - 6.0), Vector2(120, dy + 4.0), Vector2(280, dy - 4.0),
			Vector2(280, dy + 14.0), Vector2(120, dy + 18.0), Vector2(0, dy + 10.0), Vector2(-120, dy + 16.0)
		]))

func _draw_desert() -> void:
	# Sweeping coastal sand dunes and sandstone mesa ridges framing the plateau.
	draw_rect(Rect2(-120, -60, 400, 240), Color("b08858"))
	_ensure_desert_dune_polys()
	for i: int in range(_desert_dune_polys.size()):
		var dy: float = -48.0 + float(i) * 24.0
		draw_colored_polygon(_desert_dune_polys[i], Color("c49b66") if i % 2 == 0 else Color("a27b4d"))
		draw_line(Vector2(-120, dy), Vector2(0, dy - 6.0), Color("dcb77d"), 0.5)
	# Weathered sandstone crags outside the walkable plateau boundaries.
	draw_rect(Rect2(12, 19, 136, 5), Color("8d663f"))
	draw_rect(Rect2(13, 20, 134, 3), Color("b88b58"))
	draw_rect(Rect2(11, 24, 5, 65), Color("8d663f"))
	draw_rect(Rect2(144, 24, 5, 65), Color("8d663f"))
	draw_rect(Rect2(12, 88, 136, 6), Color("7a5735"))
	# Turquoise desert oasis spring pool outside the southwest cliff rim (strictly outside 16..144, 24..88).
	var oasis_c := Vector2(1.5, 56.0)
	_ensure_desert_oasis_polys()
	for li: int in range(mini(_desert_oasis_polys.size(), DESERT_OASIS_COLORS.size())):
		draw_colored_polygon(_desert_oasis_polys[li], DESERT_OASIS_COLORS[li])
	var oasis_shimmer := 0.5 + 0.5 * sin(_time * 2.2)
	draw_rect(Rect2(-1.5 + oasis_shimmer * 2.0, 53.0, 3.0, 1.0), Color("a7e8ee"))
	draw_rect(Rect2(0.5 - oasis_shimmer * 1.0, 59.0, 3.5, 1.0), Color("a7e8ee"))
	# Expanding concentric desert oasis water ripples.
	for ring_i: int in range(2):
		var rp_cyc: float = fposmod(_time * 0.42 + float(ring_i) * 0.5, 1.0)
		var r_rx: float = _snap(1.5 + rp_cyc * 3.8)
		var r_ry: float = _snap(2.0 + rp_cyc * 4.5)
		var r_a: float = sin(PI * rp_cyc) * 0.36
		draw_rect(Rect2(_snap_point(oasis_c - Vector2(r_rx, r_ry)), Vector2(r_rx * 2.0, r_ry * 2.0)), Color(0.80, 0.98, 0.98, r_a), false, PIXEL)
	for i: int in range(3):
		var angle := _time * 0.9 + TAU * i / 3.0
		var glint := _snap_point(oasis_c + Vector2(4.0 * cos(angle), 5.0 * sin(angle)))
		draw_rect(Rect2(glint, Vector2(1.5, PIXEL)), Color("86e3df"))
		draw_rect(Rect2(glint + Vector2(PIXEL, -PIXEL), Vector2.ONE * PIXEL), Color("ebfffb"))
	var d_min := float(_state.get("minute", 720.0))
	var d_weather := str(_state.get("weather", "晴"))
	var d_storm := d_weather.contains("风") or d_weather.contains("雷") or d_weather.contains("雨")
	if _season != 3 and not d_storm and d_min >= 390.0 and d_min < 1060.0:
		for di: int in range(2):
			var t_df := _time * (1.6 + float(di) * 0.35) + float(di) * 2.4
			var dfp := _snap_point(oasis_c + Vector2(sin(t_df) * 4.5, sin(t_df * 2.0) * 3.0))
			draw_rect(Rect2(dfp, Vector2(1.5, PIXEL)), Color("36b8b0"))
			var wing_up := int(_time * 18.0 + float(di)) % 2 == 0
			draw_rect(Rect2(dfp + Vector2(0.0, -PIXEL if wing_up else PIXEL), Vector2(PIXEL, 1.0)), Color("dffbff"))
	if _season != 3 and not d_storm and d_min >= 540.0 and d_min <= 1020.0:
		for i: int in range(7):
			var wave := _time * 1.2 + float(i) * 1.7
			var ridge := _snap_point(Vector2(28.0 + 16.0 * i + cos(wave), 20.0 + 2.0 * sin(wave)))
			draw_rect(Rect2(ridge, Vector2(5.0, PIXEL)), Color(1.0, 0.89, 0.65, 0.16))
	# Stepped sandstone boulders beside the organic oasis shoreline.
	draw_rect(Rect2(6.0, 45.5, 4.0, 3.0), Color("7a5735"))
	draw_rect(Rect2(6.5, 45.5, 3.0, 2.0), Color("b88b58"))
	draw_rect(Rect2(5.5, 64.5, 4.5, 3.0), Color("7a5735"))
	draw_rect(Rect2(6.0, 64.5, 3.5, 2.0), Color("c49b66"))
	# Weathered sandstone ruin column stumps flanking the north mesa ridge (north of y=24).
	var ruin_pillar_tex: Texture2D = _polish_tex("desert_ruin_pillar", 0)
	for col_i: int in range(2):
		var col_x: float = 22.0 if col_i == 0 else 136.0
		if ruin_pillar_tex != null:
			_add_object(ruin_pillar_tex, Vector2(col_x, 22.0), 12.0, 17.0, 0.5, false, col_i == 1)
		else:
			draw_rect(Rect2(col_x - 2.5, 19.5, 6.0, 2.0), Color("67472e"))
			draw_rect(Rect2(col_x - 2.0, 13.0, 4.0, 7.0), Color("a77f52"))
			draw_rect(Rect2(col_x - 1.5, 13.0, 3.0, 6.5), Color("caa06c"))
			draw_rect(Rect2(col_x - 0.5, 14.5, 1.0, 4.5), Color("8d663f"))
			draw_rect(Rect2(col_x - 2.5, 12.5, 5.0, 1.5), Color("dcb77d"))
	# Walkable sun-baked desert plateau (Core rect: 16, 24, 128, 64).
	draw_rect(Rect2(16, 24, 128, 64), Color("eccd96"))
	draw_rect(Rect2(16, 24, 128, 2.0), Color(0.55, 0.38, 0.21, 0.24))
	for i: int in range(110):
		var h := _hash(i, 67, 339)
		var point := Vector2(18 + (h % 244) * 0.5, 26 + (_hash(i, 19, 338) % 118) * 0.5)
		var len_w := 2.0 + float(h % 4)
		draw_rect(Rect2(point, Vector2(len_w, 0.5)), Color("d6b57e") if i % 3 != 0 else Color("f6dda8"))
	# Weathered sandstone flagstone stepping pavers connecting the bus pad (80,84) to cave steps (120,64).
	for idx: int in range(DESERT_PAVER_POINTS.size()):
		var pp: Vector2 = DESERT_PAVER_POINTS[idx]
		var pw := 5.5 if idx % 2 == 0 else 4.5
		var ph := 3.0 if idx % 2 == 0 else 2.5
		draw_rect(Rect2(pp - Vector2(pw * 0.5, ph * 0.5) + Vector2(0.0, 0.5), Vector2(pw, ph)), Color("8d663f"))
		draw_rect(Rect2(pp - Vector2(pw * 0.5, ph * 0.5), Vector2(pw, ph - 0.5)), Color("caa06c"))
		draw_rect(Rect2(pp - Vector2(pw * 0.5 - 0.5, ph * 0.5), Vector2(pw - 1.0, 1.0)), Color("e0ba82"))
	# Subtle drifting warm desert sand-dust motes & wind-blown sand wisps across dunes and plateau.
	for i: int in range(10):
		var dx := fposmod(18.0 + float(_hash(i, 31, 409) % 124) + _time * (2.5 + float(i % 3) * 0.8), 124.0) + 18.0
		var dy := 28.0 + float(_hash(i, 53, 419) % 54) + sin(_time * 1.4 + float(i)) * 1.2
		draw_rect(Rect2(_snap_point(Vector2(dx, dy)), Vector2(1.5, PIXEL)), Color(1.0, 0.94, 0.78, 0.35))
	for wi: int in range(6):
		var w_cyc: float = fposmod(float(_hash(wi, 71, 433) % 160) + _time * (9.0 + float(wi % 3) * 2.5), 176.0) - 8.0
		var wy: float = 20.0 + float(_hash(wi, 89, 439) % 72) + sin(_time * 1.8 + float(wi) * 1.3) * 1.5
		var wa: float = 0.16 + 0.10 * sin(_time * 2.1 + float(wi))
		var wp: Vector2 = _snap_point(Vector2(w_cyc, wy))
		draw_rect(Rect2(wp, Vector2(5.5 + float(wi % 3) * 1.5, PIXEL)), Color(0.98, 0.89, 0.68, wa))
		draw_rect(Rect2(wp + Vector2(2.0, -PIXEL), Vector2(3.0, PIXEL)), Color(1.0, 0.95, 0.80, wa * 0.75))
	# Carved sandstone path & steps leading up to the Deep Cave entrance at (120, 49).
	for step_i: int in range(4):
		var sy := 52.0 + float(step_i) * 3.5
		draw_rect(Rect2(111.0 - float(step_i), sy, 18.0 + float(step_i) * 2.0, 2.5), Color("a77f52"))
		draw_rect(Rect2(111.5 - float(step_i), sy, 17.0 + float(step_i) * 2.0, 1.5), Color("caa06c"))
	# Decorative coastal desert oasis palms, dune palms & cactus clusters cleanly outside the walkable rect.
	var oasis_palm_tex: Texture2D = _polish_tex("desert_oasis_palms", 0)
	var island_palm_tex: Texture2D = _polish_tex("island_palm_clump", 0)
	var palm_tex := _art.desert_palm()
	if oasis_palm_tex != null:
		_add_object(oasis_palm_tex, Vector2(-3.5, 50.0), 22.0, 24.0, 0.5, false, false)
		_add_object(oasis_palm_tex, Vector2(5.0, 68.0), 20.0, 22.0, 0.5, false, true)
	if island_palm_tex != null:
		_add_object(island_palm_tex, Vector2(154.0, 62.0), 22.0, 23.0, 0.5, false, false)
	for idx: int in range(DESERT_PALM_SPOTS.size()):
		var sp: Vector2 = DESERT_PALM_SPOTS[idx]
		var use_tex: Texture2D = palm_tex if palm_tex != null else oasis_palm_tex
		if use_tex != null:
			_add_object(use_tex, sp + Vector2(0, 2.0), 16.0, 21.0, 0.52, false, false)
		else:
			draw_rect(Rect2(sp + Vector2(-1.0, -3.0), Vector2(2.0, 5.0)), Color("754e31"))
			draw_rect(Rect2(sp + Vector2(-4.5, -5.5), Vector2(9.0, 3.0)), Color("4f7f42"))
			draw_rect(Rect2(sp + Vector2(-3.0, -7.0), Vector2(6.0, 2.0)), Color("76a850"))
	var cactus_tex := _art.desert_cactus()
	if cactus_tex != null:
		for cpos: Vector2 in DESERT_CACTUS_POSITIONS:
			_add_object(cactus_tex, cpos, 14.0, 14.0, 0.50, false, false)
	# The plaque tracks the projected interaction point; offset keeps it
	# visible beside the actor and creates no additional collision or target.
	var board: Variant = _optional_place("desert_qi_board")
	if board is Vector2:
		var sign: Vector2 = _snap_point(board + Vector2(7, -3))
		draw_rect(Rect2(sign + Vector2(-0.5, -5), Vector2(1, 6)), Color("775139"))
		draw_rect(Rect2(sign + Vector2(-3, -9), Vector2(6, 4)), Color("754d37"))
		draw_rect(Rect2(sign + Vector2(-2.5, -8.5), Vector2(5, 3)), Color("d8b877"))
	# The arch and return marker correspond to the existing Core targets.
	var cave_pulse: float = sin(_time * 2.4)
	var c_rad := 12.5 + cave_pulse * 1.4
	var c_alpha: float = 0.24 + 0.08 * cave_pulse
	if _has_add_glow():
		_push_emissive(Vector2(120.0, 44.0), c_rad * 1.25, Color(0.76, 0.46, 1.0), c_alpha * 1.35)
	else:
		var cave_glow := _ensure_glow_tex()
		draw_texture_rect(cave_glow, Rect2(Vector2(120.0, 45.0) - Vector2.ONE * c_rad, Vector2.ONE * (c_rad * 2.0)), false, Color(0.74, 0.48, 1.0, c_alpha))
	for mi: int in range(3):
		var m_cyc := fposmod(_time * 0.42 + float(mi) * 0.33, 1.0)
		var mp := _snap_point(Vector2(117.5 + float(mi) * 2.2 + sin(_time * 2.0 + float(mi)) * 0.8, 47.0 - m_cyc * 12.0))
		draw_rect(Rect2(mp, Vector2(PIXEL, PIXEL)), Color(0.86, 0.66, 1.0, (1.0 - m_cyc) * 0.78))
	var skull_arch_tex: Texture2D = _polish_tex("skull_cavern_arch", 0)
	if skull_arch_tex != null:
		_add_object(skull_arch_tex, Vector2(120, 49), 56.0, 33.0, 0.5, true)
	else:
		_add_object(_art.deep_cave_entry(), Vector2(120, 49), 100, 31, 32.0 / 61.0, true)
	# Framed weathered timber bus-return pad centered around (72..88, 86..89).
	draw_rect(Rect2(68, 85, 24, 5), Color("67472e"))
	draw_rect(Rect2(70, 86, 20, 3.5), Color("9b774f"))
	draw_rect(Rect2(72, 86, 16, 3), Color("b88f5e"))
	# Physical desert bus-stop timber lamp posts remain anchored day & night (lit glows handled in _draw_evening).
	for lx: float in DESERT_LAMP_XS:
		draw_rect(Rect2(Vector2(lx - 0.5, 84.5), Vector2(1.0, 2.5)), Color("7a5735"))
		draw_rect(Rect2(Vector2(lx - 0.5, 83.5), Vector2(1.0, 1.0)), Color("5c422c"))

func _room_palette(scene: String) -> Dictionary:
	if ROOM_PALETTES.has(scene):
		return ROOM_PALETTES[scene] as Dictionary
	return ROOM_PALETTES["_default"] as Dictionary

static func _fill_shell_rect(img: Image, rect: Rect2, col: Color) -> void:
	var x0: int = clampi(roundi(rect.position.x * 2.0), 0, img.get_width())
	var y0: int = clampi(roundi(rect.position.y * 2.0), 0, img.get_height())
	var x1: int = clampi(roundi(rect.end.x * 2.0), 0, img.get_width())
	var y1: int = clampi(roundi(rect.end.y * 2.0), 0, img.get_height())
	if x1 > x0 and y1 > y0:
		img.fill_rect(Rect2i(x0, y0, x1 - x0, y1 - y0), col)

func _get_room_shell_tex(scene: String, theme: Dictionary) -> Texture2D:
	if _room_shell_cache.has(scene):
		return _room_shell_cache[scene] as Texture2D
	var img: Image = Image.create(320, 200, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var wall_col: Color = theme["wall"] as Color
	var wall_bot_col: Color = theme["wall_bot"] as Color
	_fill_shell_rect(img, Rect2(3, 4, 155, 95), ROOM_SHADOW)
	_fill_shell_rect(img, Rect2(4, 3, 152, 94), TIMBER)
	_fill_shell_rect(img, Rect2(8, 16, 144, 77), wall_bot_col)
	Rooms.floorboards(img,scene,theme)
	_fill_shell_rect(img, Rect2(4, 2, 152, 15), wall_col)
	_fill_shell_rect(img, Rect2(4, 2, 152, 1.5), ROOM_TRIM_TOP)
	_fill_shell_rect(img, Rect2(5, 10.5, 150, PIXEL), wall_col.darkened(0.16))
	_fill_shell_rect(img, Rect2(5, 11.0, 150, 3.0), wall_col.darkened(0.07))
	var groove_col: Color = wall_col.darkened(0.14)
	for gx: int in range(10, 152, 6):
		_fill_shell_rect(img, Rect2(float(gx), 11.0, PIXEL, 3.0), groove_col)
	_fill_shell_rect(img, Rect2(4, 14, 152, 3), wall_bot_col)
	_fill_shell_rect(img, Rect2(5, 14, 150, PIXEL), ROOM_TRIM_HI)
	for x: float in [5.0, 77.0, 153.0]:
		_fill_shell_rect(img, Rect2(x, 2, 2, 15), ROOM_PILLAR)
		_fill_shell_rect(img, Rect2(x, 2, PIXEL, 15), ROOM_PILLAR_HI)
	if _room_shell_cache.size() >= 10:
		_room_shell_cache.clear()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_room_shell_cache[scene] = tex
	return tex

func _draw_steam_wisps(origin: Vector2, rise: float, tint: Color) -> void:
	for i: int in range(3):
		var age := fposmod(_time * 0.42 + float(i) / 3.0, 1.0)
		var drift := 1.5 * sin(age * TAU + float(i))
		var point := _snap_point(origin + Vector2(drift, -age * rise))
		draw_rect(Rect2(point, Vector2(1.5 + age, PIXEL)), Color(tint, tint.a * sin(PI * age)))

func _draw_room_decor(scene: String) -> void:
	var glow := _ensure_glow_tex()
	if scene == "home":
		# The family print hangs between the sleeping nook and the clock.
		var print_tex: Texture2D = _polish_tex("home_seaside_painting", 0)
		if print_tex != null:
			draw_texture_rect(print_tex,Rect2(61,4,24,12),false)
		var stove := Vector2(114, 38)
		var ember := 0.32 + 0.08 * sin(_time * 6.2) + 0.04 * sin(_time * 9.7)
		if _has_add_glow():
			_push_emissive(stove, 17.5, Color(1.0, 0.62, 0.24), ember * 1.25)
		else:
			draw_texture_rect(glow, Rect2(stove - Vector2(16, 13), Vector2(32, 26)), false, Color(1.0, 0.62, 0.24, ember))
		_draw_steam_wisps(stove - Vector2(0, 13), 8.0, Color(1.0, 0.94, 0.82, 0.36))
		var spice_tex: Texture2D = _polish_tex("home_spice_rack", 0)
		if spice_tex != null:
			draw_texture_rect(spice_tex,Rect2(100,6,12,10),false)
	elif scene == "shop":
		_furniture(10,Vector2(141,39),10,13)
		_furniture(10,Vector2(131,42),10,13)
	elif scene == "saloon":
		var shelf_tex: Texture2D = _polish_tex("saloon_bottle_shelf", 0)
		if shelf_tex != null:
			draw_texture_rect(shelf_tex,Rect2(71,3.5,32,12),false)
		_draw_steam_wisps(Vector2(92.5,29),7.5,Color(1.,.94,.78,.39))
		for sx: float in [49.0, 108.0]:
			var s_pulse: float = 0.34 + 0.04 * sin(_time * 4.1 + sx)
			if _has_add_glow():
				_push_emissive(Vector2(sx, 10.0), 15.0, Color(1.0, 0.72, 0.28), s_pulse * 1.2)
			else:
				draw_texture_rect(glow, Rect2(sx - 12, -2, 24, 24), false, Color(1.0, 0.72, 0.28, s_pulse))
		draw_rect(Rect2(8, 16, 144, 77), Color(0.95, 0.62, 0.24, 0.06))
	elif scene == "museum":
		for fx: float in [80.0, 128.0]:
			if _has_add_glow():
				_push_emissive(Vector2(fx, 38.0), 19.0, Color(0.90, 0.96, 1.0), 0.18)
			else:
				draw_texture_rect(glow, Rect2(fx - 18, 22, 36, 34), false, Color(0.86, 0.94, 1.0, 0.16))
		draw_rect(Rect2(73, 46, 14, 24), Color("783646"))
		draw_rect(Rect2(74, 47, 12, 22), Color("d7b369"), false, PIXEL)
		for y: float in [51.0, 58.0, 65.0]:
			_woven_diamond(Vector2(80, y), Vector2(2.5, 1.5), Color("b26760"))
		for x: float in [10.0]:
			draw_rect(Rect2(x + 1, 26, 4, 2), Color("9d734b"))
			draw_rect(Rect2(x, 28, 6, 28), Color("795438"))
			draw_rect(Rect2(x + PIXEL, 29, 5, 26), Color("47372f"))
			for y: int in range(31, 54, 5):
				draw_rect(Rect2(x + 1, y, 1.5, 3), RUG_LINE)
				draw_rect(Rect2(x + 3, y - 1, 1, 4), Color("c59a67"))
				draw_rect(Rect2(x, y + 3, 6, 1), Color("a4764d"))
	elif scene == "smith":
		# Brick forge hearth with glowing ember coals neatly tucked between left window & center beam, quench barrel on right.
		var hearth_tex: Texture2D = _polish_tex("smith_forge_hearth", 0)
		var ep := 0.85 + 0.15 * sin(_time * 7.0)
		if hearth_tex != null:
			draw_texture_rect(hearth_tex, Rect2(50.0, 2.0, 24.0, 18.0), false, Color.WHITE)
			draw_rect(Rect2(57.5, 13.0, 9.0, 2.0), Color(0.98, 0.48, 0.16, 0.45 * ep))
			draw_rect(Rect2(59.5, 13.5, 5.0, 1.0), Color(1.0, 0.86, 0.40, 0.65 * ep))
		else:
			draw_rect(Rect2(50, 2, 24, 15), Color("5b443d"))
			draw_rect(Rect2(52, 4, 20, 11), Color("46342f"))
			draw_rect(Rect2(55, 10, 14, 5), Color("261c1a"))
			draw_rect(Rect2(57, 12, 10, 2.5), Color(0.98, 0.42, 0.14, 0.9 * ep))
			draw_rect(Rect2(59, 12.5, 6, 1.5), Color(1.0, 0.84, 0.36, ep))
		if _has_add_glow():
			_push_emissive(Vector2(62.0, 16.0), 21.0 * (0.94 + 0.08 * ep), Color(1.0, 0.50, 0.16), 0.44 * ep)
		else:
			draw_texture_rect(glow, Rect2(44, 1, 36, 34), false, Color(1.0, 0.52, 0.18, 0.36 * ep))
		var barrel_tex: Texture2D = _polish_tex("smith_quench_barrel", 0)
		if barrel_tex != null:
			draw_texture_rect(barrel_tex, Rect2(92.0, 10.0, 12.0, 12.0), false, Color.WHITE)
		else:
			draw_rect(Rect2(92, 13, 12, 8), Color("6b4428"))
			draw_rect(Rect2(93, 14, 10, 2.5), Color("3d7a94"))
		for i: int in range(5):
			var age := fposmod(_time * 0.65 + float(i) / 5.0, 1.0)
			var spark := _snap_point(Vector2(62, 12) + Vector2(sin(age * PI + i) * 3.0, -age * 10.0))
			var tint := Color("ff9f42") if i % 2 == 0 else Color("ffe27a")
			draw_rect(Rect2(spark, Vector2.ONE), Color(tint, 1.0 - age))
		_draw_steam_wisps(Vector2(98, 12), 8.0, Color(0.78, 0.90, 1.0, 0.28))
		var anvil: Variant = _optional_place("anvil")
		if anvil is Vector2:
			var anvil_v: Vector2 = anvil as Vector2
			if _has_add_glow():
				_push_emissive(anvil_v, 16.0, Color(1.0, 0.48, 0.16), 0.36 * ep)
			else:
				draw_texture_rect(glow, Rect2(anvil_v - Vector2(17, 8), Vector2(34, 16)), false, Color(1.0, 0.49, 0.16, 0.32 * ep))
		for i: int in range(18):
			draw_rect(Rect2(52 + _hash(i, 13, 9) % 20, 17 + _hash(i, 2, 15) % 5, 2, PIXEL), Color(0.13, 0.09, 0.07, 0.28))
		_art._interior_props.draw_room_extras(self, "smith")
	elif scene == "hall":
		_rug(Rect2(46, 36, 68, 28))
		_art._interior_props.draw_room_extras(self, "hall")
		for feet: Vector2 in HALL_FERN_POSITIONS:
			_add_object(_art.greenhouse_fern(), feet, 8, 9, 0.5, false)
	elif scene == "joja":
		_art._interior_props.draw_room_extras(self, "joja")
		draw_rect(Rect2(8, 16, 144, 77), Color(0.76, 0.90, 1.0, 0.06))
	elif scene == "greenhouse":
		# Arched wrought-iron conservatory skylight mullions & diagonal glass sheen along north glass wall.
		for mx: float in GREENHOUSE_MULLION_XS:
			draw_rect(Rect2(mx - 0.5, 4.0, 1.5, 11.0), Color("3c5458"))
			draw_rect(Rect2(mx, 4.0, PIXEL, 11.0), Color("6a8a8e"))
			draw_line(Vector2(mx + 2.0, 5.0), Vector2(mx + 10.0, 12.5), Color(0.84, 0.96, 1.0, 0.22), 1.0)
		# Carved stone irrigation water trough against the north baseboard above the planting bed.
		draw_rect(Rect2(66, 16.5, 28, 4.5), Color("788580"))
		draw_rect(Rect2(66.5, 16.5, 27.0, 1.0), Color("a5b5ae"))
		draw_rect(Rect2(67.5, 17.5, 25.0, 2.5), Color("489ea8"))
		var trough_glint := fmod(_time * 6.0, 18.0)
		draw_rect(Rect2(69.0 + trough_glint, 18.0, 4.0, PIXEL), Color("98dfe2"))
		# Raised weathered cedar planting bed frame with sunlit bevel & inner shadow.
		draw_rect(Rect2(14, 22, 132, 66), Color("6e4b2c"))
		draw_rect(Rect2(14, 22, 132, 1.5), Color("9c7148"))
		draw_rect(Rect2(14, 22, 1.5, 66), Color("9c7148"))
		draw_rect(Rect2(15.5, 23.5, 129, 63), Color("4b311b"))
		# Textured central dark loam bed (Core planting area: 16, 24, 128, 62).
		draw_rect(Rect2(16, 24, 128, 62), Color("7a5332"))
		for i: int in range(64):
			var sx := 18.0 + float(_hash(i, 23, 503) % 122)
			var sy := 26.0 + float(_hash(i, 41, 509) % 58)
			draw_rect(Rect2(sx, sy, 2.0 + float(i % 3), 0.75), Color("644225") if i % 3 != 0 else Color("8f643e"))
		# Four potted conservatory vine planters / ferns tucked into the stone walkway corners.
		var vine_tex: Texture2D = _polish_tex("greenhouse_planter_vine", 0)
		var fern_tex: Texture2D = vine_tex if vine_tex != null else _art.greenhouse_fern()
		if fern_tex != null:
			for fi: int in range(GREENHOUSE_FERN_POSITIONS.size()):
				var fpos: Vector2 = GREENHOUSE_FERN_POSITIONS[fi]
				_add_object(fern_tex, fpos, 11.0 if vine_tex != null else 10.0, 12.0 if vine_tex != null else 10.5, 0.50, false, fi % 2 == 1 and vine_tex != null)

		_draw_farm()
		var gh_min := float(_state.get("minute", 720.0))
		var gh_weather := str(_state.get("weather", "晴"))
		var gh_storm := gh_weather.contains("风") or gh_weather.contains("雷") or gh_weather.contains("雨")
		if gh_min >= 360.0 and gh_min < 1140.0 and not gh_storm:
			for i: int in range(12):
				var phase := _time * 0.55 + float(i)
				var px := 19.0 + float(_hash(i, 23, 131) % 122) + 2.0 * sin(phase)
				var py := 26.0 + float(_hash(i, 41, 173) % 57) + 1.5 * cos(phase)
				draw_rect(Rect2(_snap_point(Vector2(px, py)), Vector2.ONE), Color(1.0, 0.92, 0.64, 0.30 + 0.14 * sin(phase)))

func _draw_room(scene: String) -> void:
	if scene=="movie":
		_cinema.draw_in(self,_room,_state,_time)
		return
	var theme: Dictionary = _room_palette(scene)
	_room.backdrop(self)
	draw_texture_rect(_get_room_shell_tex(scene, theme), Rect2(0, 0, 160, 100), false)
	var room_minute := float(_state.get("minute", 720.0))
	var room_weather := str(_state.get("weather", "晴"))
	var is_rainy := room_weather.contains("雨") or room_weather.contains("风") or room_weather.contains("雷")
	var is_winter := _season == 3
	var is_day := room_minute >= 380.0 and room_minute < 1090.0
	var is_twilight := (room_minute >= 340.0 and room_minute < 430.0) or (room_minute >= 1040.0 and room_minute < 1160.0)
	for x: float in Rooms.windows(scene):
		draw_rect(Rect2(x - 1, 5, 21, 10), TIMBER)
		var sky_hi := Color("7d98ab") if (is_rainy and is_winter) else Color("6f8fa4") if is_rainy else Color("e8a87c") if is_twilight else Color("79bed6") if is_day else Color("1e3452")
		var sky_lo := Color("9bb4c4") if (is_rainy and is_winter) else Color("5e7e92") if is_rainy else Color("f6d49b") if is_twilight else Color("9cd5e3") if is_day else Color("2c476b")
		draw_rect(Rect2(x + 1, 6, 17, 4), sky_hi)
		draw_rect(Rect2(x + 1, 10, 17, 3), sky_lo)
		if is_rainy:
			# Subtle diagonal rain streaks outside room windows (plus snow in winter weather).
			var rain_n: int = 3 if is_winter else 6
			for ri: int in range(rain_n):
				var drop_t: float = fposmod(_time * (2.6 if not is_winter else 1.8) + float(ri) * 0.27 + x * 0.03, 1.0)
				var rx: float = x + 2.5 + float(ri) * (14.0 / float(rain_n)) - drop_t * 2.0
				var ry: float = 6.0 + drop_t * 5.8
				var streak_pos := _snap_point(Vector2(clampf(rx, x + 1.5, x + 17.0), ry))
				var streak_h: float = minf(1.5, 12.5 - streak_pos.y)
				if streak_h >= PIXEL:
					draw_rect(Rect2(streak_pos, Vector2(PIXEL, streak_h)), Color(0.78, 0.90, 0.96, 0.78))
					if streak_pos.y + streak_h <= 12.5 and streak_pos.x > x + 1.5:
						draw_rect(Rect2(streak_pos + Vector2(-PIXEL, streak_h), Vector2(PIXEL, PIXEL)), Color(0.72, 0.86, 0.94, 0.48))
			draw_rect(Rect2(x + 1.0, 12.0, 17.0, PIXEL), Color(0.74, 0.88, 0.95, 0.35))
		else:
			if is_day:
				var c1x := x + 1.5 + fposmod(1.5 + _time * 0.45 + x * 0.05, 11.5)
				var c2x := x + 1.5 + fposmod(9.5 + _time * 0.32 + x * 0.08, 12.0)
				draw_rect(Rect2(_snap_point(Vector2(c1x, 7.5)), Vector2(4.0, 1.5)), Color("edf7fa"))
				draw_rect(Rect2(_snap_point(Vector2(c2x, 8.5)), Vector2(3.5, 1.0)), Color("edf7fa"))
				draw_rect(Rect2(x + 1.0, 11.0, 16.5, 1.0), Color("85a8b8") if is_winter else (Color("45899e") if not is_twilight else Color("857c96")))
			else:
				for si: int in range(ROOM_NIGHT_STAR_OFFSETS.size()):
					var st_alpha := 0.45 + 0.50 * (0.5 + 0.5 * sin(_time * 2.4 + float(si) * 1.9 + x * 0.1))
					var scol := Color("f8dc93") if si == 2 else Color("eef7fd")
					scol.a = st_alpha
					var soff: Vector2 = ROOM_NIGHT_STAR_OFFSETS[si]
					draw_rect(Rect2(Vector2(x + soff.x, soff.y), Vector2(PIXEL, PIXEL)), scol)
		if is_winter:
			var flake_count := 7 if is_rainy else 4
			var drift_speed := 3.2 if is_rainy else 0.8
			var fall_speed := 4.5 if is_rainy else 2.2
			for sfi: int in range(flake_count):
				var fx := x + 1.5 + fposmod(float(sfi) * 2.7 + _time * drift_speed + sin(_time * 1.5 + float(sfi)) * 1.2, 15.5)
				var fy := 6.0 + fposmod(float(sfi) * 1.7 + _time * fall_speed + x * 0.05, 6.2)
				var fpos := _snap_point(Vector2(clampf(fx, x + 1.5, x + 17.0), clampf(fy, 6.0, 12.0)))
				draw_rect(Rect2(fpos, Vector2(PIXEL, PIXEL)), Color(0.95, 0.98, 1.0, 0.90 if is_rainy else 0.78))
		draw_rect(Rect2(x + 1, 6, 17, PIXEL), Color(1.0, 1.0, 1.0, 0.25))
		draw_rect(Rect2(x + 8.5, 6, PIXEL, 7), ROOM_WIN_FRAME)
		draw_rect(Rect2(x + 1, 9.5, 17, PIXEL), ROOM_WIN_FRAME)
		# Projecting sunlit wooden windowsill with subtle shadow underneath.
		draw_rect(Rect2(x - 1.5, 13.5, 22, 1.5), ROOM_TRIM_HI)
		draw_rect(Rect2(x - 1.5, 15.0, 22, PIXEL), Color(0.14, 0.09, 0.05, 0.30))
	_draw_room_decor(scene)
	_room.dress(self,scene)
	if scene in ["smith","saloon","joja"]: _staff.queue(self,_state,_time)
	if scene == "home":
		_room.carpet(self,scene,Rect2(61,73,38,13))
	if scene in ["coop","barn"]:
		_draw_husbandry_contents()
	elif scene=="home":
		_fixture(_art.furniture(0),Vector2(36,40),_place("bed",Vector2(36,40)))
		# Television and stove have different prompts on adjacent tiles.
		_fixture(_art.furniture(15),Vector2(99,44),Vector2(108,40))
		_fixture(_art.furniture(1),Vector2(114,42),_place("stove",Vector2(112,40)))
		var desk:=_finite_vec2(_state.get("journal_desk"),Vector2(72,52))
		var held:Variant=_state.get("pending_meteor_icon",-1)
		_fixture(_parcel.desk(_art,held if held is int else -1),desk,desk)
		_fixture(_art.furniture(3),Vector2(128,64),_place("chest",Vector2(128,64)))
		_furniture(4,Vector2(60,36),18,22)
		_furniture(6,Vector2(65,64),9,12)
		_furniture(7,Vector2(35,66),8,10)
		_room.piece(self,"stool",Vector2(132,52))
		_fixture(_art.workbench(),Vector2(134,42),_place("craft",Vector2(128,40)))
		_draw_hearth_cat()
	elif scene=="saloon":
		_room.piece(self,scene,Vector2(80,48))
		_room.piece(self,"bench",Vector2(29,53))
		_furniture(12,Vector2(31,62),20,14)
		_room.piece(self,"stool",Vector2(34,73))
		_room.piece(self,"stool",Vector2(104,64))
		_room.piece(self,"supper",Vector2(119,68))
		_room.piece(self,"stool",Vector2(124,78))
		_furniture(10,Vector2(22,30),9,12)
	elif scene=="hall":
		_room.piece(self,"bench",Vector2(30,72))
		var board: Variant = _optional_place("hall_board")
		if board is Vector2:
			_fixture(_works.texture(true,int(_safe_float(_state.get("hall_pins"),0.))),board,board)
	elif scene=="joja":
		_room.piece(self,scene,Vector2(80,48))
		_fixture(_works.texture(false,int(_safe_float(_state.get("town_works"),0.))),Vector2(35,61),Vector2(80,48))
		_room.piece(self,"oilskins",Vector2(122,42))
		_room.piece(self,"handcart",Vector2(117,82))
	elif scene=="museum":
		for entry: Array in [["museum_artifact", 0], ["museum_mineral", 1]]:
			var feet: Variant = _optional_place(entry[0])
			if feet is Vector2:
				var before := _objects.size()
				_add_object(_art.call("museum_case", entry[1]), feet, 32.0, 23.0, 0.5, true)
				if _objects.size() > before: _objects[before].cabinet = int(entry[1])
	elif scene=="carpenter":
		_workshop.room(self, _state)
	elif scene=="smith":
		var feet: Variant = _optional_place("anvil")
		if feet is Vector2:
			var bench: Texture2D = _art.call("anvil")
			if bench != null:
				_add_object(bench,feet,bench.get_width()*PIXEL,bench.get_height()*PIXEL,.5,true)
	elif scene=="shop":
		var open_today := _as_bool(_state.get("tackle_open",false))
		_room.piece(self,"open_shop" if open_today else "shop",Vector2(80,48))
		_furniture(4,Vector2(48,41),19,24)
		_furniture(10,Vector2(135,57),9,12)
		_room.piece(self,"stool",Vector2(112,51))
	var door: Variant = _optional_place("interior_door") if scene in ["hall", "greenhouse"] else Vector2(80,94)
	if door is Vector2:
		_room.threshold(self,_snap_point(door),scene)

func _fixture(texture: Texture2D, feet: Vector2, target: Vector2) -> void:
	if texture==null: return
	var index:=_objects.size()
	_add_object(texture,feet,texture.get_width()*PIXEL,texture.get_height()*PIXEL,.5,true)
	if _objects.size()>index: _objects[index].fixture=target

func _draw_hearth_cat() -> void:
	var feet:=_finite_vec2(_state.get("pet_position"),Vector2(48,64))
	var player:=_finite_vec2(_state.get("player"),Vector2(-100,-100))
	var close:=feet.distance_to(player)<27.
	var since:=_time-_pet_at
	var content:=since>=0. and since<1.8
	var look:=int(signf(player.x-feet.x)) if close and absf(player.x-feet.x)>3. else 0
	var blink:=fposmod(_time,5.9)
	var night:=float(_state.get("minute",720.))>=1200.
	var eyes:=2 if content or (night and not close) or blink<.12 else (1 if blink<.21 else 0)
	var ear:=1 if blink>3.15 and blink<3.36 else (-1 if content and since<.4 else 0)
	var wave:=sin(_time*1.48)+.53*sin(_time*2.87+.3)
	var tail:=roundi(wave*1.24+.36*sin(_time*.54))
	var index:=_objects.size()
	_add_object(_art.pet(tail,look,eyes,ear),feet,16.,12.,.5)
	if _objects.size()>index: _objects[index].fixture=feet
	# A real successful pat gets a response. Returning home never repeats it.
	if content and not _framing:
		var alpha: float=smoothstep(0.,.12,since)*(1.-smoothstep(1.,1.8,since))
		var heart:=feet-Vector2(2,16)
		var rose:=Color("e45467",alpha)
		_queue_overlay_rect(Rect2(heart+Vector2(-1.5,0),Vector2(1,1)),rose)
		_queue_overlay_rect(Rect2(heart+Vector2(.5,0),Vector2(1,1)),rose)
		_queue_overlay_rect(Rect2(heart+Vector2(-1,.5),Vector2(2,1)),rose)
		_queue_overlay_rect(Rect2(heart+Vector2(-.5,1.5),Vector2(1,.5)),rose)
		_queue_overlay_rect(Rect2(heart+Vector2(-1.5,0),Vector2(.5,.5)),Color("ffd7b9",alpha))

func _draw_husbandry_contents() -> void:
	var data_var: Variant = _state.get("husbandry")
	var data: Dictionary = data_var if data_var is Dictionary else {}
	var animals_var: Variant = data.get("animals", [])
	var animals: Array = animals_var if animals_var is Array else []
	if not animals.is_empty() and _state.get("scene_key") == "overworld":
		for plant: Dictionary in _objects:
			if plant.has("garden") and (_through_lens or plant.size.y < 13.):
				_clear_meadow_sightline(plant.seq)
	# Beds belong to the ground. They have no depth, selection,
	# collision or camera-dependent offset of their own.
	if _state.get("scene_key") in ["coop","barn"] and data.get("beds") is Array:
		for bed: Variant in data.beds:
			if not bed is Dictionary or not _is_finite_vec2(bed.get("pos")): continue
			if not bed.get("kind") is int or not bed.get("index") is int: continue
			var straw := _hay.texture(bed.kind,bed.index)
			if straw:
				var corner := _snap_point(Vector2(bed.pos)-Vector2(14,8.5))
				draw_texture_rect(straw,Rect2(corner,Vector2(28,14)),false)
	var has_incubating := data.get("incubation_days") is int and int(data.incubation_days)>0
	for raw_animal: Variant in animals:
		if raw_animal is Dictionary and _as_bool((raw_animal as Dictionary).get("incubating")):
			has_incubating = true
			break
	var facilities_var: Variant = data.get("facilities", [])
	if facilities_var is Array:
		for raw_fac: Variant in facilities_var:
			if not raw_fac is Dictionary: continue
			var facility: Dictionary = raw_fac
			var raw_pos: Variant = facility.get("pos")
			if not _is_finite_vec2(raw_pos): continue
			var p: Vector2 = raw_pos
			if str(facility.get("key","")) == "incubator":
				var object_count := _objects.size()
				var at := p+NestShelf.INCUBATOR_OFFSET
				_fixture(_nursery.incubator(has_incubating),at,p)
				if has_incubating and _objects.size() > object_count:
					_objects[object_count]["incubator_light"] = _snap_point(at+NestShelf.BULB)
			elif str(facility.get("key","")) == "auto_feeder":
				var feeder := _nursery.feeder(_as_bool(data.get("auto_feed")),_as_bool(data.get("auto_collect")))
				_fixture(feeder,p+NestShelf.FEEDER_OFFSET,p)
	for raw_animal: Variant in animals:
		if not raw_animal is Dictionary: continue
		var animal: Dictionary = raw_animal
		var raw_pos: Variant = animal.get("pos")
		if not _is_finite_vec2(raw_pos): continue
		var p := _herd_stage.feet(animal)
		if _as_bool(animal.get("incubating")):
			var egg_slot := _objects.size()
			var nest := _nursery.nest(int(animal.get("kind",-1)),animal.get("incubate_days")==1,_time)
			if nest:
				_add_object(nest,p,12.,10.)
			else:
				_add_object(_art.livestock_product(int(animal.get("incubation_icon",71))),p,8,8)
			if _objects.size()>egg_slot: _objects[egg_slot].animal=true
			continue
		var sprite: Dictionary = _art.livestock_animal(int(animal.get("kind",-1)))
		var texture := _herd_stage.frame(animal,_time)
		if texture == null: texture = sprite.get("texture") as Texture2D
		if int(animal.get("kind",-1)) == 0 and texture==sprite.get("texture") and _art.has_method("chicken_motion_frame"):
			var moving := _animal_moving.has(_animal_key(_state,animal))
			var motion := "walk" if moving else "idle"
			var frame := int(_time * (8.0 if moving else 2.0)) % (4 if moving else 2)
			var animated: Texture2D = _art.call("chicken_motion_frame",motion,frame) as Texture2D
			if animated != null: texture = animated
		if texture == null: continue
		var feet: Vector2 = sprite.get("feet",Vector2(texture.get_width()*0.5,texture.get_height()))
		var animal_slot := _objects.size()
		_add_object(texture,p,texture.get_width()*PIXEL,texture.get_height()*PIXEL,feet.x/float(texture.get_width()),false)
		if _objects.size()>animal_slot: _objects[animal_slot].animal=true

func _draw_husbandry_badges() -> void:
	var raw_data: Variant = _state.get("husbandry", {})
	if not (raw_data is Dictionary): return
	var data: Dictionary = raw_data as Dictionary
	var raw_animals: Variant = data.get("animals", [])
	if not (raw_animals is Array): return
	var late_indoors: bool = _state.get("scene_key", "") in ["coop", "barn"] and float(_state.get("minute", 720.0)) >= 1260.0
	var vis_rect: Rect2 = _frame_vis_rect_tight.grow(32.0)
	for raw_animal: Variant in raw_animals as Array:
		if not (raw_animal is Dictionary): continue
		var animal: Dictionary = raw_animal as Dictionary
		var raw_p: Variant = animal.get("pos", Vector2.ZERO)
		if not _is_finite_vec2(raw_p): continue
		var p := _herd_stage.feet(animal)
		if not vis_rect.has_point(p): continue
		var sprite: Dictionary = _art.livestock_animal(int(animal.get("kind",-1)))
		var canvas: Vector2i = sprite.get("canvas",Vector2i(24,20))
		var top := _snap_point(p-Vector2(0,canvas.y*PIXEL+2))
		var is_inc: bool = animal.get("incubating") is bool and animal.get("incubating") == true
		var caress := _herd_stage.affection(animal)
		if caress>=0. and not is_inc:
			_herd_heart(animal,p,caress)
		elif late_indoors and not is_inc and _font != null:
			var z_drift: float = fposmod(_time * 0.75 + p.x * 0.13, 1.0)
			var z_a: float = (1.0 - z_drift) * 0.82
			_draw_world_crisp_text_on(self, top + Vector2(3.0, -3.0 - z_drift * 3.5), "z", Color(0.84, 0.90, 1.0, z_a), 1.0, true, true, Color(0.10, 0.14, 0.24, z_a * 0.80), true)
		var group_count: int = int(animal.get("group_count",1))
		if group_count > 1 and _font != null:
			var count_text := str(group_count)
			var count_rect := _animal_label_rect(count_text,top.x+10,top.y)
			_draw_animal_label(count_text,count_rect)
		var can_collect: bool = animal.get("can_collect") is bool and animal.get("can_collect") == true
		if can_collect:
			var icon: Texture2D = _art.livestock_product(int(animal.get("product_icon", -1)))
			if icon != null:
				var bubble := _herd_stage.badge(animal,_time)
				if not bubble.has_area(): continue
				var grade := clampi(animal.quality,0,2) if animal.get("quality") is int else 0
				var card := Rect2(bubble.position-Vector2(.5,.5),Vector2(9,9))
				draw_texture_rect(_produce_tag.paper(grade),card,false)
				var scale := minf(6.0 / icon.get_width(), 6.0 / icon.get_height())
				var size := Vector2(maxf(PIXEL, _snap(icon.get_width() * scale)), maxf(PIXEL, _snap(icon.get_height() * scale)))
				draw_texture_rect(icon, Rect2(_snap_point(bubble.get_center() - size * .5), size), false)
				var seal := _produce_tag.seal(grade)
				if seal: draw_texture_rect(seal,Rect2(card.position+Vector2(5.5,0.),Vector2(3.5,3.5)),false)
		if int(animal.get("index",-1)) != int(data.get("focused_index",-1)) or int(animal.get("area_id",-1)) != int(data.get("focused_area",-1)) or _font == null: continue
		var fed: bool = animal.get("fed") is bool and animal.get("fed") == true
		var petted: bool = animal.get("petted") is bool and animal.get("petted") == true
		# Keep the full status on the card. Labels above one resident used
		# to cover another resident's face or point at the wrong animal.
		var tint := Color("7ef1ca") if fed and petted else Color("ffe586")
		for direction: float in [-1., 1.]:
			var edge := _herd_stage.focus_edge(animal,direction)
			var corner := Rect2(edge - Vector2(1.5 if direction > 0 else 0.,0.),Vector2(2.5,1.))
			var stem := Rect2(edge - Vector2(0,1.5), Vector2(1.,2.5))
			draw_rect(corner.grow(.5),Color("192e36"))
			draw_rect(stem.grow(.5),Color("192e36"))
			draw_rect(corner,tint)
			draw_rect(stem,tint)

func _herd_heart(a: Dictionary, feet: Vector2, since: float) -> void:
	var alpha := smoothstep(0.,.12,since)*(1.-smoothstep(.96,1.51,since))
	if alpha<=0.: return
	var pos := _herd_stage.heart_tip(a,since)
	for i: int in 2:
		var tint := Color("6d303e" if i==0 else "f45e6a",alpha)
		var expand := .5 if i==0 else 0.
		for x: float in [-1.5,.5]:
			draw_rect(Rect2(pos+Vector2(x,-.5),Vector2(1.,.5)).grow(expand),tint)
		for y: int in 4:
			draw_rect(Rect2(pos+Vector2(-2.+y*.5,y*.5),Vector2(4.-y,.5)).grow(expand),tint)
	draw_rect(Rect2(pos+Vector2(-1.5,-.5),Vector2(.5,.5)),Color("ffe0b6",alpha))

func _animal_label_rect(text: String, center_x: float, bottom: float) -> Rect2:
	# Rasterize the pixel font at its native 12px; shrinking the font request to
	# 5px loses Chinese strokes before the world camera ever scales the label.
	var width := ceilf((_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x*PIXEL+2)/PIXEL)*PIXEL
	var height := ceilf((_font.get_height(12)*PIXEL+1)/PIXEL)*PIXEL
	return Rect2(_snap_point(Vector2(center_x-width*0.5,bottom-height)),Vector2(width,height))

func _animal_status_label_rect(text: String, top: Vector2, selected: Dictionary, data: Dictionary) -> Rect2:
	var rect := _animal_label_rect(text,top.x,top.y-8)
	var raw_animals: Variant = data.get("animals", [])
	if not (raw_animals is Array): return rect
	# Lift the selected label into free space without moving any animal body.
	for attempt: int in range(128):
		var blocked := false
		for raw_other: Variant in raw_animals as Array:
			if not (raw_other is Dictionary): continue
			var other: Dictionary = raw_other as Dictionary
			if int(other.get("area_id",-1)) == int(selected.get("area_id",-1)) and int(other.get("index",-1)) == int(selected.get("index",-1)): continue
			var canvas: Vector2i = _art.livestock_animal(int(other.get("kind",-1))).get("canvas",Vector2i(24,20))
			var raw_p: Variant = other.get("pos", Vector2.ZERO)
			if not _is_finite_vec2(raw_p): continue
			var p: Vector2 = raw_p as Vector2
			var body := Rect2(p-Vector2(canvas.x*PIXEL*0.5,canvas.y*PIXEL),Vector2(canvas)*PIXEL)
			if rect.intersects(body):
				blocked = true
				break
		if not blocked: break
		rect.position.y -= PIXEL
	return rect

func _draw_animal_label(text: String, rect: Rect2) -> void:
	# Keep a conservative collision footprint. Draw the 12 px strike at an
	# integer screen scale in both rooms and pastures, even on small screens.
	var zoom := _camera_zoom_scale()
	var unit := minf(PIXEL,2.0/zoom)
	var extent := Vector2(_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x,_font.get_height(12))
	var ink := ((rect.get_center()-extent*unit*.5)*zoom).round()/zoom
	var bounds := Rect2(ink,extent*unit).grow_individual(1.3,.8,1.3,.8)
	draw_rect(bounds.grow(.5),Color("192637"))
	draw_rect(bounds,Color("eab26a"))
	draw_rect(bounds.grow(-.35),Color("1a3949"))
	draw_set_transform(ink,0,Vector2(unit,unit))
	draw_string(_font,Vector2(0,_font.get_ascent(12)),text,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("fff1c6"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _woven_diamond(center: Vector2, radius: Vector2, color: Color) -> void:
	_scratch_poly4[0] = Vector2(center.x - radius.x, center.y)
	_scratch_poly4[1] = Vector2(center.x, center.y - radius.y)
	_scratch_poly4[2] = Vector2(center.x + radius.x, center.y)
	_scratch_poly4[3] = Vector2(center.x, center.y + radius.y)
	draw_colored_polygon(_scratch_poly4, color)

func _rug(rect: Rect2) -> void:
	draw_rect(Rect2(rect.position + Vector2(PIXEL, PIXEL), rect.size), Color(0.12, 0.08, 0.05, 0.22))
	draw_rect(rect,RUG_OUTER)
	draw_rect(rect.grow(-PIXEL),RUG_TRIM)
	draw_rect(rect.grow(-1.5),RUG_INNER)
	draw_rect(rect.grow(-2.5),RUG_LINE,false,PIXEL)
	draw_rect(rect.grow(-3.5), RUG_LINE, false, PIXEL)
	for x: float in [rect.position.x + 3.5, rect.end.x - 3.5]:
		for y: float in [rect.position.y + 3.5, rect.end.y - 3.5]:
			_woven_diamond(Vector2(x, y), Vector2(1.5, 1), RUG_TRIM)
	if rect.size.x >= 24.0 and rect.size.y >= 11.0:
		for wx: int in range(int(rect.position.x) + 3, int(rect.end.x) - 4, 4):
			draw_rect(Rect2(float(wx), rect.position.y + 3.0, 2.0, PIXEL), RUG_TRIM)
			draw_rect(Rect2(float(wx), rect.end.y - 3.5, 2.0, PIXEL), RUG_TRIM)
		# Subtle woven warp/weft thread texture flecks across the inner rug field.
		var weft_col := Color(RUG_LINE.r, RUG_LINE.g, RUG_LINE.b, 0.42)
		var wy: float = rect.position.y + 5.0
		var row_i: int = 0
		while wy < rect.end.y - 4.5:
			var stagger: float = 2.0 if row_i % 2 == 1 else 0.0
			var sx: float = rect.position.x + 5.0 + stagger
			while sx + 2.0 < rect.end.x - 4.5:
				draw_rect(Rect2(_snap(sx), _snap(wy), 1.5, PIXEL), weft_col)
				sx += 5.0
			wy += 2.5
			row_i += 1
	var center := _snap_point(rect.get_center())
	_woven_diamond(center, Vector2(4.0, 2.5), RUG_TRIM)
	_woven_diamond(center, Vector2(2.5, 1.5), RUG_OUTER)
	draw_rect(Rect2(center - Vector2(PIXEL, PIXEL), Vector2(1.0, 1.0)), Color("fff2c6"))
	for dx: float in [-6.0, 6.0]:
		_woven_diamond(center + Vector2(dx, 0), Vector2(1.5, 1), RUG_LINE)
	for x: int in range(int(rect.position.x)+1,int(rect.end.x)-1,2):
		draw_rect(Rect2(x,rect.position.y-1.0,PIXEL,1),RUG_FRINGE)
		draw_rect(Rect2(x,rect.end.y,PIXEL,1),RUG_FRINGE)
	# Corner woven tassel knots.
	for cx: float in [rect.position.x, rect.end.x - PIXEL]:
		for cy: float in [rect.position.y - 1.0, rect.end.y]:
			draw_rect(Rect2(cx, cy, PIXEL, 1.0), RUG_TRIM)

func _furniture(id: int, feet: Vector2, _width: float, _height: float) -> void:
	var texture: Texture2D = _art.furniture(id)
	if texture != null:
		_add_object(texture,feet,float(texture.get_width())*PIXEL,float(texture.get_height())*PIXEL,0.5,true)

func _draw_sea_shimmer() -> void:
	var vis_rect: Rect2 = _frame_vis_rect_tight.grow(32.0)
	if vis_rect.position.y > _waterline(320.0) + 10.0:
		return
	var weather: String = str(_state.get("weather", "晴"))
	var minute: float = float(_state.get("minute", 720.0))
	var wl_mid := _waterline(320.0)
	var sunset := maxf(smoothstep(300.0, 420.0, minute) * (1.0 - smoothstep(440.0, 520.0, minute)), smoothstep(960.0, 1080.0, minute) * (1.0 - smoothstep(1120.0, 1210.0, minute)))
	var night := maxf(smoothstep(1060.0, 1240.0, minute), 1.0 - smoothstep(300.0, 390.0, minute))
	var shimmer_col := Color("ffd494") if sunset > 0.2 else Color("d6ecfa") if night > 0.35 else Color("eef9f6")
	var base_alpha := 0.26 + sunset * 0.16 + night * 0.10
	var cx := 310.0 + sin(minute * 0.004) * 38.0
	var glow := _ensure_glow_tex()
	if _is_coastal_layout():
		var buoy_tex: Texture2D = _polish_tex("harbor_buoy", 0)
		for bx: float in BUOY_XS:
			var shore := _waterline(bx)
			if shore <= 30.0:
				continue
			var by := minf(shore - 18.0, 42.0) + _snap(sin(_time * 2.3 + bx * 0.07) * 0.5)
			var ripple_w: float = _snap(7.5 + sin(_time * 2.3 + bx * 0.07) * 1.0)
			draw_rect(Rect2(_snap(bx - ripple_w * 0.5), _snap(by + 0.5), ripple_w, 1.5), Color(0.84, 0.95, 0.96, 0.42), false, PIXEL)
			var beacon: Vector2 = Vector2(bx, by - 4.5)
			if buoy_tex != null and buoy_tex.get_height() > 0:
				var bh: float = 10.5
				var bw: float = _snap(bh * float(buoy_tex.get_width()) / float(buoy_tex.get_height()))
				var brect := Rect2(_snap_point(Vector2(bx - bw * 0.5, by - bh + 1.5)), Vector2(bw, bh))
				draw_texture_rect(buoy_tex, brect, false, Color.WHITE)
				beacon = Vector2(bx, brect.position.y + 1.5)
			else:
				draw_rect(Rect2(bx - 2, by - 1, 4, 1.5), Color("67432a"))
				draw_rect(Rect2(bx - 1, by - 4, 2, 3), Color("c84539"))
				draw_rect(Rect2(bx - 1, by - 2.5, 2, PIXEL), Color("f6e7c4"))
			if (sunset > 0.2 or night > 0.25) and sin(_time * 2.0 + bx) > 0.25:
				if _has_add_glow():
					_push_emissive(beacon, 7.0, Color(1.0, 0.78, 0.30), 0.48)
				else:
					draw_texture_rect(glow, Rect2(beacon - Vector2(3.5, 3.5), Vector2(7, 7)), false, Color(1.0, 0.78, 0.32, 0.34))
				draw_rect(Rect2(_snap_point(beacon - Vector2.ONE * PIXEL), Vector2.ONE), Color("ffd966"))
	if wl_mid < 20.0 or weather.contains("雨") or weather.contains("风") or weather.contains("雷"):
		return
	var horizon := Vector2(cx, 4.5)
	if sunset > 0.12:
		var radius := 26.0 * (1.0 + 0.06 * sin(_time * 1.8))
		if _has_add_glow():
			_push_emissive(horizon, radius * 1.15, Color(1.0, 0.70, 0.32), sunset * 0.38)
		else:
			draw_texture_rect(glow, Rect2(horizon - Vector2.ONE * radius, Vector2.ONE * 2.0 * radius), false, Color(1.0, 0.72, 0.34, sunset * 0.32))
	if night > 0.35:
		var radius := 22.0 * (1.0 + 0.05 * sin(_time * 1.5))
		if _has_add_glow():
			_push_emissive(horizon, radius * 1.1, Color(0.76, 0.88, 1.0), night * 0.28)
		else:
			draw_texture_rect(glow, Rect2(horizon - Vector2.ONE * radius, Vector2.ONE * 2.0 * radius), false, Color(0.76, 0.88, 1.0, night * 0.24))
	var y := 6.0
	var row_i := 0
	while y < wl_mid - 6.0:
		var t := y / maxf(1.0, wl_mid)
		var width := (4.0 + t * 14.0) * (0.75 + 0.25 * sin(_time * 2.2 + float(row_i) * 1.1))
		var drift := sin(_time * 1.7 + float(row_i) * 1.6) * 2.0
		var rx := _snap(cx - width * 0.5 + drift)
		draw_rect(Rect2(rx, _snap(y), _snap(width), 0.5), Color(shimmer_col.r, shimmer_col.g, shimmer_col.b, base_alpha * (1.0 - t * 0.35)))
		if sunset > 0.18 and row_i % 2 == 0:
			var side_w: float = _snap(width * 0.55)
			var side_off: float = _snap(width * 0.85 + t * 12.0)
			var side_col := Color(1.0, 0.76, 0.42, sunset * 0.24 * (1.0 - t * 0.4))
			draw_rect(Rect2(_snap(cx - side_off - side_w * 0.5 + drift * 0.7), _snap(y + 1.0), side_w, PIXEL), side_col)
			draw_rect(Rect2(_snap(cx + side_off - side_w * 0.5 - drift * 0.7), _snap(y + 1.0), side_w, PIXEL), side_col)
		y += 3.5
		row_i += 1

func _draw_footsteps(scene: String) -> void:
	if scene not in ["overworld", "desert"]:
		return
	for step: Dictionary in _footsteps:
		var raw_pos: Variant = step.get("pos")
		if not (raw_pos is Vector2):
			continue
		var pos: Vector2 = raw_pos as Vector2
		if not is_finite(pos.x) or not is_finite(pos.y):
			continue
		var p: Vector2 = _snap_point(pos)
		var age: float = float(step.get("age", 0.0))
		var k := clampf(age / 0.55, 0.0, 1.0)
		var alpha := (1.0 - k) * 0.55
		var is_wet: bool = step.get("wet") is bool and step.get("wet") == true
		var is_hard: bool = (step.get("hard") is bool and step.get("hard") == true) if step.has("hard") else (scene == "overworld" and is_hard_surface(pos))
		if is_wet:
			var rw := 2.0 + k * 4.5
			draw_rect(Rect2(p - Vector2(rw * 0.5, 0.5), Vector2(rw, 1.0)), Color(0.84, 0.96, 0.96, alpha), false, PIXEL)
		elif scene == "overworld" and _season == 3:
			if is_hard:
				continue
			var snow_a := (1.0 - k) * 0.68
			draw_rect(Rect2(p + Vector2(-1.5, -0.5), Vector2(1.0, 1.0)), Color(0.60, 0.72, 0.83, snow_a))
			draw_rect(Rect2(p + Vector2(-1.5, -0.5), Vector2(1.0, PIXEL)), Color(0.97, 0.99, 1.0, snow_a * 0.85))
			draw_rect(Rect2(p + Vector2(0.5, 0.0), Vector2(1.0, 1.0)), Color(0.60, 0.72, 0.83, snow_a))
			draw_rect(Rect2(p + Vector2(0.5, 0.0), Vector2(1.0, PIXEL)), Color(0.97, 0.99, 1.0, snow_a * 0.85))
		else:
			var dx := k * 1.5
			draw_rect(Rect2(p + Vector2(-1.5 - dx, -0.5 - k * 1.5), Vector2(1.0, 1.0)), Color(0.92, 0.87, 0.72, alpha))
			draw_rect(Rect2(p + Vector2(0.5 + dx, -0.5 - k * 1.2), Vector2(1.0, 1.0)), Color(0.84, 0.78, 0.64, alpha))

@warning_ignore("unused_parameter")
func _draw_route_breadcrumbs(scene: String) -> void:
	if _route_points.is_empty():
		return
	var raw_p: Variant = _state.get("player", _route_points[0])
	var prev: Vector2 = raw_p as Vector2 if raw_p is Vector2 else _route_points[0]
	var dest := _snap_point(_route_points[_route_points.size() - 1])
	var next_dot := 4.5
	var dot_idx := 0
	for pt: Vector2 in _route_points:
		var length := prev.distance_to(pt)
		while next_dot <= length and dot_idx < 64:
			var dp := _snap_point(prev.lerp(pt, next_dot / length))
			if dp.distance_to(dest) >= 3.0:
				var wave := 0.5 + 0.5 * sin(_time * 4.2 - float(dot_idx) * 0.55)
				var alpha := 0.36 + 0.34 * wave
				draw_rect(Rect2(dp + Vector2(-0.75, -0.25), Vector2(1.5, 1.0)), Color(0.18, 0.28, 0.22, alpha * 0.55))
				draw_rect(Rect2(dp + Vector2(-0.5, -0.5), Vector2(1.0, 1.0)), Color(0.96, 0.94, 0.72, alpha))
				dot_idx += 1
			next_dot += 7.0
		if dot_idx >= 64:
			break
		next_dot -= length
		prev = pt

	var pulse := 0.5 + 0.5 * sin(_time * 5.0)
	var r := _snap(3.0 + pulse * 1.5)
	var bracket_col := Color(1.0, 0.88, 0.45, 0.48 + 0.35 * pulse)
	_draw_corner_brackets(dest, r, r, 1.5, bracket_col, Color(0.20, 0.12, 0.06, 0.42),self)
	var pip_col := Color("fff6cc")
	pip_col.a = 0.72 + 0.24 * pulse
	draw_rect(Rect2(dest - Vector2(0.5, 0.5), Vector2(1.0, 1.0)), pip_col)

func _draw_corner_brackets(center: Vector2, rx: float, ry: float, arm: float, color: Color, shadow: Color, canvas: CanvasItem) -> void:
	# Zero-allocation 4-corner pixel brackets with crisp drop shadow.
	var sh := Vector2(PIXEL, PIXEL)
	var x0: float = center.x - rx
	var x1: float = center.x + rx
	var y0: float = center.y - ry
	var y1: float = center.y + ry
	canvas.draw_rect(Rect2(Vector2(x0, y0) + sh, Vector2(arm, PIXEL)), shadow)
	canvas.draw_rect(Rect2(Vector2(x0, y0) + sh, Vector2(PIXEL, arm)), shadow)
	canvas.draw_rect(Rect2(Vector2(x1 - arm, y0) + sh, Vector2(arm, PIXEL)), shadow)
	canvas.draw_rect(Rect2(Vector2(x1 - PIXEL, y0) + sh, Vector2(PIXEL, arm)), shadow)
	canvas.draw_rect(Rect2(Vector2(x0, y1 - PIXEL) + sh, Vector2(arm, PIXEL)), shadow)
	canvas.draw_rect(Rect2(Vector2(x0, y1 - arm) + sh, Vector2(PIXEL, arm)), shadow)
	canvas.draw_rect(Rect2(Vector2(x1 - arm, y1 - PIXEL) + sh, Vector2(arm, PIXEL)), shadow)
	canvas.draw_rect(Rect2(Vector2(x1 - PIXEL, y1 - arm) + sh, Vector2(PIXEL, arm)), shadow)
	canvas.draw_rect(Rect2(Vector2(x0, y0), Vector2(arm, PIXEL)), color)
	canvas.draw_rect(Rect2(Vector2(x0, y0), Vector2(PIXEL, arm)), color)
	canvas.draw_rect(Rect2(Vector2(x1 - arm, y0), Vector2(arm, PIXEL)), color)
	canvas.draw_rect(Rect2(Vector2(x1 - PIXEL, y0), Vector2(PIXEL, arm)), color)
	canvas.draw_rect(Rect2(Vector2(x0, y1 - PIXEL), Vector2(arm, PIXEL)), color)
	canvas.draw_rect(Rect2(Vector2(x0, y1 - arm), Vector2(PIXEL, arm)), color)
	canvas.draw_rect(Rect2(Vector2(x1 - arm, y1 - PIXEL), Vector2(arm, PIXEL)), color)
	canvas.draw_rect(Rect2(Vector2(x1 - PIXEL, y1 - arm), Vector2(PIXEL, arm)), color)

func _track_keeper(state: Dictionary) -> void:
	var p := _finite_vec2(state.get("player"),Vector2.INF)
	var span := p.distance_to(_keeper_last) if _keeper_last.is_finite() and p.is_finite() else INF
	_keeper_last=p
	if span>6. or _as_bool(state.get("in_boat",false)) or _as_bool(state.get("sitting",false)):
		_keeper_at=-1.
		_keeper_stride=4.
	elif span>.0001:
		if _time-_keeper_at>.18: _keeper_stride=4. if _keeper_stride<8. else 12.
		_keeper_stride=fposmod(_keeper_stride+span,16.)
		_keeper_at=_time

func _keeper_step() -> int:
	var age := _time-_keeper_at
	if _keeper_at<0. or age>.135: return 0
	var ix := posmod(roundi(_keeper_stride),16)
	if age>.05:
		ix=roundi(lerpf(float(ix),float(VillageMotion.CLOSE[ix]),clampf((age-.05)/.085,0.,1.)))
	return 1+ix

func fixture_at(point: Vector2) -> Vector2:
	if _state.get("scene_key") not in ["home","hall","joja"]: return Vector2.INF
	return _touch.fixture_at(_objects,point)

func counter_staff_at(point: Vector2) -> bool:
	return _touch.staff_at(_objects,point)

func villager_at(point: Vector2) -> int:
	return _touch.front(_objects,point,_finite_vec2(_state.get("player"),Vector2.INF))

func _village_foot(m: Dictionary) -> Vector2:
	return VillageMotion.foot(m,_time)

func _track_villagers(state: Dictionary, scene: String) -> void:
	var rows: Variant = state.get("npcs")
	if not rows is Array: return
	var here: Vector2 = _finite_vec2(state.get("player"),Vector2.INF)
	var live := 0
	for row: Variant in rows:
		var position_value: Variant = _valid_npc_feet(row,scene)
		if not position_value is Vector2: continue
		var p: Vector2 = position_value
		var id := int(row.get("id",-1))
		if id<0 or id>=28: continue
		live |= (1<<id)
		var m: Dictionary = _npc_motion.get(id,{})
		var target := _finite_vec2(row.get("look_at"))
		var activity := int(row.get("activity",0))
		VillageMotion.sample(m,id,p,target,activity,here,_time)
		m.shop=scene=="shop"
		_npc_motion[id]=m
	# Don't resume a stale route after a villager has left the scene.
	for id: int in _npc_motion.keys():
		if (live & (1<<id))==0: _npc_motion.erase(id)

func _valid_npc_feet(npc_entry: Variant, scene: String) -> Variant:
	if not npc_entry is Dictionary:
		return null
	var raw_feet: Variant = (npc_entry as Dictionary).get("pos")
	if not raw_feet is Vector2:
		return null
	var feet: Vector2 = raw_feet as Vector2
	if not is_finite(feet.x) or not is_finite(feet.y):
		return null
	if scene == "overworld":
		if feet.x < 0 or feet.x > 640 or feet.y < 24 or feet.y > 360:
			return null
	elif feet.x < 8 or feet.x > 152 or feet.y < 18 or feet.y > 92:
		return null
	return feet

func _draw_people(scene: String) -> void:
	var weather:=_weather_code(str(_state.get("weather","晴")))
	var player_pos: Vector2 = _snap_point(_finite_vec2(_state.get("player"), Vector2(160, 236)))
	var npcs_var: Variant = _state.get("npcs", [])
	if npcs_var is Array:
		for npc_data: Variant in npcs_var:
			var valid_feet: Variant = _valid_npc_feet(npc_data, scene)
			if valid_feet == null:
				continue
			var feet: Vector2 = valid_feet as Vector2
			var id: int = int((npc_data as Dictionary).get("id",0))
			var m: Dictionary = _npc_motion.get(id, {})
			var step := 0
			var gesture := 0
			if m.has("at"):
				feet=_village_foot(m)
				step=VillageMotion.step(m,feet)
				gesture=VillageMotion.gesture(m,id,_time)
			var face := int(m.get("face",2))
			var outfit:=0
			if scene=="overworld":
				outfit=VillageMotion.People.dressed(id,_season,weather)
				gesture=VillageMotion.in_weather(outfit,gesture)
			var tex: Texture2D = _art.villager(id,1 if face==3 else face,step,gesture,int(m.get("glance",0)),outfit)
			var before := _objects.size()
			_add_object(tex,feet,24,11. if id==21 else tex.get_height()*PIXEL,.5,false,_as_bool(m.get("left",false)))
			if _objects.size()>before:
				_objects[before]["villager"]=id
				_objects[before]["friend"]=int(npc_data.get("relation",0))>=60
				_objects[before]["step"]=step
				_objects[before]["gesture"]=gesture
				_objects[before]["face"]=face
	if _through_lens: return
	for gh: Dictionary in _dash_ghosts:
		var k := clampf(float(gh.get("age", 0.0)) / 0.24, 0.0, 1.0)
		var gframe: int = int(gh.get("frame", 2))
		var gsprite: Dictionary = _art.player(float(gh.get("facing", PI * 0.5)), gframe)
		var gtex: Texture2D = gsprite.get("texture") as Texture2D
		var gpos := _finite_vec2(gh.get("pos"), player_pos)
		if gtex != null:
			_add_object(gtex, _snap_point(gpos), 24, 14.0, 0.5, false, _as_bool(gsprite.get("mirror", false)), (1.0 - k) * 0.48, Color("7ee8dc"))
	var player_draw_pos: Vector2 = player_pos
	var player_lift: float = 0.0
	if _action_pose_age < 0.16:
		var lk := sin((_action_pose_age / 0.16) * PI)
		player_draw_pos = _snap_point(player_pos + _action_pose_dir * (1.8 * lk))
		player_lift = _snap(0.8 * lk)
	var frame: int = _keeper_step()
	var seated := _as_bool(_state.get("sitting")) and str(_state.get("scene_key")) == "overworld"
	var sprite: Dictionary = _seat.pose(_art) if seated else _art.player(float(_state.get("facing",PI*0.5)),frame)
	var texture: Texture2D = sprite.get("texture") as Texture2D
	if texture != null:
		var prev_count: int = _objects.size()
		_add_object(texture, player_draw_pos, 24, 14.0, 0.5, false, _as_bool(sprite.get("mirror", false)), 1.0, Color.WHITE, player_lift)
		if _objects.size() > prev_count:
			_objects[prev_count]["hurt"] = _hurt_age < 0.25
			_objects[prev_count]["rim"] = sprite.get("rim")
			# A sleeping animal stays in its own straw. At the very same
			# foot pixel let the keeper stand behind it, face still visible.
			if _herd_stage._night:
				var behind := player_draw_pos
				for row: Dictionary in _herd_stage._rows:
					var bed := _herd_stage.feet(row)
					if absf(player_draw_pos.x-bed.x)<8. and absf(player_draw_pos.y-bed.y)<=3.:
						behind.y=minf(behind.y,bed.y-.5)
				_objects[prev_count].meadow_depth=behind

enum Contact { NORMAL, ROOTS, BAKED }
func _add_object(texture: Texture2D, feet: Vector2, max_width: float, max_height: float, anchor: float = 0.5, occludes: bool = false, mirror: bool = false, opacity: float = 1.0, tint: Color = Color.WHITE, lift_y: float = 0.0, contact := Contact.NORMAL) -> void:
	if texture == null or texture.get_width() <= 0 or texture.get_height() <= 0: return
	if not feet.is_finite() or not is_finite(max_width) or not is_finite(max_height) or not is_finite(anchor) or not is_finite(opacity) or not is_finite(lift_y): return
	if max_width <= 0.0 or max_height <= 0.0: return
	var ratio: float = minf(max_width / float(texture.get_width()), max_height / float(texture.get_height()))
	var size: Vector2 = Vector2(_snap(float(texture.get_width()) * ratio), _snap(float(texture.get_height()) * ratio))
	var position: Vector2 = _snap_point(feet)
	var snapped_lift: float = _snap(lift_y)
	var rect: Rect2 = Rect2(_snap_point(position - Vector2(size.x * anchor, size.y + snapped_lift)), size)
	if not _frame_vis_rect.intersects(rect.grow(8.0)):
		return
	_objects.append({"texture": texture, "feet": position, "size": size, "anchor": anchor, "occludes": occludes, "mirror": mirror, "opacity": opacity, "tint": tint, "lift_y": snapped_lift, "rect": rect, "seq": _objects.size()})
	if contact==Contact.BAKED:
		_objects.back().grounded=true
		return
	if contact==Contact.ROOTS:
		# Root flare, not the canopy, determines the contact shadow.
		var radius := clampf(_snap(size.x*.18),1.5,8.)
		var umbra := Color(.12,.20,.15,.25*opacity)
		draw_rect(Rect2(position-Vector2(radius,.5),Vector2(radius*2.,1.)),umbra)
		draw_rect(Rect2(position-Vector2(radius-1.,1.),Vector2(radius*2.-2.,2.)),umbra)
		return
	var is_big := size.x >= 38.0
	_pixel_shadow(position, minf(size.x * (0.45 if is_big else 0.40), 29.0 if is_big else 25.0), minf(3.0 if is_big else 2.0, size.y * (0.08 if is_big else 0.06)), Color(SHADOW.r, SHADOW.g, SHADOW.b, SHADOW.a * opacity))

func _pixel_shadow(feet: Vector2, half_width: float, height: float, color: Color) -> void:
	var capped_hw: float = minf(half_width, 14.0)
	var width: float = maxf(2.0, _snap(capped_hw * 2.0))
	var p: Vector2 = _snap_point(feet - Vector2(width * 0.5, 0.0))
	var h: float = maxf(PIXEL, _snap(minf(height, 2.5)))
	var outer := Color(color.r, color.g, color.b, color.a * 0.52)
	var core := Color(color.r, color.g, color.b, minf(0.32, color.a * 1.05))
	# Stepped elliptical shadow footprint without wide rectangular bars under trees.
	draw_rect(Rect2(p + Vector2(1.0, 0.0), Vector2(maxf(PIXEL, width - 2.0), h + PIXEL)), outer)
	draw_rect(Rect2(p + Vector2(0.0, PIXEL * 0.5), Vector2(width, h)), outer)
	draw_rect(Rect2(p + Vector2(1.5, PIXEL * 0.5), Vector2(maxf(PIXEL, width - 3.0), h)), core)

func _object_rect(object: Dictionary) -> Rect2:
	if object.has("rect"):
		return object["rect"] as Rect2
	var feet: Vector2 = object["feet"]
	var size: Vector2 = object["size"]
	var lift_y: float = float(object.get("lift_y", 0.0))
	return Rect2(_snap_point(feet - Vector2(size.x * float(object["anchor"]), size.y + lift_y)), size)

func _blend_crossing(rect: Rect2, plane: float, width: float) -> void:
	# Y sorting changes order in one step. Restore only the overlap of
	# a recently crossed actor while the local occluder fades in. A
	# pot stays solid, a roof stays intact, the actor never vanishes for
	# a frame at the depth plane. Works for both mirrored profiles.
	for actor: Dictionary in _drawn_people:
		var depth: float=plane-actor.feet.y
		if depth<0. or depth>=width: continue
		var full: Rect2=actor.rect
		var clip := full.intersection(rect)
		if not clip.has_area(): continue
		var tex: Texture2D=actor.texture
		var colour: Color=HURT_TINT if _as_bool(actor.get("hurt",false)) else actor.tint
		colour.a=float(actor.opacity)*(1.-smoothstep(0.,width,depth))
		var mirror := _as_bool(actor.mirror)
		if mirror:
			var flip := full.position.x+full.end.x
			clip.position.x=flip-clip.end.x
			draw_set_transform_matrix(Transform2D(Vector2.LEFT,Vector2.DOWN,Vector2(flip,0)))
		var density := tex.get_size()/full.size
		var source := Rect2((clip.position-full.position)*density,clip.size*density)
		draw_texture_rect_region(tex,clip,source,colour)
		if mirror: draw_set_transform_matrix(Transform2D.IDENTITY)

func _paint_object(object: Dictionary, player_pos: Vector2 = Vector2(-9999.0, -9999.0)) -> void:
	var texture: Texture2D = object["texture"] as Texture2D
	var feet: Vector2 = object["feet"]
	var rect: Rect2 = object["rect"] as Rect2 if object.has("rect") else _object_rect(object)
	var tint: Color = object.get("tint", Color.WHITE)
	if _as_bool(object.get("hurt", false)): tint = HURT_TINT
	tint.a = float(object.get("opacity", 1.0))
	# Keep fixed architecture opaque around the traveller. A local cutout
	# replaces the old single-frame alpha switch across an entire building.
	var facade := object.has("facade")
	var outdoors: bool = _state.get("scene_key","")=="overworld"
	var canopy := outdoors and (object.has("cutaway") or facade or
		(_as_bool(object.get("occludes",false)) and rect.size.y>=18. and rect.size.x>=14.))
	var solid_y := feet.y - 3.0 if facade else feet.y
	if not outdoors and _as_bool(object.get("occludes", false)) and player_pos.y < solid_y:
		# Leave the counter solid when the face is clearly above its rim.
		var face := player_pos-Vector2(0,10.5)
		var edge := (rect.get_center()-face).abs()-rect.size*.5
		var coverage := 1.-smoothstep(-1.,3.,maxf(edge.x,edge.y))
		tint.a = minf(tint.a,1.-.52*coverage*smoothstep(0.,5.,solid_y-player_pos.y))
	if _as_bool(object.get("mirror", false)):
		# draw_texture_rect flips the UVs at the same origin. A second
		# translation would move a turned stone or left-facing sprite.
		rect.size.x = -rect.size.x
	if object.has("rim") and object.rim != null:
		var light := .78 if str(_state.get("scene_key","")) == "overworld" else .40
		draw_texture_rect(object.rim,rect.grow(PIXEL),false,Color(1,1,1,light))
	if canopy: _coast.paint_canopy(self,texture,rect,tint,player_pos,Vector2(feet.x,solid_y),not facade)
	else: draw_texture_rect(texture, rect, false, tint)
	if not _drawn_people.is_empty() and not object.has("rim") and not object.has("villager") and not object.has("animal"):
		_blend_crossing(object.rect,solid_y,5.5 if canopy or not outdoors else 3.5)
	if object.has("cabinet"):
		var record: Variant = _state.get("museum")
		if record is Dictionary:
			_room.cabinet(self,feet,record,object.cabinet,tint.a)
	if object.has("facade"):
		_harbor.eaves(self,object.facade,feet,tint.a,_time)
	if object.has("fruit_tree_meta"):
		_draw_fruit_tree_overlay_for(feet, object["fruit_tree_meta"] as Dictionary, tint.a)
	if object.has("incubator_light"):
		var light_pos: Vector2 = object["incubator_light"]
		var inc_a: float = 0.65 + 0.35 * sin(_time * 4.0)
		draw_rect(Rect2(light_pos, Vector2(1.0, 1.0)), Color(1.0, 0.78, 0.32, inc_a))
		if _has_add_glow():
			_push_emissive(light_pos + Vector2(0.5, 0.5), 6.5, Color(1.0, 0.78, 0.30), inc_a * 0.42)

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
		var geometry_var: Variant = _state.get("layout_geometry")
		var geometry: Dictionary = geometry_var as Dictionary if geometry_var is Dictionary else {}
		for landmark: Variant in geometry.get("landmarks", []):
			if landmark is Dictionary and str(landmark.get("id", "")) == key and landmark.get("pos") is Vector2:
				return landmark.pos
	return null

func _draw_lantern_halo(center: Vector2, intensity: float, pulse: float) -> void:
	var p := _snap_point(center)
	var flicker: float = pulse * 0.72 + sin(_time * 7.3 + center.x * 0.13) * 0.28
	var s := 1.0 + flicker * 0.08
	var r := 18.0 * s
	if _has_add_glow():
		_push_emissive(p, r * 1.15, Color(1.0, 0.74, 0.28), 0.36 * intensity * (0.94 + 0.06 * flicker))
	else:
		var glow := _ensure_glow_tex()
		draw_texture_rect(glow, Rect2(p - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), false, Color(1.0, 0.72, 0.28, 0.42 * intensity))
	draw_rect(Rect2(p - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), Color(1.0, 0.93, 0.65, minf(1.0, 0.85 * intensity)))
	draw_rect(Rect2(p - Vector2(0.5, 0.5), Vector2(1.0, 1.0)), Color(1.0, 0.98, 0.86, minf(1.0, intensity)))

func _draw_golden_hour_facade_rims(golden_dawn: float, golden_sunset: float) -> void:
	var power: float = maxf(golden_dawn, golden_sunset)
	if power <= 0.04 or not _is_coastal_layout():
		return
	var vis_rect: Rect2 = _frame_vis_rect
	var rim_col: Color = Color(1.0, 0.84, 0.56, power * 0.34) if golden_dawn >= golden_sunset else Color(1.0, 0.70, 0.34, power * 0.38)
	var sill_col: Color = Color(1.0, 0.92, 0.72, power * 0.26) if golden_dawn >= golden_sunset else Color(1.0, 0.80, 0.44, power * 0.30)
	for spec: Array in FOUNDATION_SPECS:
		var key: String = str(spec[0])
		if key == "greenhouse" and not _as_bool(_state.get("has_greenhouse", false)):
			continue
		var anchor: Variant = _optional_place(key)
		if not _is_finite_vec2(anchor):
			continue
		var p: Vector2 = _snap_point(anchor as Vector2)
		if not vis_rect.has_point(p):
			continue
		var w: float = float(spec[1])
		var hw: float = w * 0.5
		# Warm golden-hour rim light catching the south-facing eaves and stone foundation sill.
		draw_rect(Rect2(_snap_point(p + Vector2(-hw * 0.82, -17.5)), Vector2(_snap(w * 0.82), PIXEL)), rim_col)
		draw_rect(Rect2(_snap_point(p + Vector2(-hw * 0.86, -1.5)), Vector2(_snap(w * 0.86), PIXEL)), sill_col)
	var by_base: Variant = _coastal_building_base_position("boatyard")
	if _is_finite_vec2(by_base):
		var byp: Vector2 = _snap_point(by_base as Vector2)
		if vis_rect.has_point(byp):
			draw_rect(Rect2(byp + Vector2(-24.0, -22.0), Vector2(48.0, PIXEL)), rim_col)
			draw_rect(Rect2(byp + Vector2(-26.0, -4.5), Vector2(52.0, PIXEL)), sill_col)

func _draw_evening(scene: String) -> void:
	if scene == "desert":
		var d_min: float = float(_state.get("minute", 720.0))
		var d_dawn := smoothstep(300.0, 380.0, d_min) * (1.0 - smoothstep(400.0, 480.0, d_min))
		var d_sunset := smoothstep(950.0, 1055.0, d_min) * (1.0 - smoothstep(1090.0, 1185.0, d_min))
		var d_night := maxf(smoothstep(1035.0, 1245.0, d_min), 1.0 - smoothstep(295.0, 395.0, d_min))
		var d_tint := Color(0.0, 0.0, 0.0, 0.0)
		if d_dawn > 0.01:
			d_tint = _blend_over(d_tint, Color(1.0, 0.72, 0.42, d_dawn * 0.14))
		if d_sunset > 0.01:
			d_tint = _blend_over(d_tint, Color(0.95, 0.46, 0.22, d_sunset * 0.22))
		if d_night > 0.01:
			d_tint = _blend_over(d_tint, Color(0.05, 0.10, 0.24, d_night * 0.50))
		if d_tint.a > 0.001:
			draw_rect(_frame_vis_rect_tight.grow(8.0), d_tint)
		if d_night > 0.01:
			var d_vis: Rect2 = _frame_vis_rect_tight.grow(16.0)
			for si: int in range(14):
				var sx := 10.0 + float(_hash(si, 83, 521) % 140)
				var sy := 3.0 + float(_hash(si, 41, 523) % 14)
				var sp: Vector2 = _snap_point(Vector2(sx, sy))
				if not d_vis.has_point(sp): continue
				var sa := (0.35 + 0.45 * (0.5 + 0.5 * sin(_time * 2.2 + float(si) * 1.7))) * d_night
				draw_rect(Rect2(sp, Vector2(PIXEL, PIXEL)), Color(0.98, 0.94, 0.78, sa))
		var d_lamp := clampf(maxf(d_night * 1.15, d_sunset * 0.75), 0.0, 1.0)
		if d_lamp > 0.08:
			var l_glow := _ensure_glow_tex()
			for lx: float in DESERT_LAMP_XS:
				var flk: float = 1.0 + sin(_time * 5.2 + lx) * 0.06
				if _has_add_glow():
					_push_emissive(Vector2(lx, 84.5), 13.0 * flk, Color(1.0, 0.78, 0.36), 0.38 * d_lamp)
				else:
					draw_texture_rect(l_glow, Rect2(Vector2(lx, 84.5) - Vector2.ONE * 11.0, Vector2.ONE * 22.0), false, Color(1.0, 0.78, 0.36, 0.30 * d_lamp))
				draw_rect(Rect2(Vector2(lx - 0.5, 84.0), Vector2(1.0, 1.0)), Color(1.0, 0.92, 0.54, minf(1.0, 0.85 * d_lamp)))
		return
	if scene != "overworld": return
	var minute: float = float(_state.get("minute",720.0))
	var weather: String = str(_state.get("weather","晴"))
	var storm := weather.contains("风") or weather.contains("雷")
	var rainy := weather.contains("雨") or storm
	var vis_tint: Rect2 = _frame_vis_rect_tight.grow(8.0)
	var vis_fx: Rect2 = _frame_vis_rect_tight.grow(16.0)
	var vis_lights: Rect2 = _frame_vis_rect_tight.grow(28.0)
	# 1. Time-of-day + weather atmospheric color grading composited into a single viewport-sized rect.
	var dawn := smoothstep(300.0, 380.0, minute) * (1.0 - smoothstep(400.0, 480.0, minute))
	var sunset := smoothstep(950.0, 1055.0, minute) * (1.0 - smoothstep(1090.0, 1185.0, minute))
	var night := maxf(smoothstep(1035.0, 1245.0, minute), 1.0 - smoothstep(295.0, 395.0, minute))
	var atmo_tint := Color(0.0, 0.0, 0.0, 0.0)
	if dawn > 0.01 and not rainy:
		atmo_tint = _blend_over(atmo_tint, Color(1.0, 0.74, 0.44, dawn * 0.13))
	if sunset > 0.01 and not rainy:
		atmo_tint = _blend_over(atmo_tint, Color(0.95, 0.50, 0.22, sunset * 0.20))
	if night > 0.01:
		atmo_tint = _blend_over(atmo_tint, Color(0.06, 0.11, 0.24, night * 0.46))
	if rainy:
		atmo_tint = _blend_over(atmo_tint, Color(0.18, 0.26, 0.36, 0.11) if _season == 3 else Color(0.14, 0.23, 0.35, 0.13))
	if atmo_tint.a > 0.001 and (not is_instance_valid(_light) or not _light.visible):
		draw_rect(vis_tint, atmo_tint)
	if not rainy:
		var golden_dawn: float = smoothstep(340.0, 375.0, minute) * (1.0 - smoothstep(435.0, 465.0, minute))
		var golden_sunset: float = smoothstep(1015.0, 1050.0, minute) * (1.0 - smoothstep(1125.0, 1160.0, minute))
		_draw_golden_hour_facade_rims(golden_dawn, golden_sunset)
	# 2. Warm glowing village windows, forge glow, porch sconces, bus-stop lamps & harbor lamp posts at dusk and night.
	var lamp_power := clampf(maxf(maxf(night * 1.25, sunset * 0.62),.32 if rainy else dawn*.14), 0.0, 1.0)
	if lamp_power > 0.06:
		var glow := _ensure_glow_tex()
		var win_idx: int = 0
		var lamp_idx: int = 0
		if _is_coastal_layout():
			for key: String in BUILDING_WINDOWS:
				if key == "greenhouse" and not _as_bool(_state.get("has_greenhouse", false)): continue
				var anchor: Variant = _optional_place(key)
				if anchor is Vector2:
					var anchor_v: Vector2 = anchor as Vector2
					var is_forge: bool = (key == "smith")
					for off: Vector2 in BUILDING_WINDOWS[key]:
						var wp: Vector2 = _snap_point(anchor_v + off)
						if vis_lights.has_point(wp):
							var pulse := 1.0 + sin(_time * (5.2 if is_forge else 2.2) + float(win_idx) * 1.3) * (0.09 if is_forge else 0.06)
							var wr := (13.0 if is_forge else 10.0 if key=="shop" else 11.5) * pulse
							var wcol: Color = Color(1.0, 0.54, 0.18) if is_forge else Color(1.0, 0.74, 0.30)
							if _has_add_glow():
								_push_emissive(wp, wr * 1.15, wcol, (0.24 if is_forge else 0.12 if key=="shop" else 0.18) * lamp_power)
							else:
								draw_texture_rect(glow, Rect2(wp - Vector2(wr, wr), Vector2(wr * 2.0, wr * 2.0)), false, Color(wcol.r, wcol.g, wcol.b, 0.34 * lamp_power))
							if is_forge and off.x<0.:
								draw_rect(Rect2(wp-Vector2(1.5,1.),Vector2(2.,2.)),Color(1.,.70,.26,.24*lamp_power))
						win_idx += 1
			var lamp_halo_off: Vector2 = Vector2(2.0, -8.5)
			for lp: Vector2 in _cached_visible_lamps:
				var lpos: Vector2 = lp + lamp_halo_off
				if vis_lights.has_point(lpos):
					var pulse := sin(_time * 2.8 + float(lamp_idx) * 1.7)
					_draw_lantern_halo(lpos, lamp_power, pulse)
				lamp_idx += 1
			for pier_lp: Vector2 in PIER_LAMP_POSITIONS:
				var plpos: Vector2 = pier_lp + Vector2(0, -6.0)
				if vis_lights.has_point(plpos):
					var pulse := sin(_time * 2.8 + float(lamp_idx) * 1.7)
					_draw_lantern_halo(plpos, lamp_power * 0.90, pulse)
				lamp_idx += 1
			# Warm coastal bus-stop shelter lamps flanking the desert bus departure pad.
			var bus_anchor: Variant = _optional_place("bus")
			if _is_finite_vec2(bus_anchor):
				var bus_lamp: Vector2 = (bus_anchor as Vector2) + Vector2(-20.0,-6.5)
				if vis_lights.has_point(bus_lamp):
					var bpulse: float = sin(_time * 2.6 + 1.1)
					_draw_lantern_halo(bus_lamp, lamp_power * 0.92, bpulse)
			if lamp_power > 0.15:
				for pier_lp: Vector2 in PIER_LAMP_POSITIONS:
					if not vis_lights.has_point(pier_lp): continue
					for r: int in range(3):
						var rx: float = pier_lp.x + sin(_time * 2.5 + float(r) * 1.4 + pier_lp.x * 0.1) * 1.2
						var ry: float = pier_lp.y + 3.0 + float(r) * 2.5
						if ry >= _waterline(rx) - 1.5:
							continue
						var rw: float = 4.0 - float(r) * 0.8
						var rp: Vector2 = _snap_point(Vector2(rx - rw * 0.5, ry))
						draw_rect(Rect2(rp, Vector2(rw, PIXEL)), Color(1.0, 0.78, 0.36, (0.34 - float(r) * 0.08) * lamp_power))
		else:
			for lp: Vector2 in LEGACY_LAMP_POSITIONS:
				if vis_lights.has_point(lp):
					var pulse := sin(_time * 2.8 + float(lamp_idx) * 1.7)
					_draw_lantern_halo(lp, lamp_power, pulse)
				lamp_idx += 1
	# 3a. Cozy chimney smoke wisps from Home, Saloon, and Smith (morning, evening/night, winter, and Smith forge).
	if _is_coastal_layout():
		var chimney_window: bool = _season == 3 or minute < 570.0 or minute >= 1020.0
		var smoke_scale: float = 0.72 if (rainy and _season != 3) else 1.0
		for cspec: Array in CHIMNEY_SPECS:
			var forge: bool = _as_bool(cspec[2])
			if not forge and not chimney_window:
				continue
			var cbase: Variant = _optional_place(str(cspec[0]))
			if not cbase is Vector2:
				continue
			var origin: Vector2 = (cbase as Vector2) + (cspec[1] as Vector2)
			if not vis_lights.has_point(origin):
				continue
			for pi: int in range(5):
				var age: float = fposmod(_time * (0.58 if forge else 0.48) + float(pi) * 0.20, 1.0)
				var sx: float = origin.x + age * 8.5 + sin(_time * 1.8 + float(pi) * 1.45) * 1.5
				var sy: float = origin.y - age * 14.5
				var fade: float = sin(age * PI) * (1.0 - age * 0.35)
				var sa: float = fade * (0.42 if forge else 0.34) * smoke_scale
				var sz: float = _snap(1.5 + age * 2.5)
				var scol: Color = Color(0.84, 0.74, 0.66, sa) if forge else Color(0.94, 0.96, 0.98, sa)
				var sp: Vector2 = _snap_point(Vector2(sx, sy))
				draw_rect(Rect2(sp, Vector2(sz, maxf(1.0, _snap(sz * 0.75)))), scol)
				draw_rect(Rect2(sp + Vector2(PIXEL, -PIXEL), Vector2(maxf(1.0, sz - 1.0), PIXEL)), Color(1.0, 0.98, 0.94, sa * 0.55))
			if forge and (lamp_power > 0.15 or _season == 3):
				var spark_t: float = fposmod(_time * 0.95 + 0.3, 1.0)
				var ep: Vector2 = _snap_point(origin + Vector2(spark_t * 4.5 + sin(_time * 4.0) * 1.0, -spark_t * 9.0))
				draw_rect(Rect2(ep, Vector2(PIXEL, PIXEL)), Color(1.0, 0.72, 0.28, (1.0 - spark_t) * 0.85))
	# 3b. Seasonal ambient atmosphere (petals / fireflies / leaves / snowflakes / distant seabirds).
	if not rainy:
		if _is_coastal_layout():
			if lamp_power > 0.25:
				var sal: Variant = _optional_place("saloon")
				if sal is Vector2 and is_finite((sal as Vector2).x) and is_finite((sal as Vector2).y):
					var s_orig := (sal as Vector2) + Vector2(6.0, -34.0)
					if vis_lights.has_point(s_orig):
						for ni: int in range(2):
							var age := fposmod(_time * 0.42 + float(ni) * 0.5, 1.0)
							var np := _snap_point(s_orig + Vector2(sin(_time * 2.1 + float(ni) * 2.0) * 2.5 + float(ni) * 3.0, -age * 11.0))
							var na := sin(age * PI) * clampf(lamp_power, 0.0, 1.0) * 0.85
							var ncol := Color("ffe27a", na) if ni == 0 else Color("f6c36b", na)
							draw_rect(Rect2(np, Vector2(PIXEL, 2.5)), ncol)
							draw_rect(Rect2(np + Vector2(-1.0, 2.0), Vector2(1.5, 1.0)), ncol)
							draw_rect(Rect2(np + Vector2(PIXEL, 0.0), Vector2(1.5, PIXEL)), ncol)
			if dawn > 0.15 and _season in [0, 1]:
				for di: int in range(14):
					var dx := 22.0 + float(_hash(di, 19, 821) % 596)
					var dy := 200.0 + float(_hash(di, 37, 823) % 140)
					var dp: Vector2 = _snap_point(Vector2(dx, dy))
					if not vis_fx.has_point(dp): continue
					var tw := maxf(0.0, sin(_time * 3.1 + float(di) * 1.4))
					if tw > 0.25:
						draw_rect(Rect2(dp, Vector2(PIXEL, PIXEL)), Color(0.84, 0.98, 0.96, dawn * tw * 0.72))
			if dawn > 0.18 and vis_fx.position.y < 160.0 and vis_fx.end.x > 345.0:
				var ray_col := Color(1.0, 0.83, 0.50, 0.055 * dawn)
				for x: float in DAWN_RAY_XS:
					if x + 8.0 < vis_fx.position.x or x - 69.0 > vis_fx.end.x: continue
					_scratch_poly4[0] = Vector2(x, 0.0)
					_scratch_poly4[1] = Vector2(x + 8.0, 0.0)
					_scratch_poly4[2] = Vector2(x - 47.0, 155.0)
					_scratch_poly4[3] = Vector2(x - 69.0, 155.0)
					draw_colored_polygon(_scratch_poly4, ray_col)
		var wl_mid := _waterline(320.0)
		if night > 0.25 and vis_fx.position.y < 185.0:
			for si: int in range(26):
				var sx := 14.0 + float(_hash(si, 17, 911) % 612)
				if sx < vis_fx.position.x or sx > vis_fx.end.x: continue
				var wlim := _waterline(clampf(sx, 0.0, 640.0))
				if wlim <= 14.0:
					continue
				var sy := 4.0 + float(_hash(si, 29, 733) % maxi(6, int(wlim - 10.0)))
				if sy < wlim - 8.0 and sy >= vis_fx.position.y and sy <= vis_fx.end.y:
					var tw := 0.5 + 0.5 * sin(_time * (1.8 + float(si % 4) * 0.6) + float(si) * 2.1)
					var sp := _snap_point(Vector2(sx, sy))
					draw_rect(Rect2(sp, Vector2(PIXEL, PIXEL)), Color(0.90, 0.95, 1.0, night * (0.22 + 0.48 * tw)))
					if tw > 0.72 and si % 3 == 0:
						draw_rect(Rect2(sp + Vector2(-PIXEL, PIXEL), Vector2(1.5, PIXEL)), Color(0.80, 0.90, 1.0, night * 0.24 * tw))
		if night < 0.25 and wl_mid > 36.0 and vis_fx.position.y < 60.0:
			# Three distant sunlit coastal gulls gliding gently above the open sea.
			for g: int in range(3):
				var gx := fposmod(float(g * 213 + 70) + _time * (4.5 + float(g) * 0.8), 660.0) - 10.0
				var gy := 12.0 + float(g * 11) + sin(_time * 1.4 + float(g) * 2.1) * 2.5
				if not vis_fx.has_point(Vector2(gx, gy)): continue
				if gy < _waterline(clampf(gx, 0.0, 640.0)) - 12.0:
					var flap := 0.5 if int(_time * 3.5 + float(g)) % 2 == 0 else -0.5
					var gp := _snap_point(Vector2(gx, gy))
					draw_rect(Rect2(gp + Vector2(-1.5, flap), Vector2(1.5, 0.5)), Color("f6f9fa"))
					draw_rect(Rect2(gp, Vector2(1.0, 0.5)), Color("d3e3e6"))
					draw_rect(Rect2(gp + Vector2(1.0, flap), Vector2(1.5, 0.5)), Color("f6f9fa"))
		if night < 0.35 and wl_mid > 26.0 and vis_fx.position.y < 30.0:
			var bx := fposmod(_time * 1.6 + 165.0, 668.0) - 14.0
			var by := 28.0 + sin(_time * 1.2) * 0.5
			if vis_fx.has_point(Vector2(bx, by)) and by < _waterline(clampf(bx, 0.0, 640.0)) - 10.0:
				var bp := _snap_point(Vector2(bx, by))
				var sail_tex: Texture2D = _polish_tex("sea_sailboat", 0)
				draw_rect(Rect2(bp + Vector2(-6.0, 1.0), Vector2(5.5, PIXEL)), Color(0.88, 0.96, 0.98, 0.40))
				draw_rect(Rect2(bp + Vector2(-8.5, 1.5), Vector2(3.5, PIXEL)), Color(0.76, 0.92, 0.96, 0.24))
				if sail_tex != null and sail_tex.get_height() > 0:
					var sh: float = 8.5
					var sw: float = _snap(sh * float(sail_tex.get_width()) / float(sail_tex.get_height()))
					draw_texture_rect(sail_tex, Rect2(_snap_point(bp - Vector2(sw * 0.5, sh - 1.5)), Vector2(sw, sh)), false, Color.WHITE)
				else:
					draw_rect(Rect2(bp + Vector2(-2.5, 0.0), Vector2(5.0, 1.0)), Color("6e4429"))
					draw_rect(Rect2(bp + Vector2(-2.0, 0.0), Vector2(4.0, PIXEL)), Color("9e6940"))
					draw_rect(Rect2(bp + Vector2(-0.5, -3.5), Vector2(1.0, 3.5)), Color("fff6df"))
					draw_rect(Rect2(bp + Vector2(0.5, -2.5), Vector2(1.0, 2.5)), Color("f4e6c4"))
					draw_rect(Rect2(bp + Vector2(1.5, -1.5), Vector2(1.0, 1.5)), Color("e6d4ab"))
		if _season == 0:
			# Spring coastal blossom petals drifting gently on sea breeze.
			for i: int in range(18):
				var px := fposmod(float(i * 97 + 19) + _time * (5.5 + float(i % 3) * 1.5), 640.0)
				if px < vis_fx.position.x or px > vis_fx.end.x: continue
				var py := 196.0 + fposmod(float(i * 41) + _time * 3.0 + sin(_time * 1.3 + float(i)) * 4.0, 160.0)
				if py < vis_fx.position.y or py > vis_fx.end.y: continue
				var pcol := Color("f8d9d2") if i % 2 == 0 else Color("fff4d6")
				draw_rect(Rect2(_snap_point(Vector2(px, py)), Vector2(1.0, 0.5)), pcol)
		elif _season == 1 and lamp_power > 0.25:
			# Summer evening coastal fireflies twinkling softly across the village meadow.
			var fglow := _ensure_glow_tex()
			for i: int in range(18):
				var glow := 0.5 + 0.5 * sin(_time * 2.4 + float(i) * 2.3)
				if glow < 0.2: continue
				var fx := 24.0 + float((i * 113 + 37) % 590) + sin(_time * 0.7 + float(i)) * 6.0
				if fx < vis_fx.position.x or fx > vis_fx.end.x: continue
				var fy := 206.0 + float((i * 53 + 17) % 138) + cos(_time * 0.9 + float(i) * 1.3) * 4.0
				if fy < vis_fx.position.y or fy > vis_fx.end.y: continue
				var fp := _snap_point(Vector2(fx, fy))
				if _has_add_glow():
					_push_emissive(fp, 5.5, Color(0.95, 0.96, 0.44), 0.52 * glow * lamp_power)
				else:
					draw_texture_rect(fglow, Rect2(fp - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), false, Color(0.96, 0.94, 0.45, 0.42 * glow * lamp_power))
				draw_rect(Rect2(fp, Vector2(0.5, 0.5)), Color(1.0, 0.97, 0.68, glow * lamp_power))
		elif _season == 2:
			# Autumn drifting amber & rust leaves.
			for i: int in range(20):
				var lx := fposmod(float(i * 89 + 31) + _time * (6.0 + float(i % 4)), 640.0)
				if lx < vis_fx.position.x or lx > vis_fx.end.x: continue
				var ly := 195.0 + fposmod(float(i * 37) + _time * 4.2 + sin(_time * 1.6 + float(i)) * 5.0, 162.0)
				if ly < vis_fx.position.y or ly > vis_fx.end.y: continue
				var lcol := Color("e5a346") if i % 3 != 0 else Color("c45b35")
				draw_rect(Rect2(_snap_point(Vector2(lx, ly)), Vector2(1.0, 1.0)), lcol)
		elif _season == 3:
			# Winter crisp falling snowflakes at two depths.
			for i: int in range(42):
				var fast := i % 3 == 0
				var sx := fposmod(float(i * 73 + 13) + sin(_time * 0.8 + float(i)) * 5.0 + _time * (3.0 if fast else 1.5), 640.0)
				if sx < vis_fx.position.x or sx > vis_fx.end.x: continue
				var sy := fposmod(float(i * 29 + 7) + _time * (14.0 if fast else 8.0), 360.0)
				if sy < vis_fx.position.y or sy > vis_fx.end.y: continue
				draw_rect(Rect2(_snap_point(Vector2(sx, sy)), Vector2(1.0 if fast else 0.5, 1.0 if fast else 0.5)), Color(0.95, 0.98, 1.0, 0.78 if fast else 0.52))
	# 4. Rain & coastal storm streaks + subtle ground/water splashes (winter turns to snow/blizzard).
	if rainy:
		if _season == 3:
			if storm:
				for i: int in range(4):
					var x := _snap(38.0 + i * 145.0 + 22.0 * sin(_time * 0.18 + i))
					var y := 140.0 + i * 20.0
					if x + 133.0 < vis_fx.position.x or x - 34.0 > vis_fx.end.x or y + 5.0 < vis_fx.position.y or y > vis_fx.end.y: continue
					_scratch_poly5[0] = Vector2(x - 34.0, y + 3.0)
					_scratch_poly5[1] = Vector2(x + 12.0, y)
					_scratch_poly5[2] = Vector2(x + 95.0, y + 2.0)
					_scratch_poly5[3] = Vector2(x + 133.0, y + 5.0)
					_scratch_poly5[4] = Vector2(x + 42.0, y + 4.0)
					draw_colored_polygon(_scratch_poly5, Color(0.90, 0.96, 1.0, 0.09))
			var flake_n := 110 if storm else 84
			var h_drift := 28.0 if storm else 8.0
			var v_fall := 32.0 if storm else 20.0
			for i: int in range(flake_n):
				var fast := i % 3 == 0
				var sx := fposmod(float(i * 79 + 13) + sin(_time * 1.1 + float(i)) * 4.0 + _time * (h_drift + (8.0 if fast else 0.0)), 640.0)
				if sx < vis_fx.position.x or sx > vis_fx.end.x: continue
				var sy := fposmod(float(i * 31 + 7) + _time * (v_fall + (10.0 if fast else 0.0)), 360.0)
				if sy < vis_fx.position.y or sy > vis_fx.end.y: continue
				var fsz := 1.0 if fast else 0.5
				draw_rect(Rect2(_snap_point(Vector2(sx, sy)), Vector2(fsz, fsz)), Color(0.96, 0.99, 1.0, 0.85 if fast else 0.62))
		else:
			if storm:
				for i: int in range(4):
					var x := _snap(38.0 + i * 145.0 + 22.0 * sin(_time * 0.18 + i))
					var y := 140.0 + i * 20.0
					if x + 133.0 < vis_fx.position.x or x - 34.0 > vis_fx.end.x or y + 5.0 < vis_fx.position.y or y > vis_fx.end.y: continue
					_scratch_poly5[0] = Vector2(x - 34.0, y + 3.0)
					_scratch_poly5[1] = Vector2(x + 12.0, y)
					_scratch_poly5[2] = Vector2(x + 95.0, y + 2.0)
					_scratch_poly5[3] = Vector2(x + 133.0, y + 5.0)
					_scratch_poly5[4] = Vector2(x + 42.0, y + 4.0)
					draw_colored_polygon(_scratch_poly5, Color(0.83, 0.91, 0.94, 0.07))
				if sin(_time * 0.7) > 0.96 and sin(_time * 17.0) > 0.6 and vis_fx.position.y < 120.0:
					draw_rect(Rect2(0, 0, 640, 120), Color(0.84, 0.93, 1.0, 0.10))
			for i: int in range(620 if storm else 378):
				var fast := i % 4 == 0
				var velocity := (1.42 if fast else 1.) * (1.35 if storm else 1.)
				var rx: float = fposmod(float(i * 83 + _hash(i,3,94)%31) + _time * (36. if storm else 18.) * velocity, 640.0)
				if rx < vis_fx.position.x or rx > vis_fx.end.x: continue
				var ry: float = fposmod(float(i * 29 + _hash(i,13,44)%67) + _time * 99.0 * velocity, 360.0)
				if ry < vis_fx.position.y or ry > vis_fx.end.y: continue
				var p: Vector2 = _snap_point(Vector2(rx, ry))
				var length := 5. if fast else 2.5
				var side := 2. if storm else 1.0
				var alpha := .43 if fast else .27
				for j: int in range(3):
					var tip := Vector2(_snap(side*j*.5),_snap(length*j*.33))
					draw_rect(Rect2(p+tip,Vector2(PIXEL,_snap(length*.37))),Color(.78,.94,1.,alpha*(.54+j*.32)))
			var splash_phase := int(_time * 6.0)
			for i: int in range(24):
				var idx := (i + splash_phase) % 24
				var sx := float((idx * 131 + splash_phase * 29) % 620 + 10)
				if sx < vis_fx.position.x or sx > vis_fx.end.x: continue
				var sy := float((idx * 67 + splash_phase * 17) % 340 + 10)
				if sy < vis_fx.position.y or sy > vis_fx.end.y: continue
				draw_rect(Rect2(_snap_point(Vector2(sx - 1.0, sy)), Vector2(2.0, 0.5)), Color(0.84, 0.94, 0.98, 0.36))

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

func _mine_ore_glint_color(sprite_id: int, rock_index: int) -> Color:
	match sprite_id:
		4:
			return Color("ffbe78")
		5:
			return Color("dce6f2")
		6:
			return Color("ffe570")
		7:
			return Color("8cf0ff")
		9:
			return Color("fff8cc")
		11:
			return Color.from_hsv(fposmod(_time * 0.55 + float(rock_index) * 0.19, 1.0), 0.55, 1.0)
		_:
			return Color.TRANSPARENT

func _mine_hp_color(ratio: float) -> Color:
	if ratio > 0.55:
		return Color("9ee056")
	if ratio > 0.25:
		return Color("f4b844")
	return Color("eb584e")

func _get_mine_shell_tex(is_skull: bool, floor_number: int, depth: int, soil: Color, _wall_col: Color) -> Texture2D:
	var key: String = "%d:%d" % [1 if is_skull else 0, floor_number]
	if _mine_shell_cache.has(key):
		return _mine_shell_cache[key] as Texture2D
	var img: Image = Image.create(320, 200, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	_fill_shell_rect(img, Rect2(16, 24, 128, 64), soil)
	# Biome floor detail: sea-cave moss, frost crystal flecks, magma fissures, or sandstone ruins.
	for i: int in range(125):
		var h: int = _hash(i, floor_number, 938)
		var p := Vector2(18.0 + float(h % 247) * 0.5, 26.0 + float(_hash(i, 42, floor_number) % 119) * 0.5)
		var sz := Vector2(1.0 + float(h % 5) * 0.5, 0.5)
		_fill_shell_rect(img, Rect2(p, sz), soil.lightened(0.09) if i % 3 != 0 else soil.darkened(0.15))
		if is_skull and i % 11 == 0:
			_fill_shell_rect(img, Rect2(p + Vector2(0.5, -0.5), Vector2(1.5, 1.0)), Color("b483de"))
		elif not is_skull and depth == 1 and i % 10 == 0:
			_fill_shell_rect(img, Rect2(p, Vector2(2.0, 1.0)), Color("90cde0"))
			_fill_shell_rect(img, Rect2(p, Vector2(1.0, 0.5)), Color("d6f4ff"))
		elif not is_skull and depth == 2 and i % 14 == 0:
			_fill_shell_rect(img, Rect2(p, Vector2(3.5, 1.0)), Color("c94e22"))
			_fill_shell_rect(img, Rect2(p + Vector2(1.0, 0.0), Vector2(1.5, 0.5)), Color("f6aa42"))
		elif not is_skull and depth == 0 and i % 13 == 0:
			_fill_shell_rect(img, Rect2(p, Vector2(2.0, 1.0)), Color("5c7d52"))
		elif i % 9 == 0:
			_fill_shell_rect(img, Rect2(p + Vector2(1.0, 0.5), Vector2(2.0, 0.5)), soil.darkened(0.10))
	# Recessed perimeter shadow bands grounding the cavern floor.
	for band: int in range(2):
		var inset: float = float(band) * 1.5
		var shade_col: Color = soil.darkened(0.28 if band == 0 else 0.14)
		_fill_shell_rect(img, Rect2(16.0 + inset, 24.0 + inset, 128.0 - inset * 2.0, 1.5), shade_col)
		_fill_shell_rect(img, Rect2(16.0 + inset, 86.5 - inset, 128.0 - inset * 2.0, 1.5), shade_col)
		_fill_shell_rect(img, Rect2(16.0 + inset, 25.5 + inset, 1.5, 61.0 - inset * 2.0), shade_col)
		_fill_shell_rect(img, Rect2(142.5 - inset, 25.5 + inset, 1.5, 61.0 - inset * 2.0), shade_col)
	# Worn central cavern stepping stones leading from entrance toward elevator.
	for i: int in range(7):
		var sx: float = 76.0 + float(_hash(i, floor_number, 37) % 5) * 0.5
		var sy: float = 85.0 - float(i) * 3.75
		_fill_shell_rect(img, Rect2(sx, sy, 4.0, 1.0), soil.darkened(0.18))
		_fill_shell_rect(img, Rect2(sx + 5.0, sy - PIXEL, 2.5, 1.0), soil.darkened(0.14))
		_fill_shell_rect(img, Rect2(sx + PIXEL, sy, 2.5, PIXEL), soil.lightened(0.08))
	img = Grotto.decorate(img,3 if is_skull else depth,floor_number)
	while _mine_shell_order.size() >= 6:
		var old_k: String = _mine_shell_order.pop_front()
		_mine_shell_cache.erase(old_k)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_mine_shell_cache[key] = tex
	_mine_shell_order.append(key)
	return tex

func _draw_mine() -> void:
	var mine_var: Variant = _state.get("mine")
	var mine: Dictionary = mine_var if mine_var is Dictionary else {}
	var is_skull := str(_state.get("scene_key", "")) == "skull"
	var floor_number := int(mine.get("floor",1))
	var depth := 0 if floor_number <= 40 else 1 if floor_number <= 80 else 2
	var soil: Color = Color("a88459") if is_skull else Color("5c484b") if depth == 2 else MINE_EARTH[depth]
	var wall_col: Color = Color("6b4933") if is_skull else Color("3b2429") if depth == 2 else MINE_WALL[depth]
	draw_rect(Rect2(-120,-60,400,240),Grotto.INK[3 if is_skull else depth])
	draw_texture_rect(_get_mine_shell_tex(is_skull, floor_number, depth, soil, wall_col), Rect2(-48,-24,256,148), false)
	Grotto.sheen(self,3 if is_skull else depth,_time)
	# Organic rocky-rimmed underground tide-pool marking the mine fishing spot (non-colliding shimmer).
	if str(_state.get("scene_key", "")) == "mine":
		var cast: Variant = _coastal_fish_cast("fish_mine")
		if cast is Vector2:
			var p: Vector2 = _snap_point(cast)
			if _mine_pool_polys.size() != 3 or _mine_pool_cache_cast != p:
				_mine_pool_cache_cast = p
				_mine_pool_polys = [
					PackedVector2Array([
						p+Vector2(-10,-3), p+Vector2(-6,-5.5), p+Vector2(3,-5.5), p+Vector2(9.5,-3),
						p+Vector2(10,2.5), p+Vector2(5,5), p+Vector2(-6,5), p+Vector2(-10.5,2)
					]),
					PackedVector2Array([
						p+Vector2(-8.5,-2), p+Vector2(-5,-4), p+Vector2(2.5,-4), p+Vector2(8,-2),
						p+Vector2(8.5,1.5), p+Vector2(4,3.5), p+Vector2(-5,3.5), p+Vector2(-9,1)
					]),
					PackedVector2Array([
						p+Vector2(-6.5,-1.5), p+Vector2(-3.5,-3), p+Vector2(2,-3), p+Vector2(6,-1),
						p+Vector2(5.5,1.5), p+Vector2(2,2.5), p+Vector2(-4,2), p+Vector2(-6.5,0.5)
					])
				]
			draw_colored_polygon(_mine_pool_polys[0], Color("35323d"))
			draw_colored_polygon(_mine_pool_polys[1], Color("2a586b"))
			draw_colored_polygon(_mine_pool_polys[2], Color("4d8d94"))
			Grotto.pool(self,p,_time)
			var mphase: float = sin(_time * 2.2) * 0.5
			draw_rect(Rect2(p + Vector2(-4.5 + mphase, -1.5), Vector2(4.5, 0.5)), Color("9dd4cf"))
			draw_rect(Rect2(p + Vector2(1.0 - mphase, 1.0), Vector2(3.5, 0.5)), Color("7ebcb7"))
			draw_rect(Rect2(p + Vector2(-9.5, -3.5), Vector2(2.5, 1.5)), Color("6a6873"))
			draw_rect(Rect2(p + Vector2(7.0, 2.5), Vector2(2.5, 1.5)), Color("6a6873"))
			draw_rect(Rect2(p + Vector2(-7.0, 3.5), Vector2(2.0, 1.0)), Color("575561"))
	# Set the lintel and knee braces against the finished rock face.
	Grotto.lintel(self)
	for sx: float in [21.0, 134.0]:
		var inward := 1.0 if sx < 80.0 else -1.0
		draw_line(Vector2(sx + 3, 23), Vector2(sx + 3 + inward * 10, 17), Color("845c3c"), 2)
		draw_rect(Rect2(sx, 17, 6, 7), Color("67432a"))
		draw_rect(Rect2(sx + 1, 17, 1.5, 7), Color("8b5d3b"))
		draw_rect(Rect2(sx + 1, 18, 1, 1), Color("42382e"))
	# North wall torches mount cleanly on the exposed north stone pillars (ArtPolish sconce preferred).
	var sconce_tex: Texture2D = _polish_tex("mine_torch_sconce", 0)
	var torch_fallback: Texture2D = sconce_tex if sconce_tex != null else _art.mine_prop(10, 24)
	for ti: int in range(2):
		var p := Vector2(24.0, 27.0 if sconce_tex != null else 26.5) if ti == 0 else Vector2(137.0, 27.0 if sconce_tex != null else 26.5)
		_add_object(torch_fallback, p, 8.0 if sconce_tex != null else 100.0, 8.5 if sconce_tex != null else 12.0, 0.5, false, ti == 1 and sconce_tex != null)
	# Volcano Caldera Gate arch framing north cavern wall on magma/volcano floors (81+).
	if not is_skull and depth == 2:
		var gate_tex: Texture2D = _polish_tex("volcano_caldera_gate", 0)
		var gate_pos := Vector2(80.0, 24.0)
		if gate_tex != null:
			_add_object(gate_tex, gate_pos, 32.0, 22.0, 0.5, false)
		else:
			draw_rect(Rect2(68.0, 12.0, 24.0, 11.5), Color("362024"))
			draw_rect(Rect2(71.0, 14.0, 18.0, 9.5), Color("522c2c"))
			draw_rect(Rect2(74.0, 16.5, 12.0, 7.0), Color("221114"))
			draw_rect(Rect2(75.0, 21.5, 10.0, 1.5), Color("e65a28"))
		var gv_pulse: float = 0.85 + 0.15 * sin(_time * 3.8)
		if _has_add_glow():
			_push_emissive(Vector2(80.0, 19.5), 18.0 * gv_pulse, Color(1.0, 0.44, 0.16), 0.38 * gv_pulse)
		else:
			draw_texture_rect(_ensure_glow_tex(), Rect2(Vector2(66.0, 6.0), Vector2(28.0, 28.0)), false, Color(1.0, 0.46, 0.18, 0.24 * gv_pulse))
	# Glowing crystal vein accents tucked along the outer cave rock walls (strictly outside walkable 16..144, 24..88).
	var crystal_tex: Texture2D = _polish_tex("mine_crystal_cluster", 0)
	var c_tint: Color = Color("d89eff") if is_skull else Color("ff9e58") if depth == 2 else Color("96ecff") if depth == 1 else Color("7ee8d8")
	for ci: int in range(3):
		var raw_cp: Vector2 = Vector2(13.5, 38.0 + float(_hash(1, floor_number, 613) % 24)) if ci == 0 else (Vector2(146.5, 42.0 + float(_hash(2, floor_number, 617) % 26)) if ci == 1 else Vector2(44.0 + float(_hash(3, floor_number, 619) % 68), 22.5))
		var cp: Vector2 = _snap_point(raw_cp)
		var c_breathe: float = 0.72 + 0.28 * sin(_time * 2.6 + float(ci) * 2.1)
		if _has_add_glow():
			_push_emissive(cp + Vector2(0.0, -3.5), 11.5 * (0.92 + 0.08 * c_breathe), c_tint, 0.34 * c_breathe)
		else:
			draw_texture_rect(_ensure_glow_tex(), Rect2(cp - Vector2(9.0, 12.0), Vector2(18.0, 18.0)), false, Color(c_tint.r, c_tint.g, c_tint.b, 0.22 * c_breathe))
		if crystal_tex != null:
			_add_object(crystal_tex, cp, 11.0, 11.0, 0.5, false, ci == 1, 1.0, c_tint.lerp(Color.WHITE, 0.45))
		else:
			draw_rect(Rect2(cp + Vector2(-2.5, -2.5), Vector2(5.0, 2.5)), c_tint.darkened(0.45))
			draw_rect(Rect2(cp + Vector2(-1.5, -5.5), Vector2(1.5, 4.5)), c_tint)
			draw_rect(Rect2(cp + Vector2(0.5, -4.5), Vector2(1.5, 3.5)), c_tint.lightened(0.22))
			draw_rect(Rect2(cp + Vector2(-1.0, -5.5), Vector2(PIXEL, 1.5)), Color("f6ffff"))
		if sin(_time * 3.4 + float(ci) * 2.7) > 0.55:
			var gp: Vector2 = _snap_point(cp + Vector2(0.5, -6.0))
			_queue_overlay_rect(Rect2(gp + Vector2(-PIXEL, 0.0), Vector2(1.5, PIXEL)), Color("ffffff"))
			_queue_overlay_rect(Rect2(gp + Vector2(0.0, -PIXEL), Vector2(PIXEL, 1.5)), c_tint.lightened(0.35))
	var ladder_pos: Vector2 = _snap_point(_finite_vec2(mine.get("ladder"), Vector2(120, 36)))
	var lp := 0.5 + 0.5 * sin(_time * 3.2)
	draw_rect(Rect2(ladder_pos + Vector2(-5.0, -2.5), Vector2(10.0, 4.0)), Color(1.0, 0.90, 0.58, 0.12 + 0.08 * lp))
	draw_rect(Rect2(ladder_pos + Vector2(-3.5, -14.0), Vector2(7.0, 12.0)), Color(1.0, 0.95, 0.78, 0.07 + 0.04 * lp))
	if _has_add_glow():
		if is_skull:
			_push_emissive(ladder_pos + Vector2(0.0, -6.0), 13.0 + lp * 2.0, Color(0.78, 0.50, 1.0), 0.28 + 0.10 * lp)
		else:
			_push_emissive(ladder_pos + Vector2(0.0, -6.0), 11.0 + lp * 1.5, Color(1.0, 0.92, 0.66), 0.20 + 0.08 * lp)
	_add_object(_art.mine_prop(2, 28), ladder_pos, 100, 14)
	if str(_state.get("scene_key", "")) == "skull":
		pass
	elif int(mine.get("elevator",0)) >= 5:
		_add_object(_art.mine_prop(1,42),_finite_vec2(mine.get("lift"), Vector2(80,56)),100,21,0.5,false)
		var cart_tex: Texture2D = _polish_tex("mine_ore_cart", 0)
		if cart_tex != null:
			_add_object(cart_tex, Vector2(38.0, 23.0), 14.0, 11.0, 0.5, false)
	else:
		var sealed_tex: Texture2D = _polish_tex("mine_elevator_sealed", 0)
		if sealed_tex != null:
			draw_texture_rect(sealed_tex, Rect2(71.0, 46.5, 18.0, 12.0), false, Color.WHITE)
		else:
			draw_rect(Rect2(72, 50, 16, 7), Color("807b77"))
			draw_rect(Rect2(72, 50, 16, PIXEL), Color("aaa39a"))
			draw_rect(Rect2(73, 51, 14, 5), Color("232831"))
			for x: int in range(74, 87, 2):
				draw_rect(Rect2(x, 51, 1, 5), Color("4d535a"))
			draw_rect(Rect2(73, 53, 14, PIXEL), Color("61646a"))
			draw_rect(Rect2(77, 51.5, 6, 4), Color("d6ad69"))
			# Pixel-lettered brass plate stays legible without a font at this scale.
			for stroke: Rect2 in MINE_ELEVATOR_PLATE_STROKES:
				draw_rect(stroke, Color("644629"))
	var mote := Color("b6dfcf") if depth == 0 else Color("c6f3ff") if depth == 1 else Color("ffa65b")
	if is_skull:
		mote = Color("d8b0fc")
	var rise := 2.6 if depth == 2 and not is_skull else 0.65
	for i: int in range(14):
		var phase := float(_hash(i, floor_number, 71) % 628) * 0.01
		var x := 20.0 + float(_hash(i, floor_number, 43) % 120) + 1.5 * sin(_time * 0.48 + phase)
		var y := 26.0 + fposmod(float(_hash(i, floor_number, 97) % 57) - _time * rise, 57.0)
		draw_rect(Rect2(_snap_point(Vector2(x, y)), Vector2(PIXEL, PIXEL)), Color(mote, 0.4 + 0.16 * sin(_time + phase)))
	for i: int in range(6):
		var x := 22.0 + float(_hash(i, floor_number, 131) % 116)
		var y := 30.0 + float(_hash(i, floor_number, 149) % 52)
		var pos := _snap_point(Vector2(x, y))
		var phase := float(_hash(i, floor_number, 173) % 628) * 0.01
		if is_skull or depth == 1:
			var speed := 2.8 if is_skull else 2.6
			var threshold := 0.2 if is_skull else 0.35
			if sin(_time * speed + phase) > threshold:
				var glint := Color(0.85, 0.64, 1.0, 0.55) if is_skull else Color("dff8ff")
				draw_rect(Rect2(pos - Vector2(PIXEL, 0.0), Vector2(1.5, PIXEL)), glint)
				draw_rect(Rect2(pos - Vector2(0.0, PIXEL), Vector2(PIXEL, 1.5)), glint)
		elif depth == 2:
			var pulse := 0.5 + 0.5 * sin(_time * 3.4 + phase)
			draw_rect(Rect2(pos, Vector2(2.5, PIXEL)), Color(1.0, 0.44 + 0.25 * pulse, 0.16, 0.42 + 0.28 * pulse))
			if _has_add_glow():
				_push_emissive(pos + Vector2(1.0, 0.0), 7.5, Color(1.0, 0.46, 0.14), 0.22 + 0.14 * pulse)
		else:
			var drip := fposmod(_time * 0.38 + phase * 0.15, 1.0)
			if drip < 0.55:
				var radius := _snap(lerpf(1.0, 3.0, drip / 0.55))
				var extent := Vector2(radius, radius)
				draw_rect(Rect2(pos - extent, extent * 2.0), Color(0.62, 0.84, 0.83, (0.55 - drip) * 0.65), false, PIXEL)
	# Rising volcanic embers drifting gently upward across Volcano / Magma floors (81+).
	if not is_skull and depth == 2:
		for ei: int in range(12):
			var e_cyc: float = fposmod(_time * (0.48 + float(ei % 3) * 0.14) + float(_hash(ei, floor_number, 701) % 100) * 0.01, 1.0)
			var ex: float = 20.0 + float(_hash(ei, floor_number, 709) % 120) + sin(_time * 2.2 + float(ei) * 1.7) * 2.2
			var ey: float = 84.0 - e_cyc * 58.0
			var ea: float = sin(PI * e_cyc) * 0.88
			var ecol: Color = Color(1.0, 0.86, 0.42, ea) if ei % 3 == 0 else Color(1.0, 0.52, 0.18, ea)
			draw_rect(Rect2(_snap_point(Vector2(ex, ey)), Vector2(PIXEL, PIXEL)), ecol)
	var rocks_var: Variant = mine.get("rocks",[])
	if rocks_var is Array:
		for raw_rock: Variant in rocks_var:
			if not raw_rock is Dictionary: continue
			var rock: Dictionary = raw_rock
			var rpos: Variant = rock.get("pos")
			if not _is_finite_vec2(rpos): continue
			var p: Vector2 = rpos as Vector2
			if _as_bool(rock.get("broken",false)):
				draw_rect(Rect2(_snap_point(p-Vector2(2,1)),Vector2(2,0.5)),soil.darkened(0.22))
				draw_rect(Rect2(_snap_point(p+Vector2(1,-0.5)),Vector2(1.5,1)),soil.lightened(0.22))
			else:
				var sprite_id := int(rock.get("sprite", 3))
				_add_object(_art.mine_prop(sprite_id, 20), p, 100, 10)
				if sprite_id >= 4:
					var r_idx := int(rock.get("index", 0))
					var glint := sin(_time * 3.8 + float(r_idx) * 2.1)
					if glint > 0.45:
						var gcol := _mine_ore_glint_color(sprite_id, r_idx)
						if gcol.a > 0.0:
							var gp := _snap_point(p + Vector2(-2.0 + float(r_idx % 3) * 1.5, -5.5 - (glint - 0.45) * 2.0))
							_queue_overlay_rect(Rect2(gp + Vector2(-0.5, 0.0), Vector2(1.5, PIXEL)), gcol)
							_queue_overlay_rect(Rect2(gp + Vector2(0.0, -0.5), Vector2(PIXEL, 1.5)), gcol)
							_queue_overlay_rect(Rect2(gp, Vector2(PIXEL, PIXEL)), Color("fffdf0"))
	var mobs_var: Variant = mine.get("mobs",[])
	var player_x := _finite_vec2(_state.get("player"), Vector2.ZERO).x
	if mobs_var is Array:
		for raw_mob: Variant in mobs_var:
			if not raw_mob is Dictionary: continue
			var mob: Dictionary = raw_mob
			if _as_bool(mob.get("dead",false)) or _as_bool(mob.get("fled",false)): continue
			var mpos: Variant = mob.get("pos")
			if not _is_finite_vec2(mpos): continue
			var p: Vector2 = mpos as Vector2
			var idx := int(mob.get("index", -1))
			var kind := int(mob.get("kind",0))
			var phase := float(mob.get("phase",0.0))
			var flashing := float(_mob_flash.get(idx, 0.0)) > 0.0
			var lift := (0.5 if kind >= 5 and int(phase * 5) % 2 else 0.0) + (1.5 if flashing else 0.0)
			var mtint := Color(1.85, 1.75, 1.45, 1.0) if flashing else Color.WHITE
			_add_object(_art.mine_creature(kind, 24), p, 100, 12, 0.5, false, p.x > player_x, 1.0, mtint, lift)
			if float(mob.get("windup", 0)) > 0:
				var aim: Vector2 = _snap_point(_finite_vec2(mob.get("attack_target"), p))
				var wpulse := 0.5 + 0.5 * sin(_time * 18.0)
				draw_rect(Rect2(aim - Vector2(6, 3), Vector2(12, 6)), Color(0.95, 0.36, 0.20, 0.20 + 0.18 * wpulse))
				draw_rect(Rect2(aim - Vector2(6, 3), Vector2(12, 6)), Color(1.0, 0.84, 0.45, 0.75 + 0.25 * wpulse), false, PIXEL)
				_queue_overlay_rect(Rect2(_snap_point(p - Vector2(1.0, 18.0)), Vector2(2.0, 5.0)), Color("3a1919"))
				_queue_overlay_rect(Rect2(_snap_point(p - Vector2(0.5, 17.5)), Vector2(1.0, 2.5)), Color("ffe27a"))
				_queue_overlay_rect(Rect2(_snap_point(p - Vector2(0.5, 14.0)), Vector2(1.0, 1.0)), Color("ffe27a"))
			if _as_bool(mob.get("fleeing",false)) and _font != null:
				_queue_overlay_string(_snap_point(p+Vector2(-3,-15)), "逃", 5, Color("ffdd91"))
			if float(mob.get("hp", 1)) < float(mob.get("max_hp", 1)):
				var amount := clampf(float(mob.get("hp", 0)) / maxf(1.0, float(mob.get("max_hp", 1))), 0.0, 1.0)
				var bar_pos := _snap_point(p + Vector2(-5.5, 1.5))
				_queue_overlay_rect(Rect2(bar_pos, Vector2(11.0, 2.5)), Color("2b1d24"))
				if amount > 0.0:
					var fw := maxf(PIXEL, _snap(10.0 * amount))
					var hcol := _mine_hp_color(amount)
					_queue_overlay_rect(Rect2(bar_pos + Vector2(0.5, 0.5), Vector2(fw, 1.5)), hcol)
					_queue_overlay_rect(Rect2(bar_pos + Vector2(0.5, 0.5), Vector2(fw, PIXEL)), hcol.lightened(0.28))

func _get_mine_light_texture(radius: float) -> Texture2D:
	var key := clampi(roundi(radius), 8, 96)
	if _mine_light_cache.has(key):
		return _mine_light_cache[key] as Texture2D
	# Pre-bake a smooth radial darkness mask centered at (128, 64) covering 256x128 world units
	# (large enough that regardless of player position inside 128x64 room, one texture covers the whole cave!).
	var w := 256
	var h := 128
	var cx := 128.0
	var cy := 64.0
	var r: float = float(key)
	var r_sq: float = r * r
	var r3_sq: float = (r * 3.0) * (r * 3.0)
	var inv_2r: float = 1.0 / maxf(1.0, r * 2.0)
	var max_a8: int = int(roundf(0.42 * 255.0))
	var data := PackedByteArray()
	data.resize(w * h * 4)
	var off := 0
	for y: int in range(h):
		var dy: float = float(y) + 0.5 - cy
		var dy2: float = dy * dy
		for x: int in range(w):
			var dx: float = float(x) + 0.5 - cx
			var dist_sq: float = dx * dx + dy2
			var a8: int = 0
			if dist_sq >= r3_sq:
				a8 = max_a8
			elif dist_sq > r_sq:
				a8 = int(roundf(minf((sqrt(dist_sq) - r) * inv_2r, 1.0) * 0.42 * 255.0))
			data[off] = 20
			data[off + 1] = 26
			data[off + 2] = 44
			data[off + 3] = a8
			off += 4
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)
	var tex := ImageTexture.create_from_image(img)
	_mine_light_cache[key] = tex
	return tex

func _mine_torch_palette(floor_number: int, is_skull: bool) -> Dictionary:
	if is_skull:
		return MINE_TORCH_PALETTES[3] as Dictionary
	if floor_number > 40 and floor_number <= 80:
		return MINE_TORCH_PALETTES[1] as Dictionary
	if floor_number > 80:
		return MINE_TORCH_PALETTES[2] as Dictionary
	return MINE_TORCH_PALETTES[0] as Dictionary

func _draw_mine_light() -> void:
	var player: Vector2 = _finite_vec2(_state.get("player"), Vector2(80, 56))
	var mine_raw: Variant = _state.get("mine", {})
	var mine_data: Dictionary = mine_raw if mine_raw is Dictionary else {}
	var radius := float(mine_data.get("light_radius", 18))
	var mask_tex := _get_mine_light_texture(radius)
	# Single draw call covers the entire cave floor cleanly (replacing 512 per-frame sqrt rects!).
	draw_texture_rect_region(mask_tex, Rect2(16, 24, 128, 64), Rect2(128.0 - (player.x - 16.0), 64.0 - (player.y - 24.0), 128.0, 64.0))
	# Smooth radial warm flickering lantern glow around player and both north wall torches.
	var fl := int(mine_data.get("floor", 1))
	var is_skull := str(_state.get("scene_key", "")) == "skull"
	var pal: Dictionary = _mine_torch_palette(fl, is_skull)
	var outer_col: Color = pal["outer"] as Color
	var core_col: Color = pal["core"] as Color
	var ember_col: Color = pal["ember"] as Color
	var torch_tint := Color(1.0, 0.72, 0.28, 0.34)
	if is_skull:
		torch_tint = Color(0.76, 0.50, 1.0, 0.36)
	elif fl > 80:
		torch_tint = Color(1.0, 0.58, 0.24, 0.38)
	elif fl > 40:
		torch_tint = Color(0.56, 0.86, 1.0, 0.34)
	var glow := _ensure_glow_tex()
	var flicker := 1.0 + sin(_time * 6.5) * 0.07
	var pr := radius * 0.85 * flicker
	if _has_add_glow():
		_push_emissive(player + Vector2(0.0, -4.0), pr * 1.1, Color(1.0, 0.78, 0.36), 0.26)
	else:
		draw_texture_rect(glow, Rect2(player - Vector2(pr, pr + 4.0), Vector2(pr * 2.0, pr * 2.0)), false, Color(1.0, 0.78, 0.36, 0.18))
	var torch_y: float = 19.5 if _polish_tex("mine_torch_sconce", 0) != null else 20.5
	for i: int in range(2):
		var tp := Vector2(24.0, torch_y) if i == 0 else Vector2(137.0, torch_y)
		var tf := 1.0 + sin(_time * 7.2 + float(i) * 2.4) * 0.1
		var tr := 16.0 * tf
		if _has_add_glow():
			_push_emissive(tp, tr * 1.2, Color(torch_tint.r, torch_tint.g, torch_tint.b), torch_tint.a * 1.25)
		else:
			draw_texture_rect(glow, Rect2(tp - Vector2(tr, tr), Vector2(tr * 2.0, tr * 2.0)), false, torch_tint)
		var sway := sin(_time * 9.5 + float(i) * 2.1) * 0.45
		var flame_h := 1.5 + 0.5 * (1.0 + sin(_time * 12.0 + float(i) * 1.7))
		var fbase := _snap_point(tp + Vector2(sway - 1.0, -flame_h + 0.5))
		draw_rect(Rect2(fbase, Vector2(2.0, flame_h)), outer_col)
		draw_rect(Rect2(_snap_point(fbase + Vector2(0.5, maxf(0.0, flame_h - 1.5))), Vector2(1.0, 1.0)), core_col)
		draw_rect(Rect2(_snap_point(fbase + Vector2(0.5 + sway * 0.5, -0.5)), Vector2(PIXEL, PIXEL)), core_col)
		for e: int in range(3):
			var cycle := fposmod(_time * 1.35 + float(e) * 0.33 + float(i) * 0.41, 1.0)
			var ex := tp.x + sin(_time * 4.2 + float(e) * 2.3 + float(i)) * 1.3
			var ey := tp.y - 1.5 - cycle * 6.5
			draw_rect(Rect2(_snap_point(Vector2(ex, ey)), Vector2(PIXEL, PIXEL)), Color(ember_col, (1.0 - cycle) * 0.85))
	if not is_skull and int(mine_data.get("elevator", 0)) >= 5:
		var lift_pos: Vector2 = _finite_vec2(mine_data.get("lift"), Vector2(80, 56)) + Vector2(0.0, -14.0)
		var lr := 13.0 * (1.0 + sin(_time * 4.6) * 0.06)
		if _has_add_glow():
			_push_emissive(lift_pos, lr * 1.15, Color(1.0, 0.80, 0.42), 0.30)
		else:
			draw_texture_rect(glow, Rect2(lift_pos - Vector2(lr, lr), Vector2(lr * 2.0, lr * 2.0)), false, Color(1.0, 0.80, 0.42, 0.24))

func _draw_mine_effect() -> void:
	if _mine_effect_age > 0.26 or _mine_effect not in ["attack", "pick"]:
		return
	var p := _snap_point(_mine_effect_at)
	var u := clampf(_mine_effect_age / 0.26, 0.0, 1.0)
	var alpha := 1.0 - u * u
	var is_atk := _mine_effect == "attack"
	var ink := Color(1.0, 0.94, 0.72, alpha) if is_atk else Color(0.96, 0.78, 0.42, alpha)
	var flash_r := (5.0 + u * 5.0) if is_atk else (3.5 + u * 3.5)
	draw_rect(Rect2(p - Vector2(flash_r * 0.5, 0.5), Vector2(flash_r, 1.0)), ink)
	draw_rect(Rect2(p - Vector2(0.5, flash_r * 0.5), Vector2(1.0, flash_r)), ink)
	var facing := float(_state.get("facing", PI * 0.5))
	if not is_finite(facing):
		facing = PI * 0.5
	for i: int in range(8):
		var a := facing - 1.15 + float(i) * 0.33 + u * 0.45
		var rad := 7.5 if is_atk else 5.8
		var ap := _snap_point(p + Vector2(0.0, -4.0) + Vector2(cos(a) * rad, sin(a) * rad * 0.76))
		draw_rect(Rect2(ap, Vector2(1.5, 1.0)), ink)
		var inner := _snap_point(p + Vector2(0.0, -4.0) + Vector2(cos(a) * (rad - 1.5), sin(a) * (rad - 1.5) * 0.76))
		draw_rect(Rect2(inner, Vector2(1.0, PIXEL)), Color(1.0, 0.99, 0.92, alpha * 0.75))
	var mine_dict_var: Variant = _state.get("mine")
	var mine_dict: Dictionary = mine_dict_var as Dictionary if mine_dict_var is Dictionary else {}
	var icon: Texture2D = _art.item(int(mine_dict.get("weapon_icon", 6011)))
	if is_atk and icon != null:
		draw_texture_rect(icon, Rect2(_snap_point(p + Vector2(3, -11 + u * 4.0)), Vector2(icon.get_width() * 0.3, 7)), false, Color(1, 1, 1, alpha))

func trigger_shake(strength: float = 1.6, duration: float = 0.14) -> void:
	_shake_strength = maxf(_shake_strength if _shake_time > 0.0 else 0.0, strength)
	_shake_duration = maxf(0.05, duration)
	_shake_time = _shake_duration

func trigger_action_lunge(facing_rad: float) -> void:
	_action_pose_age = 0.0
	var dir := Vector2(cos(facing_rad), sin(facing_rad))
	_action_pose_dir = dir.normalized() if dir.length_squared() > 0.001 else Vector2.DOWN

func show_pickups(gains:Array[Dictionary],chain:int,panels:Array[Rect2])->void:
	_pickups.receive(gains,chain,panels)

func receipt_layout()->Dictionary:
	return _pickups.layout()

func show_held_item(icon_id: int) -> void:
	if icon_id < 0:
		return
	_hold_item_icon = icon_id
	_hold_item_age = 0.0

func spawn_dash_ghost(world_pos: Vector2, facing_rad: float, walk_frame: int = -1) -> void:
	if _dash_ghosts.size() >= 8:
		_dash_ghosts.pop_front()
	var frame: int = walk_frame if walk_frame >= 0 else _keeper_step()
	_dash_ghosts.append({"pos": world_pos, "facing": facing_rad, "frame": frame, "age": 0.0})

func _fish_cast_point(scene: String) -> Vector2:
	var raw_player: Variant = _state.get("player", Vector2.ZERO)
	var player: Vector2 = raw_player if raw_player is Vector2 and is_finite(raw_player.x) and is_finite(raw_player.y) else Vector2.ZERO
	var facing := float(_state.get("facing", PI * 0.5))
	var point := player + Vector2(cos(facing), sin(facing)) * 18.0
	var geom: Variant = _state.get("layout_geometry")
	if not geom is Dictionary: return point
	var sites: Variant = geom.get("fish_sites")
	if not sites is Array: return point
	var nearest := INF
	for site: Variant in sites:
		if not site is Dictionary: continue
		var cast: Variant = site.get("cast")
		if not (cast is Vector2 and is_finite(cast.x) and is_finite(cast.y)): continue
		if scene == "mine" and str(site.get("id", "")) == "fish_mine": return cast
		if scene == "overworld":
			var distance := player.distance_to(cast)
			if distance <= 72.0 and distance < nearest:
				point = cast
				nearest = distance
	return point

func _draw_fishing_spots(scene: String) -> void:
	if scene != "overworld": return
	var geom: Variant = _state.get("layout_geometry")
	if not geom is Dictionary: return
	var sites: Variant = geom.get("fish_sites")
	if not sites is Array: return
	var vis_rect: Rect2 = _frame_vis_rect_tight.grow(16.0)
	for idx: int in range(sites.size()):
		var site: Variant = sites[idx]
		if not site is Dictionary or str(site.get("id", "")) == "fish_mine": continue
		var cast: Variant = site.get("cast")
		if not (cast is Vector2 and is_finite(cast.x) and is_finite(cast.y)): continue
		var p := _snap_point(cast)
		if not vis_rect.has_point(p): continue
		var phase := fposmod(_time * 0.48 + float(idx) * 0.37, 1.0)
		for ring: int in range(2):
			var wave := fposmod(phase + ring * 0.5, 1.0)
			draw_arc(p, 1.5 + wave * 4.0, 0.0, TAU, 20, Color(0.76, 0.95, 0.94, (1.0 - wave) * 0.55), 0.6)
		var leap := sin(_time * 2.1 + float(idx) * 1.9)
		if leap > 0.84:
			var fin := _snap_point(p + Vector2(1.0, -2.0 - (leap - 0.84) * 12.0))
			draw_colored_polygon(PackedVector2Array([fin, fin + Vector2(-2, 2), fin + Vector2(1, 1)]), Color("dee9ea"))

func _draw_fishing_line(scene: String) -> void:
	var f: Variant = _state.get("fishing", {})
	if not f is Dictionary: return
	var f_act: Variant = f.get("active")
	if not (f_act is bool and f_act == true): return
	var raw_player: Variant = _state.get("player")
	var player_pos: Vector2 = raw_player if raw_player is Vector2 and is_finite(raw_player.x) and is_finite(raw_player.y) else Vector2(160, 236)
	var bobber_base := _snap_point(_fish_cast_point(scene))
	var rod_dir := (bobber_base - player_pos).normalized()
	if rod_dir == Vector2.ZERO:
		var facing := float(_state.get("facing", PI * 0.5))
		rod_dir = Vector2(cos(facing), sin(facing))
	var hand := _snap_point(player_pos + Vector2(rod_dir.x * 3.0, -7.0))
	var rod_tip := _snap_point(hand + rod_dir * 8.5 + Vector2(0.0, -5.0))
	var inside: bool = f.get("inside") is bool and f.get("inside") == true
	var can_confirm: bool = f.get("can_confirm") is bool and f.get("can_confirm") == true
	var bob_y := sin(_time * (8.0 if inside else 4.0)) * 0.75
	var bobber_pos := _snap_point(bobber_base + Vector2(0.0, bob_y))
	var joint := _snap_point(hand.lerp(rod_tip, 0.55))
	draw_line(hand, joint, Color("6e4422"), 1.0)
	draw_line(joint, rod_tip, Color("b68247"), PIXEL)
	var responding: bool = inside or can_confirm
	var slack: float = 0.65 if responding else clampf(rod_tip.distance_to(bobber_pos) * 0.14, 1.5, 4.5)
	var vib: float = sin(_time * 28.0) * 0.35 if responding else 0.0
	var p1: Vector2 = rod_tip.lerp(bobber_pos, 0.33) + Vector2(0.0, slack * 0.88 + vib)
	var p2: Vector2 = rod_tip.lerp(bobber_pos, 0.67) + Vector2(0.0, slack * 0.88 - vib)
	draw_polyline(PackedVector2Array([rod_tip, p1, p2, bobber_pos]), Color(0.95, 0.92, 0.82, 0.85), PIXEL)
	var foam := Color(1.0, 0.88, 0.45) if can_confirm else Color(0.55, 0.96, 0.74) if inside else Color(0.84, 0.96, 0.98)
	for ring: int in range(2):
		var wave := fposmod(_time * (1.4 if responding else 0.7) + ring * 0.5, 1.0)
		foam.a = (1.0 - wave) * (0.9 if responding else 0.5)
		draw_arc(bobber_base, 1.5 + wave * 4.5, 0.0, TAU, 20, foam, PIXEL)
	draw_rect(Rect2(bobber_pos + Vector2(-1, -2), Vector2(2, 2)), Color("e84a3c"))
	draw_rect(Rect2(bobber_pos + Vector2(-1, 0), Vector2(2, 1)), Color("fff6e0"))

func _draw_held_item(canvas: CanvasItem) -> void:
	if _hold_item_icon < 0 or _hold_item_age >= 0.72:
		return
	var htex: Texture2D = _art.item(_hold_item_icon)
	if htex == null:
		return
	var raw_player: Variant = _state.get("player")
	var player_base: Vector2 = raw_player as Vector2 if raw_player is Vector2 and is_finite((raw_player as Vector2).x) and is_finite((raw_player as Vector2).y) else Vector2(160, 236)
	var player_pos: Vector2 = _snap_point(player_base)
	var progress := clampf(_hold_item_age / 0.72, 0.0, 1.0)
	var pop := sin(minf(_hold_item_age / 0.18, 1.0) * PI * 0.5)
	var alpha := clampf((1.0 - maxf(0.0, progress - 0.65) / 0.35), 0.0, 1.0)
	var center := _snap_point(player_pos + Vector2(0.0, -16.5 - pop * 3.0))
	var glow := _ensure_glow_tex()
	canvas.draw_texture_rect(glow, Rect2(center - Vector2(6.5, 6.5), Vector2(13.0, 13.0)), false, Color(1.0, 0.90, 0.54, 0.38 * alpha))
	if progress < 0.78:
		for si: int in range(3):
			var ang := _time * 5.2 + TAU * float(si) / 3.0
			var sp := _snap_point(center + Vector2(cos(ang) * 5.0, sin(ang) * 3.5))
			canvas.draw_rect(Rect2(sp, Vector2(PIXEL, PIXEL)), Color(1.0, 0.95, 0.68, alpha * 0.85))
	canvas.draw_texture_rect(htex, Rect2(center - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), false, Color(1.0, 1.0, 1.0, alpha))

func _draw_dash_indicator(canvas: CanvasItem) -> void:
	var raw_player: Variant = _state.get("player")
	if not (raw_player is Vector2 and is_finite((raw_player as Vector2).x) and is_finite((raw_player as Vector2).y)):
		return
	var player_pos: Vector2 = raw_player as Vector2
	if _dash_ratio < 0.999:
		var bar := _snap_point(player_pos + Vector2(-4.5, 2.5))
		canvas.draw_rect(Rect2(bar, Vector2(9.0, 1.5)), Color(0.14, 0.22, 0.26, 0.78))
		var fw := maxf(PIXEL, _snap(8.0 * _dash_ratio))
		canvas.draw_rect(Rect2(bar + Vector2(0.5, 0.5), Vector2(fw, PIXEL)), Color("68e0d4"))
	if _dash_ready_flash > 0.0:
		var k := clampf(1.0 - _dash_ready_flash / 0.22, 0.0, 1.0)
		var center := _snap_point(player_pos + Vector2(0.0, -1.0))
		canvas.draw_arc(center, 4.0 + k * 4.5, 0.0, TAU, 20, Color(0.62, 0.96, 0.92, (1.0 - k) * 0.85), 0.7)

func _ensure_wildlife() -> void:
	if _state.is_empty() or _state.get("scene_key")!="overworld": return
	var key := int(_state.get("seed",20261106))
	if _wildlife_seed==key and not _crabs.is_empty(): return
	_wildlife_seed=key
	var geometry: Variant = _state.get("layout_geometry")
	var dike_top := float(geometry.get("dike_top",180.)) if geometry is Dictionary else 180.
	_crabs.clear()
	for i: int in 6:
		# A few share a strand, others stay close to a sheltered hollow.
		var h := CoastPaint._hash(i,18,key)
		var x: float = [50.,162.,336.,359.,471.,580.][i]+h%15-7
		var y := dike_top-10.-float((h/31)%51)
		_crabs.append({
			"x":x, "y":minf(dike_top-4.,maxf(_waterline(x)+4.,y)),
			"home":Vector2(x,y), "seed":h, "visit":0, "goal":x,
			"vx":0., "rest":float(h%21)*.09, "phase":float(i)*1.4,
			"flee":0., "shell":(h/47)%3
		})
	var bf_colors := [Color("fff0a6"), Color("f7c2d4"), Color("b8ecfa"), Color("e4f7b8")]
	_butterflies.clear()
	for i: int in range(7):
		var hx := 56.0 + float(i) * 82.0 + float((i * 29) % 31)
		var hy := 214.0 + float((i * 43 + 17) % 108)
		var home := Vector2(clampf(hx, 44.0, 592.0), clampf(hy, 210.0, 330.0))
		_butterflies.append({
			"pos": home,
			"home": home,
			"vel": Vector2.ZERO,
			"color": bf_colors[i % bf_colors.size()],
			"phase": float(i) * 1.15
		})

func _update_wildlife(dt: float) -> void:
	if str(_state.get("scene_key", "")) != "overworld" or _state.is_empty():
		return
	_ensure_wildlife()
	var player: Vector2 = _finite_vec2(_state.get("player"), Vector2(-999, -999))
	var geom_var: Variant = _state.get("layout_geometry", {})
	var geom: Dictionary = geom_var if geom_var is Dictionary else {}
	var dike_top := float(geom.get("dike_top", 180.0))
	for crab: Dictionary in _crabs:
		var home: Vector2=crab.home
		var pos := Vector2(crab.x,crab.y)
		var dist := pos.distance_to(player)
		var flee := maxf(0.,float(crab.flee)-dt)
		var rest := maxf(0.,float(crab.rest)-dt)
		if dist<19. and flee<=0.:
			var away := 1. if pos.x>=player.x else -1.
			if pos.x<28. or pos.x>612.: away=-signf(pos.x-320.)
			crab.goal=clampf(pos.x+away*23.,12.,628.)
			flee=.88
			rest=0.
		elif rest<=0. and absf(float(crab.goal)-pos.x)<.45:
			# Pick a new feeding patch only after coming to a stop. The
			# sequence is seeded per animal and independent of the camera.
			crab.visit+=1
			var n := CoastPaint._hash(int(crab.visit),2,int(crab.seed))
			crab.goal=home.x-13.+float(n%27)
			rest=.78+(n/37)%22*.11
		var speed := 28. if flee>0. else 7.5+int(crab.seed)%5
		var desired := clampf((float(crab.goal)-pos.x)*6.,-speed,speed) if rest<=0. else 0.
		var vx := move_toward(float(crab.vx),desired,dt*(146. if flee>0. else 64.))
		pos.x=clampf(pos.x+vx*dt,12.,628.)
		# Leave the last few steps to the advancing wave. Never teleport
		# the crab across the foam or let it crawl onto the seawall.
		var low := _waterline(pos.x)+5.5
		var target := maxf(low,home.y+sin(pos.x*.26+home.y)*3.)
		pos.y=move_toward(pos.y,minf(target,dike_top-4.),dt*(13. if pos.y<low else 3.))
		crab.x=pos.x
		crab.y=pos.y
		crab.vx=vx
		crab.flee=flee
		crab.rest=rest
		crab.phase=fposmod(float(crab.phase)+absf(vx)*dt*.74,2.)
	for bf: Dictionary in _butterflies:
		var pos: Vector2 = _finite_vec2(bf.get("pos"), Vector2(160.0, 240.0))
		var home: Vector2 = _finite_vec2(bf.get("home"), pos)
		var vel: Vector2 = _finite_vec2(bf.get("vel"), Vector2.ZERO)
		if _season == 2:
			var phase := float(bf.get("phase", 0.0)) + dt * 2.1
			var lx_v := 6.5 + sin(phase * 1.1) * 5.0
			var ly_v := 7.0 + cos(phase * 1.7) * 2.5
			var away := pos - player
			if away.length() < 18.0:
				lx_v += signf(away.x if absf(away.x) > 0.1 else 1.0) * 14.0
			pos = Vector2(fposmod(pos.x + lx_v * dt - 24.0, 592.0) + 24.0, fposmod(pos.y + ly_v * dt - 200.0, 140.0) + 200.0)
			bf["pos"] = pos
			bf["phase"] = phase
		elif _season == 3:
			var phase := float(bf.get("phase", 0.0)) + dt * 1.8
			var sx_v := sin(phase * 0.8) * 3.5 + 2.0
			var sy_v := 9.5 + sin(phase * 1.4) * 1.5
			pos = Vector2(fposmod(pos.x + sx_v * dt - 24.0, 592.0) + 24.0, fposmod(pos.y + sy_v * dt - 200.0, 140.0) + 200.0)
			bf["pos"] = pos
			bf["phase"] = phase
		else:
			var phase := float(bf.get("phase", 0.0)) + dt * 2.4
			var target := home + Vector2(sin(phase * 0.9) * 14.0, cos(phase * 1.3) * 8.0)
			var away := pos - player
			var d := away.length()
			if d < 20.0:
				var escape := away.normalized() if d > 0.1 else Vector2(1.0, -0.5).normalized()
				vel = vel.lerp(escape * 34.0, clampf(dt * 8.0, 0.0, 1.0))
			else:
				var steer := (target - pos) * 1.6
				vel = vel.lerp(steer.limit_length(16.0), clampf(dt * 3.5, 0.0, 1.0))
			pos = Vector2(clampf(pos.x + vel.x * dt, 24.0, 616.0), clampf(pos.y + vel.y * dt, 200.0, 340.0))
			bf["pos"] = pos
			bf["vel"] = vel
			bf["phase"] = phase

func _draw_coastal_wildlife_ground(scene: String) -> void:
	if scene != "overworld" or _state.is_empty():
		return
	_ensure_wildlife()
	var vis_rect: Rect2 = _frame_vis_rect_tight.grow(16.0)
	var weather: String = str(_state.get("weather", "晴"))
	var rainy := weather.contains("雨")
	# Tidal sand crabs scurrying along dry sand flats
	if not rainy:
		for crab: Dictionary in _crabs:
			var cx: float = float(crab.get("x", 0.0))
			var cy: float = float(crab.get("y", 0.0))
			if not vis_rect.has_point(Vector2(cx, cy)):
				continue
			var alpha := smoothstep(.5,4.,cy-_waterline(cx))
			if alpha<=0.: continue
			var cp := Vector2(cx,cy)
			var stride := int(crab.phase)
			var rect := Rect2(cp-Vector2(3.5,3.5),Vector2(7,4.5))
			draw_rect(Rect2(cp-Vector2(2,.5),Vector2(4,1)),Color(.31,.24,.19,.26*alpha))
			draw_texture_rect(_art.shore_marks.sand_crab(stride,crab.shell),rect,false,Color(1.,1.,1.,alpha))
	# Periodic leaping sea fish + concentric foam ripple in open water
	for i: int in range(2):
		var fx := 188.0 if i == 0 else 448.0
		var wl := _waterline(fx)
		if wl < 32.0:
			continue
		var fy := clampf(wl * 0.52 + float(i) * 5.0, 12.0, wl - 12.0)
		var cycle := fposmod(_time + float(i) * 3.1, 6.4)
		var center := _snap_point(Vector2(fx + sin(floorf((_time + float(i) * 3.1) / 6.4) * 1.7) * 18.0, fy))
		if not vis_rect.has_point(center):
			continue
		if cycle < 0.55:
			var t := cycle / 0.55
			var arc_x := lerpf(-3.0, 3.0, t)
			var arc_y := -sin(t * PI) * 5.5
			var fp := _snap_point(center + Vector2(arc_x, arc_y))
			draw_rect(Rect2(fp - Vector2(1.5, 0.5), Vector2(3.0, 1.5)), Color("7ad1d8"))
			draw_rect(Rect2(fp - Vector2(1.0, 0.5), Vector2(1.5, 0.5)), Color("e6f8fa"))
			draw_rect(Rect2(fp + Vector2(-2.5, 0.0), Vector2(1.0, 1.0)), Color("559ea8"))
		elif cycle < 1.25:
			var rk := (cycle - 0.55) / 0.70
			var rw := 2.0 + rk * 6.5
			var alpha := (1.0 - rk) * 0.65
			draw_rect(Rect2(_snap_point(center + Vector2(2.5 - rw * 0.5, -0.5)), Vector2(_snap(rw), 1.0)), Color(0.90, 0.98, 0.99, alpha), false, PIXEL)
			if rk > 0.22:
				var rw_in := 1.5 + (rk - 0.22) * 4.5
				draw_rect(Rect2(_snap_point(center + Vector2(2.5 - rw_in * 0.5, -0.25)), Vector2(_snap(rw_in), PIXEL)), Color(0.92, 0.99, 1.0, alpha * 0.55), false, PIXEL)

func _draw_coastal_butterflies(scene: String) -> void:
	if scene != "overworld" or _state.is_empty():
		return
	var weather: String = str(_state.get("weather", "晴"))
	if weather.contains("雨") or weather.contains("风"):
		return
	var minute: float = float(_state.get("minute", 720.0))
	var night := maxf(smoothstep(1060.0, 1240.0, minute), 1.0 - smoothstep(300.0, 390.0, minute))
	if night >= 0.35:
		return
	_ensure_wildlife()
	var vis_rect: Rect2 = _frame_vis_rect_tight.grow(16.0)
	var bi: int = 0
	for bf: Dictionary in _butterflies:
		var raw_bp: Variant = bf.get("pos", Vector2.ZERO)
		if not _is_finite_vec2(raw_bp):
			bi += 1
			continue
		var bp: Vector2 = _snap_point(raw_bp as Vector2)
		if not vis_rect.has_point(bp):
			bi += 1
			continue
		var phase := float(bf.get("phase",0.))
		var light := 1.-smoothstep(.05,.35,night)
		if _season==2:
			var sway := sin(_time*2.7+phase)
			var col: Color=AUTUMN_LEAF_COLORS[bi%AUTUMN_LEAF_COLORS.size()]
			draw_rect(Rect2(bp-Vector2(1.,.5),Vector2(1.5,1.)),Color(col,.91*light))
			draw_rect(Rect2(bp+Vector2(-.5,sway*.48),Vector2(1.5,.5)),Color(col.lightened(.19),.79*light))
			draw_rect(Rect2(bp+Vector2(1.,sway*.48),Vector2(.5,.5)),Color(col.darkened(.3),light))
		elif _season==3:
			var flare := smoothstep(.1,.9,sin(_time*3.+phase))
			draw_rect(Rect2(bp,Vector2(PIXEL,PIXEL)),Color(Color("eef8ff"),light))
			draw_rect(Rect2(bp-Vector2(PIXEL,0),Vector2(1.5,PIXEL)),Color(Color("bfe2f7"),light*flare))
			draw_rect(Rect2(bp-Vector2(0,PIXEL),Vector2(PIXEL,1.5)),Color(Color("bfe2f7"),light*flare))
		else:
			var col: Color = bf.get("color",Color("fff0a6"))
			var fan := .5+.5*sin(_time*10.2+phase)
			var span := .48+1.20*fan
			# The body never changes position with the beat. Tapered wing
			# tips pivot out from the thorax and tuck back towards it.
			for side: int in [-1,1]:
				var edge := bp+Vector2(.25+side*span,-.8+.48*fan)
				var root := bp.x+.25
				draw_rect(Rect2(minf(root,edge.x),bp.y-.55,span,.85),Color(col,.91*light))
				draw_rect(Rect2(edge-Vector2(.26,.5),Vector2(.55,1.0)),Color(col.darkened(.32),.7*light))
				draw_rect(Rect2(edge-Vector2(.22+.5*side,.6),Vector2(.55,.55)),Color(col.lightened(.18),light))
				draw_rect(Rect2(root+side*span*.63-.35,bp.y+.27,.7,.5),Color(col,.73*light))
			draw_rect(Rect2(bp-Vector2(0,.5),Vector2(.5,1.5)),Color(.27,.18,.23,.86*light))
		bi += 1

func get_shake_offset() -> Vector2:
	if _shake_time <= 0.0 or _shake_duration <= 0.0:
		return Vector2.ZERO
	var k := clampf(_shake_time / _shake_duration, 0.0, 1.0)
	var mag := _shake_strength * k
	return Vector2(sin(_time * 95.0) * mag, cos(_time * 118.0) * mag * 0.75)

func spawn_popup(world_pos: Vector2, text: String, color: Color = Color("fff4d6"), big: bool = false) -> void:
	if text.is_empty() or not world_pos.is_finite():
		return
	if _popups.size() >= 18:
		_popups.pop_front()
	_fx_seq += 1
	var jitter_x := float((_fx_seq % 5) - 2) * 1.5
	_popups.append({
		"pos": world_pos + Vector2(jitter_x, 0.0),
		"text": text,
		"color": color,
		"big": big,
		"age": 0.0,
		"ttl": 1.05
	})
	if is_instance_valid(_popup_node) and _popup_node.is_inside_tree():
		_popup_node.visible = true
		_popup_node.queue_redraw()
	else:
		queue_redraw()

func spawn_burst(world_pos: Vector2, style: String) -> void:
	if not (is_finite(world_pos.x) and is_finite(world_pos.y)):
		return
	_fx_seq += 1
	var count := 8
	if style in ["water", "harvest", "pickup", "hit", "rock"]:
		count = 10
	elif style == "ko":
		count = 14
	elif style == "heart":
		count = 5
	elif style == "click":
		count = 1
	elif style == "ripple":
		count = 1
	elif style in ["step", "dust"]:
		count = 6
	elif style == "snow":
		count = 7
	for i: int in range(count):
		if _particles.size() >= 96:
			_particles.pop_front()
		var h := _hash(i + _fx_seq * 13, 37, 911)
		if style == "click":
			_particles.append({"style": "click", "pos": world_pos, "vel": Vector2.ZERO, "grav": 0.0, "color": Color("ffefc2"), "age": 0.0, "ttl": 0.36, "size": 1.0})
			continue
		if style == "ripple":
			_particles.append({"style": "ripple", "pos": world_pos, "vel": Vector2.ZERO, "grav": 0.0, "color": Color("7fe6dc"), "age": 0.0, "ttl": 0.56, "size": 1.0})
			continue
		var angle := (float(h % 360) / 180.0) * PI
		var speed := 12.0 + float((h >> 4) % 18)
		var vel := Vector2(cos(angle) * speed, sin(angle) * speed * 0.55 - 16.0)
		var grav := 58.0
		var ttl := 0.44 + float((h >> 7) % 15) * 0.015
		var sz := 1.0 if (i % 3 != 0) else 1.5
		var col := Color("c4925a")
		if style == "till":
			col = Color("8c5d36") if i % 2 == 0 else Color("c4925a")
		elif style == "water":
			col = Color("76d7ea") if i % 2 == 0 else Color("edfaff")
			vel.y -= 6.0
		elif style in ["harvest", "pickup"]:
			col = Color("ffe680") if i % 2 == 0 else Color("a8e274")
			grav = 24.0
			vel.y -= 8.0
		elif style in ["hit", "rock"]:
			col = Color("ffd573") if i % 3 == 0 else (Color("f48844") if style == "hit" else Color("a69e94"))
		elif style == "ko":
			col = Color("fff2a6") if i % 2 == 0 else Color("ff7b3b")
			speed += 8.0
			vel = Vector2(cos(angle) * speed, sin(angle) * speed * 0.7 - 20.0)
			ttl = 0.55
		elif style == "heart":
			col = Color("ff7fa0") if i % 2 == 0 else Color("ffb4c6")
			vel = Vector2(float((i % 3) - 1) * 6.5, -14.0 - float(i % 2) * 5.0)
			grav = -4.0
			ttl = 0.75
		elif style == "coin":
			col = Color("ffd859") if i % 2 == 0 else Color("fff4b0")
			vel = Vector2(cos(angle) * 14.0, -24.0 - float(h % 10))
			grav = 68.0
			ttl = 0.48
		elif style == "step":
			col = Color("efe4c8", 0.72) if i % 2 == 0 else Color("d8c5a0", 0.65)
			vel = Vector2(cos(angle) * speed * 0.55, sin(angle) * speed * 0.28 - 7.0)
			grav = 16.0
			ttl = 0.28 + float((h >> 7) % 10) * 0.012
			sz = 1.0
		elif style == "dust":
			col = Color("dce3e8", 0.78) if i % 2 == 0 else Color("a8b2bc", 0.70)
			vel = Vector2(cos(angle) * speed * 0.65, sin(angle) * speed * 0.32 - 8.0)
			grav = 18.0
			ttl = 0.30 + float((h >> 7) % 10) * 0.012
			sz = 1.0
		elif style == "snow":
			col = Color("f4faff") if i % 2 == 0 else Color("cbe1f2")
			vel = Vector2(cos(angle) * speed * 0.75, sin(angle) * speed * 0.40 - 10.0)
			grav = 26.0
			ttl = 0.36 + float((h >> 7) % 12) * 0.014
		_particles.append({"style": style, "pos": world_pos, "vel": vel, "grav": grav, "color": col, "age": 0.0, "ttl": ttl, "size": sz})

func _draw_particles() -> void:
	for pt: Dictionary in _particles:
		var p: Vector2 = _snap_point(pt.get("pos", Vector2.ZERO))
		var age: float = float(pt.get("age", 0.0))
		var ttl: float = maxf(0.01, float(pt.get("ttl", 0.45)))
		var k := clampf(age / ttl, 0.0, 1.0)
		var alpha := clampf(1.0 - maxf(0.0, (k - 0.55) / 0.45), 0.0, 1.0)
		var col: Color = pt.get("color", Color.WHITE)
		col.a *= alpha
		var style: String = str(pt.get("style", ""))
		if style == "click":
			var r := 2.0 + k * 6.5
			draw_rect(Rect2(_snap_point(p - Vector2(r, r * 0.55)), Vector2(_snap(r * 2.0), _snap(r * 1.1))), col, false, PIXEL)
			if k > 0.14:
				var inner_r := maxf(1.0, (k - 0.14) * 5.0)
				var inner_col := Color("fff8dc", col.a * 0.55)
				draw_rect(Rect2(_snap_point(p - Vector2(inner_r, inner_r * 0.55)), Vector2(_snap(inner_r * 2.0), _snap(inner_r * 1.1))), inner_col, false, PIXEL)
			if k < 0.35:
				draw_rect(Rect2(_snap_point(p - Vector2(PIXEL * 0.5, PIXEL * 0.5)), Vector2(1.0, 1.0)), Color("fffdf0", (1.0 - k / 0.35) * 0.85))
		elif style == "ripple":
			var r := 2.5 + k * 9.0
			draw_rect(Rect2(_snap_point(p - Vector2(r, r * 0.55)), Vector2(_snap(r * 2.0), _snap(r * 1.1))), col, false, PIXEL)
			if k > 0.16:
				var inner_r := maxf(1.5, (k - 0.16) * 7.5)
				var inner_col := Color("ffe88a", col.a * 0.72)
				draw_rect(Rect2(_snap_point(p - Vector2(inner_r, inner_r * 0.55)), Vector2(_snap(inner_r * 2.0), _snap(inner_r * 1.1))), inner_col, false, PIXEL)
			if k < 0.45:
				var ca := (1.0 - k / 0.45) * 0.90
				draw_rect(Rect2(_snap_point(p - Vector2(1.5, PIXEL * 0.5)), Vector2(3.0, PIXEL)), Color("fff7cf", ca))
				draw_rect(Rect2(_snap_point(p - Vector2(PIXEL * 0.5, 1.5)), Vector2(PIXEL, 3.0)), Color("fff7cf", ca))
		elif style == "heart":
			draw_rect(Rect2(p + Vector2(-1.5, -1.0), Vector2(1.0, 1.0)), col)
			draw_rect(Rect2(p + Vector2(0.5, -1.0), Vector2(1.0, 1.0)), col)
			draw_rect(Rect2(p + Vector2(-1.5, 0.0), Vector2(3.0, 1.0)), col)
			draw_rect(Rect2(p + Vector2(-0.5, 1.0), Vector2(1.0, 1.0)), col)
		else:
			var sz: float = float(pt.get("size", 1.0))
			draw_rect(Rect2(p, Vector2(sz, sz)), col)

func _draw_popups() -> void:
	_draw_popups_on(self)

func _draw_popups_on(canvas: CanvasItem) -> void:
	if not _framing and not _pickups.lines.is_empty():
		var feet:=_finite_vec2(_state.get("player"),Vector2.INF)
		_pickups.draw(canvas,_art,feet,_state,_herd_stage,not _popups.is_empty())
	if _font == null or _popups.is_empty():
		return
	var vis_rect: Rect2 = _visible_world_rect(48.0)
	for pop: Dictionary in _popups:
		var raw_pos: Variant = pop.get("pos")
		if not raw_pos is Vector2:
			continue
		var pos: Vector2 = raw_pos as Vector2
		if not is_finite(pos.x) or not is_finite(pos.y):
			continue
		var age: float = float(pop.get("age", 0.0))
		var ttl: float = maxf(0.01, float(pop.get("ttl", 1.05)))
		var k: float = clampf(age / ttl, 0.0, 1.0)
		var lift: float = (1.0 - (1.0 - k) * (1.0 - k)) * 12.0
		var alpha: float = clampf(1.0 - maxf(0.0, (k - 0.68) / 0.32), 0.0, 1.0)
		if alpha <= 0.01:
			continue
		var p: Vector2 = pos - Vector2(0.0, lift)
		if not vis_rect.has_point(p):
			continue
		var txt: String = str(pop.get("text", ""))
		if txt.is_empty():
			continue
		var is_big: bool = pop.get("big") is bool and pop.get("big") == true
		var col: Color = pop.get("color", Color("fff4d6"))
		col.a *= alpha
		var outline := Color(0.11, 0.06, 0.04, alpha * 0.94)
		_draw_world_crisp_text_on(canvas, p, txt, col, 2.0 if is_big else 1.0, true, true, outline, false)

func _draw_target_reticle(scene: String, canvas: CanvasItem) -> void:
	var prompt: Variant = _state.get("prompt", {})
	if not prompt is Dictionary:
		return
	var title: String = str(prompt.get("title", ""))
	if title.is_empty():
		return
	var tpos: Variant = prompt.get("pos")
	if not tpos is Vector2 or not is_finite((tpos as Vector2).x) or not is_finite((tpos as Vector2).y):
		return
	var p: Vector2 = _snap_point(tpos as Vector2)
	if scene == "overworld" and (p.x < 0.0 or p.x > 640.0 or p.y < 10.0 or p.y > 360.0):
		return
	var pulse := 0.5 + 0.5 * sin(_time * 5.2)
	var col := Color(1.0, 0.89, 0.45, 0.55 + pulse * 0.35)
	var kind: int = int(prompt.get("kind", -1))
	# A nearby animal already has two low corners on the moving sprite.
	# Do not leave a second set around its old position or the player's boots.
	if kind==35 and _state.get("husbandry") is Dictionary and int(_state.husbandry.get("focused_index",-1))>=0:
		return
	if scene=="coop":
		if kind==62: p+=NestShelf.INCUBATOR_OFFSET+Vector2(0.,-6.)
		elif kind==63: p+=NestShelf.FEEDER_OFFSET+Vector2(0.,-5.)
	if kind == 3 and scene == "overworld":
		p = _snap_point(_tidal_rock_center(tpos as Vector2)) - Vector2(0, 2.5)
	# Compact focus targets (InteractKind enum in src/World.hpp; excludes Elevator(60), DesertBus(72), GrandpaShrine(74)).
	var compact: bool = COMPACT_RETICLE_KINDS.has(kind)
	var expand := 0.0
	var rx := (6.5 if compact else 8.5) + expand
	var ry := (4.5 if compact else 6.0) + expand * 0.5
	var arm := 2.5
	# Four crisp pixel corner brackets around interactive focus (zero per-frame allocation).
	var shadow := Color(0.20, 0.12, 0.06, 0.45 + pulse * 0.15)
	_draw_corner_brackets(p, rx, ry, arm, col, shadow,canvas)

func set_world_hints(hints: Dictionary) -> void:
	_world_hints = hints.duplicate(true)

func flash_mob(mob_index: int) -> void:
	_mob_flash[mob_index] = 0.14

func _draw_world_bubbles(scene: String, canvas: CanvasItem) -> void:
	var beacon := Vector2.INF
	var has_beacon: bool = _world_hints.get("has_quest_beacon") is bool and _world_hints.get("has_quest_beacon") == true
	if scene == "overworld" and has_beacon:
		beacon = _snap_point(_place("board", Vector2(304, 252)) + Vector2(0.0, -21.0))
		var hrad := 7.5 + sin(_time * 4.2) * 1.0
		var center := beacon + Vector2(0.0, -0.5)
		canvas.draw_texture_rect(_ensure_glow_tex(), Rect2(center - Vector2.ONE * hrad, Vector2.ONE * (2.0 * hrad)), false, Color(1.0, 0.82, 0.32, 0.30))
		canvas.draw_rect(Rect2(beacon + Vector2(-3.0, -4.0), Vector2(6.0, 7.0)), Color("4a2a14"))
		canvas.draw_rect(Rect2(beacon + Vector2(-2.5, -3.5), Vector2(5.0, 6.0)), Color("ffd35c"))
		canvas.draw_rect(Rect2(beacon + Vector2(-0.5, -2.5), Vector2(1.0, 2.5)), Color("512e1c"))
		canvas.draw_rect(Rect2(beacon + Vector2(-0.5, 1.0), Vector2(1.0, 1.0)), Color("512e1c"))
	if _world_hints.is_empty():
		return
	var raw_talked: Variant = _world_hints.get("talked_npcs", {})
	var talked: Dictionary = raw_talked as Dictionary if raw_talked is Dictionary else {}
	var player: Vector2 = _finite_vec2(_state.get("player", Vector2.ZERO), Vector2.ZERO)
	_invitations.paint(canvas,_objects,player,talked,beacon)
