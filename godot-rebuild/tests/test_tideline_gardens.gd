extends "test_art_contract.gd"
## Run against either a project or the signed PCK. Check native pixels,
## dry sand anchors, seasonal gardens and the same masks as player input.
var art := preload("res://Art.gd").new()
var palette := {}

func _digest(texture: Texture2D) -> String:
	return texture.get_image().get_data().hex_encode().sha256_text()

func _shore() -> void:
	var signs := {}
	for icon: int in [3,4,6,7,44,45,46,49,52]:
		for cut: int in 4:
			var bit := art.shore_marks.salvage(icon,cut)
			check_pixels(bit,"salvage %d/%d"%[icon,cut],palette)
			check(bit.get_size()==Vector2(20,13),"compact pick "+str(icon))
			check(bit==art.shore_marks.salvage(icon,cut+4),"bounded pick cache")
			if cut==0:
				var mark := _digest(bit)
				check(not signs.has(mark),"salvage readable by shape")
				signs[mark]=true
	check(art.shore_marks.salvage(-1,0)==null,"unknown item uses inventory fallback")
	for cut: int in 4:
		check_pixels(art.shore_marks.hollow(cut),"tide hollow",palette)
		for flake: int in 4:
			check_pixels(art.shore_marks.fragment(flake,cut),"fragment",palette)
	for shape: int in 12:
		check_pixels(art.shore_marks.line_remnant(shape),"wrack line",palette)
	for coat: int in 3:
		var a := art.shore_marks.sand_crab(0,coat)
		var b := art.shore_marks.sand_crab(1,coat)
		check_pixels(a,"sand crab",palette)
		check(_digest(a)!=_digest(b),"alternating steps")
		var box := Rect2i(0,0,14,6)
		check(a.get_image().get_region(box).get_data()==b.get_image().get_region(box).get_data(),"crab body stays level")
	for key: int in [0,211,20261106]:
		var dry := {}
		for item: Dictionary in art.coastal_flats_patches([2.,2.],2.,key,184.,640.,[]):
			dry[item.pos]=item
		check(dry.size()==24,"complete dry strand")
		var reserved := Rect2(dry.keys()[0]-Vector2(4,2),Vector2(8,4))
		for level: float in [15.,54.,82.,111.,137.,165.,181.]:
			var exposed := art.coastal_flats_patches([level,level],level,key,184.,640.,[reserved])
			for item: Dictionary in exposed:
				check(dry.has(item.pos) and dry[item.pos].kind==item.kind,"incoming tide never drags wrack")
				check(not reserved.intersects(Rect2(item.pos-Vector2(4,2),Vector2(8,4))),"dig site clearance")
				check(item.pos.y>=level+3. and item.opacity<=dry[item.pos].opacity,"emergence opacity")
			if level==181.: check(exposed.is_empty(),"high tide covers fragments")

func _spawned_salvage() -> void:
	# Exercise the real inventory-to-world mapping. Art keys alone cannot
	# catch a bridge change that silently falls back to a floating bag icon.
	var bridge := TideGameBridge.new()
	var found := {}
	for seed_value: int in [20261106,20261109,20261113,20261117,20261118,20261121]:
		bridge.new_game(seed_value)
		for i: int in 1670: bridge.tick(.05)
		for bit: Dictionary in bridge.snapshot().drift:
			var code: int=bit.icon
			var cut := posmod(roundi(bit.pos.x)+roundi(bit.pos.y),4)
			var tex := art.shore_marks.salvage(code,cut)
			check(tex!=null and tex.get_size()==Vector2(20,13),"washed ashore "+str(code))
			found[code]=true
	for cut: int in 4:
		check(art.shore_marks.salvage(7023,cut)==art.shore_marks.salvage(4,cut),"driftwood on sand")
		check(art.shore_marks.salvage(7032,cut)==art.shore_marks.salvage(52,cut),"gull on sand")
	check(found.size()>=9,"all nine kinds delivered by tide")

