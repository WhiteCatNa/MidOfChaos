extends "test_art_contract.gd"
## Talk invitations share the scene's visibility and the fourteen
## unit interaction neighbourhood. No old head positions or delayed timers.
const Symbols := preload("res://TalkMarks.gd")
const Wardrobe := preload("res://VillagePeople.gd")

func actor(id: int, feet: Vector2, umbrella := false) -> Dictionary:
	var size := Vector2(20,20) if umbrella else Vector2(12,14)
	return {"villager":id,"feet":feet,"rect":Rect2(feet-Vector2(size.x*.5,size.y),size),"friend":id==1}

func _initialize() -> void:
	var symbols := Symbols.new()
	var art := preload("res://Art.gd").new()
	for heart: bool in [true,false]:
		var stamp := symbols.stamp(heart)
		check(stamp.get_size()==Vector2(14,11) and stamp==symbols.stamp(heart),"one cached stamp")
		var pix := stamp.get_image()
		check(pix.get_pixel(0,0).a8==0 and pix.get_pixel(6,10).a8==255,"bubble cut corners and tail")
		check(pix.get_pixel(6,5).to_rgba32()==(Symbols.BLUSH if heart else Symbols.DOT).to_rgba32(),"heart or dots")
	var feet := Vector2(210,248)
	var hero := feet+Vector2(0,9)
	var person := actor(1,feet)
	check(Symbols.layout([person],hero,{1:true},Vector2.INF).is_empty(),"already met today")
	check(Symbols.layout([person],hero+Vector2(0,25),{},Vector2.INF).is_empty(),"beyond earshot")
	var mark: Dictionary=Symbols.layout([person],hero,{},Vector2.INF).front()
	check(mark.heart and is_equal_approx(mark.alpha,1.),"alone in reach")
	check(Symbols.layout([person],hero,{},mark.at).front().alpha==0.,"don't cover the board")
	var roof := {"facade":"shop", "feet":feet+Vector2(0,10),"rect":Rect2(feet-Vector2(20,30),Vector2(40,40))}
	check(Symbols.layout([person,roof],hero,{},Vector2.INF).front().alpha==0.,"hidden behind a roof")
	for kind: String in ["rim","villager","counter_staff"]:
		var other := actor(3,mark.at+Vector2(0,8))
		other.erase("villager")
		other[kind]=3
		var blocked: Array=Symbols.layout([other,person],hero,{3:true},Vector2.INF)
		check(blocked.size()==1 and blocked.front().alpha==0.,kind+" face clear even after a chat")
	for covered: bool in [false,true]:
		var texture := art.villager(1,2,0,0,0,Wardrobe.Wear.UMBRELLA if covered else 0)
		var visitor := actor(1,feet,covered)
		var symbol: Dictionary=Symbols.layout([visitor],hero,{},Vector2.INF).front()
		var bottom: float=symbol.at.y+3.
		check(bottom<=feet.y-texture.get_height()*.5-.5,"tail clears the whole sprite including umbrella")
	var a := actor(0,feet+Vector2(-9,0))
	var b := actor(1,feet+Vector2(9,0))
	var previous := 0.
	for i: int in range(241):
		var x := feet+Vector2(i*.25-30.,5.)
		var total := 0.
		var first := 0.
		for hint: Dictionary in Symbols.layout([a,b],x,{},Vector2.INF):
			total+=hint.alpha
			if not hint.id: first=hint.alpha
		check(total>=0. and total<=1.00001,"one invitation at most in aggregate")
		if i>0: check(absf(previous-first)<.046,"continuous handover")
		if i==84: check(first>.99,"in front of first neighbour")
		if i==120: check(absf(first-.5)<.001,"equal distance independent of drawing order")
		if i==156: check(first<.01,"now beside second neighbour")
		previous=first
	print("TALK_MARKS checks=",checks," failures=",failures)
	quit(int(failures>0))
