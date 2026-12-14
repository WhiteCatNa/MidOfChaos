extends "test_art_contract.gd"
## The same legs should land on the same pixels in the cold or under a
## canopy. Test the exported frame, after palette reduction and caching.
const Wardrobe=preload("res://VillagePeople.gd")
const Motion=preload("res://VillageMotion.gd")

func _initialize() -> void:
	var street:=preload("res://Art.gd").new()
	var palette:Dictionary={}
	for value:String in street.PIXEL_PALETTE:
		var tone:=Color(value)
		palette[(tone.r8<<16)|(tone.g8<<8)|tone.b8]=true
	var tested:=0
	for id:int in 18:
		var rain:=Wardrobe.dressed(id,0,2)
		var wind:=Wardrobe.dressed(id,2,4)
		var snow:=Wardrobe.dressed(id,3,2)
		check(Wardrobe.dressed(id,0,1)==0,"cloudy without gear")
		check(rain in [1,2] and wind==1 and snow==3,"high wind and winter "+str(id))
		var wear:Array[int]=[wind,snow]
		if rain!=wind: wear.append(rain)
		for face:int in 3:
			for phase:int in 17:
				var original:=street.villager(id,face,phase).get_image()
				var sole:=original.get_region(Rect2i(0,24,24,4)).get_data()
				for gear:int in wear:
					var width:=40 if gear==2 else 24
					var height:=40 if gear==2 else 28
					var texture:=street.villager(id,face,phase,0,0,gear)
					var pic:=texture.get_image()
					check_pixels(texture,"outdoor "+str(id),palette)
					check(pic.get_size()==Vector2i(width,height),"wardrobe size")
					check(pic.get_used_rect().end.y==height,"ground contact")
					var now:=pic.get_region(Rect2i((width-24)/2,height-4,24,4))
					check(now.get_data()==sole,"unchanged boots %s %s %s %s"%[id,face,phase,gear])
					check(texture==street.villager(id,face,phase,0,0,gear),"pose reused")
					tested+=1
			for old:int in Wardrobe.Gesture.values():
				var current:=Motion.in_weather(rain,old)
				check(current not in [Wardrobe.Gesture.READ,Wardrobe.Gesture.SHADE,Wardrobe.Gesture.PAGE],"paper kept dry")
				if rain==2:
					check(current not in [Wardrobe.Gesture.WAVE,Wardrobe.Gesture.CARRY,Wardrobe.Gesture.CAST],"one hand on shaft")
				var image:=street.villager(id,face,0,current,0,rain).get_image()
				check(image.get_used_rect().end.y==image.get_height(),"action keeps ground")
	print("DRESS frames=",tested," checks=",checks," failures=",failures)
	quit(int(failures>0))
