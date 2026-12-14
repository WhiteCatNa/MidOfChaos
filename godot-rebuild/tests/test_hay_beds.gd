extends "coast_journey.gd"
## The resting place survives outings without revealing a target or a product
## while its owner is elsewhere. Check both buildings via the real doors.
const Hay=preload("res://HayBeds.gd")
const Tag=preload("res://ProduceTag.gd")

func images() -> void:
	var hay:=Hay.new()
	var other:=Hay.new()
	var shapes:Dictionary={}
	for species:int in 10:
		for slot:int in 3:
			var mat:=hay.texture(species,slot)
			var pixels:=mat.get_image()
			var key:=pixels.get_data().hex_encode().sha256_text()
			check(not shapes.has(key),"individual beds")
			shapes[key]=true
			check(hay.clipped==0 and pixels.get_used_rect().has_area(),"stalks inside texture")
			check(mat==hay.texture(species,slot+3),"bounded cache")
			check(other.texture(species,slot).get_image().get_data()==pixels.get_data(),"stable across reload")
	check(hay.texture(10,1)==null and hay.texture(-1,0)==null and hay.texture(1,-1)==null,"reject unknown resident")
	check(hay._beds.size()==30,"three arrangements for each species")
	var tag:=Tag.new()
	for level:int in 3:
		var frame:=tag.paper(level)
		check(tag.clipped==0 and frame.get_size()==Vector2(18,18),"product frame inside pointer target")
		check(tag.paper(level)==frame,"reuse frame")
		var badge:=tag.seal(level)
		check((badge==null)==(level==0),"plain, silver, gold")
		if badge:check(badge.get_size()==Vector2(7,7) and tag.clipped==0,"small corner mark")
	check(tag.seal(1).get_image().get_data()!=tag.seal(2).get_image().get_data(),"distinct silver and gold marks")

func check_marks() -> void:
	var stage:RefCounted=game.world_view._herd_stage
	var rows:Array=snap().husbandry.animals
	for step:float in [.02,.02,.04,.06,.12,.25,.45,.75]:
		game.world_view.advance_time(step)
		for row:Dictionary in rows:
			for dir:float in [-1.,1.]:
				var edge:Vector2=stage.focus_edge(row,dir)
				var rect:=Rect2(edge-Vector2(2. if dir>0. else .5,2.),Vector2(3.5,3.5))
				for value:Rect2 in stage._bubbles.values():
					var bounds:=value.grow_individual(.5,1.,.5,1.)
					check(not rect.grow(.6).intersects(bounds),"selection clear of bobbing produce")
			for elapsed:float in [.12,.55,1.,1.4]:
				var pos:Vector2=stage.heart_tip(row,elapsed)
				var heart:=Rect2(pos-Vector2(2.5,1.),Vector2(5,3.5))
				for value:Rect2 in stage._bubbles.values():
					check(not heart.intersects(value.grow_individual(.5,1.,.5,1.)),"heart clear of bobbing produce")

func scenario()->void:
	images()
	var all:Dictionary={}
	for home:String in ["coop","barn"]:
		if not await go(home,home):return
		var current:Dictionary=snap().husbandry
		if not check(current.get("beds",[]).size()==5,"five permanent places in "+home):return
		all[home]=current.beds.duplicate(true)
		for row:Dictionary in current.animals:
			var place_:Dictionary=current.beds[row.index]
			check(place_.kind==row.kind and place_.pos==row.pos,"under its owner")
			check(not place_.has("epoch") and not place_.has("can_collect"),"not a target")
			if row.can_collect:
				check(row.quality==int(row.mood>=50)+int(row.mood>=80),"product grade from core")
			walk(row.pos)
			if row.kind==5:
				var label:Label=game.ui._husbandry_lines[3]
				check("银星" in label.text and "H" in label.text and "普通" in label.text,"inform before taking the egg")
				await key(KEY_H)
				await click(game.ui._animal_pet)
				await key(KEY_ESCAPE)
				game._refresh()
				check("银星虚空蛋" in label.text and "普通" not in label.text,"grade improves in the world")
			check_marks()
		if not await back():return
	walk(place("coop"))
	if not check(game.bridge.let_out_animals().ok,"open gates"):return
	game._refresh()
	check(not snap().husbandry.has("beds"),"no straw under outdoor animals")
	for a:Dictionary in snap().husbandry.animals:
		walk(a.pos)
		check_marks()
	for home:String in ["coop","barn"]:
		if not await go(home,home):return
		check(snap().husbandry.animals.is_empty() and snap().husbandry.beds==all[home],"empty places persist")
		for mat:Dictionary in all[home]:
			check(game.bridge.query_at(mat.pos).kind!=35,"no ghost interaction")
			check(game.world_view._herd_stage.hit(mat.pos,0.,false).is_empty(),"no ghost sprite")
		if not await back():return
	walk(place("barn"))
	check(game.bridge.bring_in_animals().ok,"bring everyone back")
	game._refresh()
	if not await go("barn","barn"):return
	check(snap().husbandry.beds==all.barn and snap().husbandry.animals.size()==5,"return to the same beds")
