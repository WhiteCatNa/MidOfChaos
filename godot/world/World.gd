extends Node2D
## World — 640×360 TileMapLayer placeholder.
## Dike band around y=184 (row 11). Sand/flats north (y<184), town south (y>184).
## Tileset atlas generated at runtime if no PNG exists (tiny 128×16 ImageTexture, 8×16px tiles).
## No water shader here — handled by WaterOverlay.gd (other agent). No Stardew farm map.

const TILE := 16
const COLS := 40 # 640 / 16
const ROWS := 23 # ceil(360/16)=23 (368px covers 360)
const DIKE_ROW := 11 # y 176..192, centre 184
const ATLAS_COLS := 8

# atlas atlas_coords.x -> meaning
const T_SAND := 0 # upper dry sand
const T_FLATS := 1 # wet flats / tidal mud (near dike)
const T_DIKE := 2 # dike concrete/stone
const T_TOWN := 3 # town grass/soil
const T_ROAD := 4 # packed earth road
const T_SHOP_FLOOR := 5 # tackle-shop interior floor
const T_SHOP_WALL := 6 # tackle-shop wall/roof
const T_HOUSE := 7 # small house wall

# kept for Main.gd placeholder comparison: shop ~148,228 (3×2 tiles). Here 9,14 =144,224.
const SHOP_X := 9
const SHOP_Y := 14
const SHOP_W := 3
const SHOP_H := 2


func _ready() -> void:
	var layers := _collect_layers()
	if layers.is_empty():
		push_warning("World: no TileMapLayer children — building defaults")
		_create_default_layers()
		layers = _collect_layers()
	var tileset := _ensure_shared_tileset(layers)
	var sid := _ensure_atlas(tileset)
	_build_if_empty(layers, sid)


func _collect_layers() -> Array[TileMapLayer]:
	var out: Array[TileMapLayer] = []
	for c in get_children():
		if c is TileMapLayer:
			out.append(c as TileMapLayer)
	return out


func _create_default_layers() -> void:
	# Called only if tscn had no TileMapLayer (e.g. manual delete). Keeps world usable headless.
	var names := ["Ground", "Dike", "Town", "Buildings"]
	for n in names:
		if has_node(n):
			continue
		var l := TileMapLayer.new()
		l.name = n
		add_child(l)


func _ensure_shared_tileset(layers: Array[TileMapLayer]) -> TileSet:
	var tileset: TileSet = null
	for l in layers:
		if l.tile_set != null:
			tileset = l.tile_set
			break
	if tileset == null:
		# try load the .tres under world/ if present
		if ResourceLoader.exists("res://world/WorldTileset.tres"):
			var loaded := load("res://world/WorldTileset.tres")
			if loaded is TileSet:
				tileset = loaded as TileSet
		if tileset == null:
			tileset = TileSet.new()
		tileset.tile_size = Vector2i(TILE, TILE)
	for l in layers:
		if l.tile_set != tileset:
			l.tile_set = tileset
	tileset.tile_size = Vector2i(TILE, TILE)
	return tileset