func _plots() -> void:
	var shapes := {}
	for kind: int in 5:
		for stage: int in 4:
			for cut: int in 4:
				var gear := art.tidal_plot(kind,stage,cut,0)
				check_pixels(gear,"plot %d/%d"%[kind,stage],palette)
				check(gear.get_size()==Vector2(32,23),"fixed plot extent")
				check(gear==art.tidal_plot(kind,stage,cut+4,6),"cyclic growth cache")
				if stage==0 or kind!=2:
					check(gear==art.tidal_plot(kind,stage,cut,3),"only planted kelp sways")
				if cut==0:
					var sig := _digest(gear)
					check(not shapes.has(sig),"readable gear and stage %d/%d"%[kind,stage])
					shapes[sig]=true
	check(art.tidal_plot(-1,0,0,0)==null and art.tidal_plot(5,0,0,0)==null,"unknown gear")

func _gardens() -> void:
	var ink := preload("res://OrchardInk.gd").new()
	var touch := preload("res://VillageTouch.gd").new()
	var yards := preload("res://VillageYards.gd").new()
	var state := TideGameBridge.new()
	state.new_game(20261106)
	var contour: Array[PackedVector2Array]=[]
	for body: Dictionary in state.snapshot().layout_geometry.water_bodies:
		if body.id=="lake": contour=art.coastal_polygon_rows(body.polygon,1.)
	check(contour.size()==32,"actual south pond")
	if contour.size()!=32: return
	var seasons := {}
	var young := {}
	for q: int in 4:
		art.set_season(q)
		check(art.pools._garden(contour,q),"pond follows bridge geometry")
		check(art.pools._south!=null and art.pools._quarter==q,"cached bank season")
		var sig := _digest(art.pools._south)
		check(not seasons.has(sig),"seasonal rushes and ice")
		seasons[sig]=true
		for fleck: Vector3 in art.pools._sparkles:
			var point: Vector2=art.pools._origin+Vector2(fleck.x,fleck.y)*.5
			var span := contour[floori(point.y-312.)]
			check(point.x>=span[0].x and point.x+fleck.z*.5<=span[1].x,"glint inside water")
		var base := art.pools.basin(q)
		var raised := art.pools.basin(q,true)
		check_pixels(base,"fishpond",palette)
		check_pixels(raised,"upgraded fishpond",palette)
		check(base==art.community_pond_tex() and _digest(base)!=_digest(raised),"upgraded inlet and step")
		check_pixels(yards.picture("stop",q),"bus timetable",palette)
		var plans := {}
		for kind: int in 6:
			var plan := art.machine_plan(kind)
			check_pixels(plan,"plan %d"%kind,palette)
			check(plan.get_size()==Vector2(26,16) and plan==art.machine_plan(kind),"inside site click area")
			var symbol := _digest(plan)
			check(not plans.has(symbol),"distinct work signs")
			plans[symbol]=true
		for step: int in 3:
			for variety: int in 4:
				var tree := ink.young(q,step,variety)
				var size := tree.get_size()*.5
				check(size==[Vector2(5,5),Vector2(8,8),Vector2(12,13)][step],"sapling hit rectangle")
				check(tree==ink.young(q,step,variety),"stable young tree mask")
				var bark := _digest(tree)
				check(not young.has(bark),"individual young tree %d/%d/%d"%[q,step,variety])
				young[bark]=true
				var obj := {"texture":tree,"rect":Rect2(Vector2.ZERO,size)}
				check(touch._is_ink(obj,Vector2(size.x*.5,size.y-1.)),"trunk or mound can be clicked")
				check(not touch._is_ink(obj,Vector2.ZERO),"clear corner")
	var broken := contour.duplicate()
	broken[0]=PackedVector2Array()
	check(not art.pools._garden(broken,0),"empty scan line uses fallback")
	broken[0]=PackedVector2Array([Vector2(268,312.5),Vector2(288,312.5)])
	check(not art.pools._garden(broken,0),"unrelated contour uses fallback")
	check(ink.young(0,3,0)==null and art.machine_plan(6)==null,"invalid stages have no placeholder")

func _initialize() -> void:
	for value: String in art.PIXEL_PALETTE:
		var c := Color(value)
		palette[(c.r8<<16)|(c.g8<<8)|c.b8]=true
	_shore()
	_spawned_salvage()
	_plots()
	_gardens()
	print("TIDELINE_GARDENS checks=",checks," failures=",failures)
	quit(1 if failures else 0)
