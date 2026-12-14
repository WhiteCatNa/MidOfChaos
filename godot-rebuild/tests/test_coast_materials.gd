extends "test_art_contract.gd"
## Signifiers have to survive colour-blind play and screenshots with the HUD off.
func _initialize() -> void:
	var art := preload("res://Art.gd").new()
	var palette: Dictionary = {}
	for value: String in art.PIXEL_PALETTE:
		var color := Color(value)
		palette[(color.r8 << 16) | (color.g8 << 8) | color.b8] = true
	var paws := art.pet().get_image().get_region(Rect2i(7,21,10,3)).get_data()
	for tip: int in range(-2,3):
		for glance: int in range(-1,2):
			for blink: int in range(3):
				for ear: int in range(-1,2):
					var kitten := art.pet(tip,glance,blink,ear)
					check_pixels(kitten,"tabby",palette)
					check(kitten.get_size()==Vector2(32,24),"same cat canvas")
					var feet := kitten.get_image().get_region(Rect2i(7,21,10,3))
					check(feet.get_data()==paws and feet.get_used_rect().end.y==3,"planted paws")
	var skins: Array[PackedByteArray]=[]
	for way: String in ["market","foundry","bus"]:
		var sign := art.road_signpost(way)
		check_pixels(sign,way,palette)
		var picture := sign.get_image().get_data()
		check(picture not in skins,"different destination symbols")
		skins.append(picture)
	var yards := preload("res://VillageYards.gd").new()
	var homes := preload("res://CourtyardHouses.gd").new()
	for key: String in homes.SIZE:
		var porch := homes.texture(key,0)
		var snow := homes.texture(key,3)
		check(porch.get_image().get_size()==homes.SIZE[key] and porch.get_size()==snow.get_size(),key+" canvas")
		check(porch.get_image().get_used_rect()==snow.get_image().get_used_rect(),key+" roofline")
		check(porch.get_image().get_data()!=snow.get_image().get_data(),key+" winter roof")
	for lot: Array in yards.LOTS:
		var key: String=lot[0]
		var warm := yards.picture(key,1,false,true)
		var covered := yards.picture(key,1,true,false)
		check(warm!=null and warm.get_size()==covered.get_size(),key+" trade footprint")
		check(warm==yards.picture(key,1,false,true),key+" cached day")
		if key in ["linen","tailor","drying","trays","fish","lunch","market","kitchen","kiln","easel"]:
			check(warm.get_image().get_data()!=covered.get_image().get_data(),key+" wet or after hours")
	var stones: Array[PackedByteArray] = []
	for i: int in range(4):
		var rest: Texture2D = art.tidal_rock(false,i)
		var open: Texture2D = art.tidal_rock(true,i)
		for tex: Texture2D in [rest,open]:
			check_pixels(tex,"survey stone %d" % i,palette)
			var img := tex.get_image()
			check(img.get_size() == Vector2i(24,16), "stone footprint")
			check(img.get_data() not in stones,"distinct shore sprite")
			stones.append(img.get_data())
		check(rest.get_image().get_used_rect().size.y > open.get_image().get_used_rect().size.y,"stone exposes a different silhouette")
	var rows: Array[PackedByteArray] = []
	for stage: int in range(4):
		for f: int in range(6):
			var rack := art.kelp_rack(stage,f)
			check_pixels(rack,"rack %d/%d" % [stage,f],palette)
			check(rack.get_size()==Vector2(32,23),"rack footprint")
			var bytes := rack.get_image().get_data()
			if stage == 0:
				check(rack == art.kelp_rack(0,0),"unplanted rope has no simulated crop")
			else:
				check(bytes != art.kelp_rack(0,0).get_image().get_data(),"loaded rack")
			if f == 0:
				check(bytes not in rows,"growth changes native sprite")
				rows.append(bytes)
	var dimensions := {
		"home":Vector2i(92,88), "shop":Vector2i(98,88), "saloon":Vector2i(98,110),
		"boatyard":Vector2i(131,92), "coop":Vector2i(72,57), "barn":Vector2i(88,66),
		"hall":Vector2i(116,84), "museum":Vector2i(116,85), "smith":Vector2i(124,78),
		"joja":Vector2i(108,80), "movie":Vector2i(108,82), "greenhouse":Vector2i(90,76)
	}
	var street_art := {
		"shipping_bin":Vector2i(24,22), "notice_board":Vector2i(44,38), "lamp_post":Vector2i(22,33),
		"road_bench":Vector2i(26,17), "road_signpost":Vector2i(21,24), "mooring_bollard":Vector2i(15,15),
		"road_planter":Vector2i(16,16), "scarecrow":Vector2i(36,37), "travel_bus":Vector2i(96,56),
		"mine_entrance":Vector2i(92,68), "minecart_prop":Vector2i(34,28),
		"quarry_prop":Vector2i(18,20), "community_pond_tex":Vector2i(52,28)
	}
	for season: int in range(4):
		art.set_season(season)
		var awnings: Array[PackedByteArray]=[]
		for state: String in ["shop","shop_packed","shop_late"]:
			var front := art.building(state)
			check_pixels(front,state,palette)
			var door := front.get_image()
			check(door.get_size()==dimensions.shop and door.get_pixel(78,86).a8==255,"fixed shop sill")
			check(door.get_data() not in awnings,"readable trade hours")
			awnings.append(door.get_data())
		for key: String in dimensions:
			var tex := art.building(key)
			check_pixels(tex,key+" elevation "+str(season),palette)
			var img := tex.get_image()
			check(img.get_size()==dimensions[key],key+" half-unit size")
			if key!="boatyard":
				var door_x := roundi(img.get_width()*(.80 if key=="shop" else .50))
				check(img.get_pixel(door_x,img.get_height()-2).a8==255,key+" lit threshold stays on its interaction point")
		for key: String in street_art:
			var tex: Texture2D = art.call(key)
			check_pixels(tex,key+" "+str(season),palette)
			check(tex.get_image().get_size()==street_art[key],key+" native size")
			check(tex==art.call(key),key+" cached material")
		check(art.lamp_post().get_image().get_pixel(15,16).r8>=230,"light at wick")
		check(art.scarecrow().get_image().get_pixel(28,22).r8>=230,"scarecrow lantern")
	for key: String in dimensions:
		art.set_season(1)
		var summer := art.building(key).get_image()
		art.set_season(3)
		var winter := art.building(key).get_image()
		check(summer.get_used_rect() == winter.get_used_rect() and summer.get_size() == winter.get_size(),key+" silhouette")
		check((summer.get_data() == winter.get_data()) == (key == "greenhouse"),key+" glass or painted tile")
		var ok := true
		for y: int in range(summer.get_height()):
			for x: int in range(summer.get_width()):
				if winter.get_pixel(x,y).a8 != summer.get_pixel(x,y).a8: ok = false
		check(ok,key+" roof alpha")
		art.set_season(1)
		check(art.building(key).get_image().get_data()==summer.get_data(),key+" snow melts without stale cache")
	print("COAST_MATERIALS checks=",checks," failures=",failures)
	quit(1 if failures else 0)