func _make_atlas_texture() -> Texture2D:
	# If a baked atlas PNG exists, prefer it so artist can overwrite.
	for p in ["res://world/atlas.png", "res://world/world_atlas.png", "res://world/tiles.png"]:
		if ResourceLoader.exists(p):
			var t := load(p)
			if t is Texture2D:
				return t as Texture2D
	var w := TILE * ATLAS_COLS
	var h := TILE
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var cols: Array[Color] = [
		Color(0.851, 0.769, 0.604), # 0 sand light #D9C49A
		Color(0.757, 0.690, 0.541), # 1 flats wet #C1B08A
		Color(0.620, 0.590, 0.540), # 2 dike stone #9E968A
		Color(0.420, 0.530, 0.450), # 3 town grass muted
		Color(0.600, 0.580, 0.550), # 4 road
		Color(0.780, 0.690, 0.560), # 5 shop floor wood
		Color(0.620, 0.420, 0.320), # 6 shop wall
		Color(0.68, 0.65, 0.62), # 7 house
	]
	for i in cols.size():
		var c := cols[i]
		var x0 := i * TILE
		for x in range(x0, x0 + TILE):
			for y in range(TILE):
				img.set_pixel(x, y, c)
		# darker 1px bottom/right seam so grid visible
		var edge := c * 0.84
		edge.a = 1.0
		for x in range(x0, x0 + TILE):
			img.set_pixel(x, TILE - 1, edge)
		for y in range(TILE):
			img.set_pixel(x0 + TILE - 1, y, edge)
		# faint detail per tile type
		if i == T_SAND:
			# two speckles
			img.set_pixel(x0 + 4, 5, c * 0.92)
			img.set_pixel(x0 + 11, 10, c * 0.92)
		elif i == T_FLATS:
			# puddle hint: slightly darker diagonal
			img.set_pixel(x0 + 6, 6, c * 0.88)
			img.set_pixel(x0 + 7, 7, c * 0.88)
			img.set_pixel(x0 + 8, 8, c * 0.88)
		elif i == T_DIKE:
			# horizontal seam mid
			for x in range(x0 + 2, x0 + TILE - 2):
				img.set_pixel(x, 7, c * 0.80)
				img.set_pixel(x, 8, c * 1.06)
		elif i == T_ROAD:
			# centre dashed line
			for x in range(x0 + 2, x0 + TILE - 2):
				if (x % 4) < 2:
					img.set_pixel(x, 8, Color(0.92, 0.90, 0.78))
		elif i == T_SHOP_WALL:
			# roof ridge
			for x in range(x0, x0 + TILE):
				img.set_pixel(x, 2, c * 1.12)
	var tex := ImageTexture.create_from_image(img)
	return tex


func _ensure_atlas(tileset: TileSet) -> int:
	var tex := _make_atlas_texture()
	if tileset.get_source_count() == 0:
		var src := TileSetAtlasSource.new()
		src.texture = tex
		src.texture_region_size = Vector2i(TILE, TILE)
		src.use_texture_padding = false
		src.margins = Vector2i(0, 0)
		src.separation = Vector2i(0, 0)
		var sid := tileset.add_source(src)
		for i in ATLAS_COLS:
			if src.get_tile_at_coords(Vector2i(i, 0)) == Vector2i(-1, -1):
				if src.has_room_for_tile(Vector2i(i, 0), Vector2i(1, 1), 0, Vector2i(0, 0), 1):
					src.create_tile(Vector2i(i, 0))
		return sid
	# reuse first atlas source
	var atlas_id := -1
	for idx in tileset.get_source_count():
		var sid := tileset.get_source_id(idx)
		var src_any := tileset.get_source(sid)
		if src_any is TileSetAtlasSource:
			atlas_id = sid
			var src := src_any as TileSetAtlasSource
			src.texture = tex
			src.texture_region_size = Vector2i(TILE, TILE)
			src.use_texture_padding = false
			src.margins = Vector2i(0, 0)
			src.separation = Vector2i(0, 0)
			for i in ATLAS_COLS:
				if src.get_tile_at_coords(Vector2i(i, 0)) == Vector2i(-1, -1):
					if src.has_room_for_tile(Vector2i(i, 0), Vector2i(1, 1), 0, Vector2i(0, 0), 1):
						src.create_tile(Vector2i(i, 0))
			break
	if atlas_id == -1:
		var src2 := TileSetAtlasSource.new()
		src2.texture = tex
		src2.texture_region_size = Vector2i(TILE, TILE)
		src2.use_texture_padding = false
		atlas_id = tileset.add_source(src2)
		for i in ATLAS_COLS:
			src2.create_tile(Vector2i(i, 0))
	return atlas_id


