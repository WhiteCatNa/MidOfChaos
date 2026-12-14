extends "test_art_contract.gd"
## Side furniture can end only at the inside face of the raised wall.
## Relighting, mirroring and changing rooms must preserve that limit.
const Bay := preload("res://RoomBays.gd")
const Trim := preload("res://RoomFittings.gd")
const Shell := preload("res://RoomPaint.gd")
const SIDES := {"home": 1, "shop": 2, "saloon": 2, "hall": 2, "museum": 3,
	"smith": 1, "joja": 1, "coop": 1, "barn": 2}

func _initialize() -> void:
	var rooms := Shell.new()
	var checked_bays := 0
	var materials := {}
	for scene: String in SIDES:
		var light := Bay.spill(scene)
		var trim := rooms._trim(scene)
		check(trim.get_size()==Vector2(320,200),scene+" trim stays at 2x")
		check(rooms._trim(scene)==trim,scene+" returns cached frame")
		for side: int in 2:
			var fitted := (int(SIDES[scene]) & (1 << side)) != 0
			check(Bay.used(scene,side)==fitted,scene+" chosen wall")
			if not fitted:
				check(light[side]==0. and light[side+2]==0.,scene+" other wall has no light")
				continue
			checked_bays += 1
			var art := Bay.new().bay(scene,side)
			check(art.get_size()==Vector2i(69,200),scene+" ends at pixel 16 or 303")
			var rect := art.get_used_rect()
			check(rect.position.y>0 and rect.end.y<=192,scene+" joined below ridge, above sill")
			check(rect.size.x>=46 and rect.size.y>=76,scene+" bay is visible")
			check(art.get_data()==Bay.new().bay(scene,side).get_data(),scene+" no random redraw")
			check((scene in ["home","museum"])==(light[side+2]>0.),scene+" only glazed bays let in the sky")
			check(absf(light[side]*2.-rect.get_center().y)<10.,scene+" centred light")
			var centre := roundi(light[side]*2.)
			var edge := 66 if side==0 else 2
			for y: int in range(centre-34,centre+34):
				check(art.get_pixel(edge,y).a8==255,scene+" continuous closed stile")
		for depth: int in [16,18,22,34]:
			var sill := Trim.new().steps(depth,scene)
			check(sill.get_size()==Vector2i(48,depth),scene+" unchanged exit width")
			for j: int in 4:
				for x: int in [18+2*j,29-2*j]:
					check(sill.get_pixel(x,3+j).to_rgba32()==Trim.IVORY.to_rgba32(),scene+" centred chevron")
			if depth==18: materials[hash(sill.get_data())]=true
	var glass := Bay.new().bay("museum",0)
	glass.flip_x()
	check(glass.get_data()==Bay.new().bay("museum",1).get_data(),"paired light wells face into the room")
	check(checked_bays==10 and materials.size()==7,"ten bays and seven entries")
	check(Bay.spill("greenhouse")==Vector4.ZERO and not Bay.used("mine",0),"other scenes stay independent")
	print("ROOM_BAYS bays=",checked_bays," checks=",checks," failures=",failures)
	quit(int(failures>0))
