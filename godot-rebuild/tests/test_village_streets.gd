extends "test_tide_notes.gd"
## The bridge owns all coordinates. Exercise projection and occlusion with
## an actual fresh layout and the same images used by footsteps and plants.
const Lanes := preload("res://VillageStreets.gd")

func _check_lanes() -> void:
	var v = game.world_view
	var layout: Dictionary = game.state.layout_geometry
	var frozen := var_to_bytes(layout)
	var points: Dictionary = {}
	for mark: Dictionary in layout.landmarks: points[mark.id] = mark.pos
	var segs: Array[Dictionary] = v._road_segments(layout.roads)
	check(segs.size()>=layout.roads.size(),"all roads have a nonzero span")
	var raster := Lanes.new()
	var size := Vector2i(v._terrain.get_size())
	var land := Image.create(size.x,size.y,false,Image.FORMAT_RGB8)
	var mask := Image.create(size.x,size.y,false,Image.FORMAT_L8)
	var native := land.get_data()
	var seed_value := int(game.state.seed)
	var t0 := Time.get_ticks_usec()
	raster.paint(land,mask,segs,points,0,seed_value,layout.dike_top,false)
	print("ROAD_BAKE_MS ",(Time.get_ticks_usec()-t0)/1000.)
	var total := 0
	var segments := 0
	var covered := 0
	for line: Dictionary in segs:
		var steps := ceili(line.a.distance_to(line.b)*2.)
		var count := 0
		var paved := 0
		var name := str(line.id)
		for n: int in range(steps+1):
			var p: Vector2 = line.a.lerp(line.b,n/float(steps))
			if p.y<float(layout.dike_top) or p.x>=640. or p.y>=360.: continue
			var x := floori(2.*p.x)
			var y := floori(2.*p.y)
			count += 1
			if mask.get_pixel(x,y).r8!=255: continue
			if raster._field[x+y*size.x]>.05: continue
			if land.get_pixel(x,y) == Color.BLACK: continue
			paved += 1
		if count==0: continue
		segments += 1
		total += count
		covered += paved
		check(count==paved,"%s centreline holes %d" % [name,count-paved])
	check(covered==total and total>2000,"full coverage at native art resolution")
	check(raster.paved_pixels==v._paved_pixels,"footsteps and graphics use the same pavement")
	for p: Vector2 in [Vector2(125,226),Vector2(120,218),Vector2(273,299),Vector2(315,241),Vector2(386,247)]:
		check(v.is_hard_surface(p),"stone footfall "+str(p))
	for p: Vector2 in [Vector2(33,279),Vector2(94,286),Vector2(378,277),Vector2(566,287)]:
		check(not v.is_hard_surface(p),"soft footfall "+str(p))
	for court: Dictionary in Lanes.squares(points):
		var shape := Lanes.outline(court)
		check(Geometry2D.triangulate_polygon(shape).size()>=9,"chart outline is a filled polygon")
		check(Geometry2D.is_point_in_polygon(court.center,shape),"no hole in chart courtyard")
	check(not v._village_harbor_sites.is_empty(),"room for crates and nets")
	var edges: Array[PackedVector2Array] = v._coastal_farm_boundary()
	if check(edges.size()==5,"split north fence"):
		var gap := edges[1][0]-edges[0][-1]
		check(gap==Vector2(10,0),"open ten-unit gate")
		for path: Dictionary in layout.roads:
			if path.id=="farm_gate_link":
				check(is_equal_approx(path.points[-1].x,edges[0][-1].x+5.),"gate aligned with path")
	v._ensure_coastal_decor_visibility_cache(v._coastal_decoration_exclusions())
	var bounds: Array[Rect2] = v._facade_bounds(points)
	check(v._cached_visible_lamps.size()>=6,"street lighting remains present")
	for post: Vector2 in v._cached_visible_lamps:
		check(v._lamp_clear(post,bounds),"no obscured street lamp at "+str(post))
	check(not v._lamp_clear(Vector2(186,239),bounds),"shop counter blocks legacy misplaced light")
	var spring := land.get_data()
	var stone := raster.paved_pixels.duplicate()
	var fields := raster._field.duplicate()
	var winter := PackedByteArray()
	for season: int in [1,2,3,0]:
		land.fill(Color.BLACK)
		mask.fill(Color.BLACK)
		raster.paint(land,mask,segs,points,season,seed_value,layout.dike_top,false)
		check(raster.paved_pixels==stone and raster._field==fields,"stable route on season "+str(season))
		check((land.get_data()==spring)==(season==0),"deterministic tint "+str(season))
		if season==3: winter=land.get_data()
	check(winter!=native,"winter path visible")
	land.fill(Color.BLACK)
	raster.paint(land,mask,segs,points,0,seed_value,layout.dike_top,true)
	check(land.get_data()!=spring,"active greenhouse replaces worn trail")
	check(v._road_segments([null,{},{"points":[Vector2(INF,0),Vector2.ZERO],"width":5.},{"points":[Vector2.ONE,Vector2.ONE],"width":3.}]).is_empty(),"no malformed segments")
	check(var_to_bytes(layout)==frozen,"unchanged geometry")
	print("ROAD_LAYOUT names=",layout.roads.size()," segments=",segments," samples=",covered,"/",total," lamps=",v._cached_visible_lamps.size()," courts=",Lanes.squares(points).size())

func run() -> void:
	DirAccess.make_dir_recursive_absolute(data)
	await _start()
	game.bridge.new_game(20261106)
	game._refresh()
	await process_frame
	await process_frame
	_check_lanes()
	await _dispose()
	await create_timer(.56).timeout
	print("VILLAGE_STREETS checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
