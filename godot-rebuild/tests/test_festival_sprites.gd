extends "test_art_contract.gd"
func _initialize() -> void:
	var board := preload("res://FestivalPier.gd").new()
	var palette := {}
	for value: String in preload("res://Art.gd").PIXEL_PALETTE:
		var color := Color(value)
		palette[(color.r8 << 16) | (color.g8 << 8) | color.b8] = true
	var seen := {}
	for day: int in board.DAYS:
		for state: int in 3:
			var sprite: Texture2D = board.picture(day,state>0,state==2)
			var key := "festival day %d stage %d" % [day,state]
			check_pixels(sprite,key,palette)
			if not sprite: continue
			check(board.picture(day,state>0,state==2)==sprite,key+" cached")
			check(sprite.get_size()==Vector2(76,54) and sprite.get_image().get_used_rect().end.y==54,key+" fixed ground anchor")
			var code := sprite.get_image().get_data().hex_encode().sha256_text()
			check(not seen.has(code),key+" separate design")
			seen[code] = true
	check(board.picture(1,false,false)==null,"no event on arrival")
	for i: int in 3:
		check_pixels(board.lights.glow_chain(i),"lantern cord %d"%i,palette)
		check_pixels(board.lights.paper_light(i),"paper boat %d"%i,palette)
		for frame: int in 8:
			check_pixels(board.lights.jelly(i,frame),"moon jelly %d-%d"%[i,frame],palette)
	var seat := preload("res://DikeSeat.gd").new()
	var art := preload("res://Art.gd").new()
	var pose: Dictionary = seat.pose(art)
	check_pixels(pose.texture,"facing the water",palette)
	check(pose.texture.get_size()==Vector2(24,28) and pose.rim.get_size()==Vector2(26,30),"same foot and rim as walking")
	check(pose.texture != art.player(-PI/2.,0).texture and pose.texture == seat.pose(art).texture,"independent cached seated pose")
	print("FESTIVAL_SPRITES designs=",seen.size()," checks=",checks," failures=",failures)
	quit(1 if failures else 0)