func _build_if_empty(layers: Array[TileMapLayer], sid: int) -> void:
	var has_cells := false
	for l in layers:
		if l.get_used_cells().size() > 0:
			has_cells = true
			break
	if has_cells:
		return
	var by_name := {}
	for l in layers:
		by_name[l.name] = l
	var ground: TileMapLayer = by_name.get("Ground", layers[0] if layers.size() > 0 else null)
	var dike: TileMapLayer = by_name.get("Dike", ground)
	var town: TileMapLayer = by_name.get("Town", ground)
	var buildings: TileMapLayer = by_name.get("Buildings", town)
	# Safety: if fewer than 4 layers, reuse available ones.
	if ground == null or town == null:
		return

	# 1) Sand / flats north of dike (y 0 .. DIKE_ROW-1)
	# Upper 0..6 dry sand, 7..10 wet flats fading toward dike.
	for y in range(DIKE_ROW):
		var use := T_SAND if y <= 6 else T_FLATS
		for x in COLS:
			ground.set_cell(Vector2i(x, y), sid, Vector2i(use, 0))

	# scatter a couple of puddle variations in flats belt for liveliness
	var puddles: Array[Vector2i] = [Vector2i(6, 8), Vector2i(18, 9), Vector2i(31, 8), Vector2i(12, 10), Vector2i(25, 7)]
	for p in puddles:
		if p.y < DIKE_ROW:
			ground.set_cell(p, sid, Vector2i(T_FLATS, 0))

	# 2) Dike band around y=184 (row 11) — full width, 16px stone.
	for x in COLS:
		dike.set_cell(Vector2i(x, DIKE_ROW), sid, Vector2i(T_DIKE, 0))

	# 3) Town ground south of dike (rows DIKE_ROW+1 .. ROWS-1)
	for y in range(DIKE_ROW + 1, ROWS):
		for x in COLS:
			town.set_cell(Vector2i(x, y), sid, Vector2i(T_TOWN, 0))

	# 4) Decor overlay: roads, shop, town corner houses (on Buildings layer, above town)
	if buildings == null:
		return
	# vertical road — dike crossing down to shop (x = SHOP_X+1)
	var road_x := SHOP_X + 1
	for y in range(DIKE_ROW, 18):
		buildings.set_cell(Vector2i(road_x, y), sid, Vector2i(T_ROAD, 0))
	# horizontal road across town at y=17 (just below shop)
	var road_y := 17
	for x in range(5, 36):
		buildings.set_cell(Vector2i(x, road_y), sid, Vector2i(T_ROAD, 0))
	# small plaza tile at crossing
	buildings.set_cell(Vector2i(road_x, road_y), sid, Vector2i(T_ROAD, 0))

	# Tackle shop (渔具铺) 3×2 at (SHOP_X, SHOP_Y). North row wall, south row floor.
	# Coordinates match Main.gd placeholder ~148,228 but tile-aligned.
	for dx in SHOP_W:
		for dy in SHOP_H:
			var tx := SHOP_X + dx
			var ty := SHOP_Y + dy
			var t := T_SHOP_WALL if dy == 0 else T_SHOP_FLOOR
			buildings.set_cell(Vector2i(tx, ty), sid, Vector2i(t, 0))
	# door gap — keep floor but road leads to it (visual cue)
	buildings.set_cell(Vector2i(SHOP_X + 1, SHOP_Y + SHOP_H), sid, Vector2i(T_ROAD, 0))

	# Town corner: two tiny houses + yard in southeast (小镇一角)
	var houses: Array[Dictionary] = [
		{"x": 27, "y": 19, "w": 3, "h": 2},
		{"x": 33, "y": 20, "w": 2, "h": 2},
		{"x": 30, "y": 14, "w": 2, "h": 2},
	]
	for h in houses:
		for dx in int(h["w"]):
			for dy in int(h["h"]):
				var hx := int(h["x"]) + dx
				var hy := int(h["y"]) + dy
				buildings.set_cell(Vector2i(hx, hy), sid, Vector2i(T_HOUSE, 0))
	# tiny market stall / bench near road
	buildings.set_cell(Vector2i(20, 16), sid, Vector2i(T_HOUSE, 0))
	buildings.set_cell(Vector2i(21, 16), sid, Vector2i(T_HOUSE, 0))

	# ensure dike tile under road crossing stays visible — if buildings road overlaps dike,
	# dike layer already has stone underneath, buildings road is intentional overlay (gate).
