extends SceneTree
## Independent livestock source/semantic/runtime contract. Run only after the
## integration owner freezes the resource set, Art/WorldView and real extension.
## Headless checks do not substitute for visible window or packaged art review.
const BASE := "res://assets/art/livestock-v1/"
const SPECIES := ["Chicken", "Duck", "Cow", "Goat", "BrownChicken", "VoidChicken", "Rabbit", "Sheep", "Pig", "Dinosaur"]
const NAMES := ["白鸡", "鸭", "牛", "山羊", "棕鸡", "虚空鸡", "兔", "绵羊", "猪", "恐龙"]
const PRODUCTS := ["Egg", "DuckEgg", "Milk", "Milk", "BrownEgg", "VoidEgg", "RabbitFoot", "Wool", "Truffle", "DinoEgg"]
const PRODUCT_IDS := {"Egg":51, "DuckEgg":70, "BrownEgg":71, "VoidEgg":72, "DinoEgg":73, "Milk":52, "Wool":53, "RabbitFoot":74, "Truffle":75}
const PRODUCT_INDEX := {"Egg":0, "DuckEgg":1, "BrownEgg":2, "VoidEgg":3, "DinoEgg":4, "Milk":5, "Wool":6, "RabbitFoot":7, "Truffle":8}
const SOURCE_SHA := {
	"animals-v1.png":"c0d1d739b9c4fa275b89636610513a6ffa56cc8dc328a7e77f1701ca068fe976",
	"products-v1.png":"ea9767ba66f974c8f1b8466f0ddfde8298dfc1a7a4657238b5bd904308841cea",
	"buildings-v1.png":"cce2f618bbad7755cd8cdf2b405405670b31b59fa52bce86244f0706dd769b45"
}
var checks := 0
var errors: Array[String] = []
var metadata: Dictionary = {}
var art: Object
var bridge: Object

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		errors.append(label)
		printerr("HUSBANDRY_ART_FAIL ", label)
	return ok

func pair(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))

func entry(group: String, key: String) -> Dictionary:
	var reference: Dictionary = metadata[group][key]
	return metadata.sources[reference.source].entries[int(reference.entry_index)]

func reviewed_source(filename: String) -> Image:
	# This test audits original bytes separately from the imported runtime texture.
	# Decode bytes explicitly; load_from_file(res://) emits an export warning.
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(BASE+filename)) != OK:
		return null
	return image

func source_contract() -> void:
	check(metadata.schema_version == 1, "reviewed schema version")
	check(metadata.world_units_per_native_pixel == 0.5, "shared half-world-unit pixel scale")
	check(metadata.alpha_threshold_for_measurement == 200, "reviewed hard-alpha threshold")
	check(metadata.sources.size() == 3, "three original atlases")
	for filename: String in SOURCE_SHA:
		var source: Dictionary = metadata.sources[filename]
		check(source.path == filename, filename + " source is local unchanged original")
		var path: String = BASE + filename
		check(FileAccess.get_sha256(path) == SOURCE_SHA[filename], filename + " matches independent reviewed SHA")
		check(source.sha256 == SOURCE_SHA[filename], filename + " metadata SHA matches reviewed source")
		var image := reviewed_source(filename)
		if not check(image != null and not image.is_empty(), filename + " image readable"):
			continue
		check(Vector2(image.get_size()) == pair(source.source_size), filename + " actual dimensions")
		check(source.rects.size() == source.entries.size(), filename + " rectangle/entry cardinality")
		var previous: Array[Rect2i] = []
		for i in range(source.entries.size()):
			var row: Dictionary = source.entries[i]
			var xywh: Array = row.source_rect_xywh
			var rect := Rect2i(int(xywh[0]), int(xywh[1]), int(xywh[2]), int(xywh[3]))
			check(row.index == i and source.rects[i] == xywh, filename + " exact indexed region")
			check(rect.has_area() and Rect2i(Vector2i.ZERO,image.get_size()).encloses(rect), filename + " complete in-bounds source region")
			check(row.source_ground_y_exclusive == rect.end.y, filename + " exclusive ground boundary")
			for other in previous:
				check(not rect.intersects(other), filename + " subjects have separate regions")
			previous.append(rect)

func semantic_contract() -> void:
	check(metadata.animals.size() == 10, "exactly ten AnimalKind mappings")
	check(metadata.products.size() == 9, "exactly nine actual product mappings")
	check(metadata.buildings.size() == 2, "two actual shelter mappings")
	for kind in range(10):
		var name: String = SPECIES[kind]
		var reference: Dictionary = metadata.animals[name]
		var row := entry("animals", name)
		check(reference.source == "animals-v1.png" and reference.entry_index == kind, name + " reviewed atlas position")
		check(reference.kind_id == kind and row.kind_id == kind and row.kind == name, name + " actual enum identity")
		check(row.label == NAMES[kind], name + " actual Chinese species")
		check(row.product_item_id_name == PRODUCTS[kind] and row.product_item_id == PRODUCT_IDS[PRODUCTS[kind]], name + " independent Core product mapping")
		var expected := Vector2(24,20) if kind in [0,1,4,5,6] else Vector2(32,28) if kind == 9 else Vector2(40,28)
		check(pair(row.native_canvas) == expected, name + " reviewed fixed canvas")
		check(pair(row.native_feet) == Vector2(expected.x/2,expected.y-1), name + " fixed sole pixel center")
		var rect: Array = row.source_rect_xywh
		var width := roundi(float(rect[2])*float(row.native_content_height)/float(rect[3]))
		check(width <= int(expected.x) and int(row.native_content_height) <= int(expected.y), name + " whole proportional subject fits canvas")
		check(row.pose == "single_idle_pose" and row.animation_ready == false, name + " single pose has no false animation claim")
	for name in PRODUCT_IDS:
		var reference: Dictionary = metadata.products[name]
		var row := entry("products", name)
		check(reference.source == "products-v1.png" and reference.entry_index == PRODUCT_INDEX[name], name + " reviewed product region")
		check(row.item_id_name == name and row.item_id == PRODUCT_IDS[name] and reference.item_id == PRODUCT_IDS[name], name + " actual ItemId")
		check(row.bridge_icon_code == PRODUCT_IDS[name]+20 and reference.bridge_icon_code == PRODUCT_IDS[name]+20, name + " actual Bridge icon code")
		check(pair(row.native_max_bounds) == Vector2(24,24) and pair(row.state_marker_max_bounds) == Vector2(12,12), name + " inventory and status bounds")
	for key in ["coop","barn"]:
		var reference: Dictionary = metadata.buildings[key]
		var row := entry("buildings", key)
		var expected := Vector2(48,37) if key == "coop" else Vector2(48,36)
		check(reference.source == "buildings-v1.png" and row.key == key, key + " actual shelter source")
		check(pair(row.native_size) == expected and pair(row.world_size) == expected*0.5, key + " fixed proportional building size")
		check(pair(row.native_max_bounds) == Vector2(48,48), key + " source has maximum bounds rather than square stretch")
		var door := Vector2(100,256) if key == "coop" else Vector2(100,288)
		check(pair(row.core_door_world) == door, key + " actual Core door")
		var rect: Array = row.source_rect_xywh
		var expected_x := (float(row.door_threshold_center_source_x)-float(rect[0]))/float(rect[2])*expected.x
		check(absf(pair(row.native_door_ground_anchor).x-expected_x)<0.001 and pair(row.native_door_ground_anchor).y==expected.y, key + " threshold anchor uses coordinate boundary")
		check(row.collision_status == "not_defined_by_art", key + " does not invent a second collision model")

func pixel_contract(texture: Texture2D, label: String, palette: Dictionary) -> void:
	if not check(texture != null, label + " runtime texture exists"):
		return
	var image: Image = texture.get_image()
	if not check(image != null and not image.is_empty(), label + " runtime pixels readable"):
		return
	image.convert(Image.FORMAT_RGBA8)
	var pixels := image.get_data()
	var binary := true
	var shared := true
	for i in range(0,pixels.size(),4):
		if pixels[i+3] != 0 and pixels[i+3] != 255:
			binary = false
		if pixels[i+3] == 255:
			var rgb: int = (int(pixels[i])<<16)|(int(pixels[i+1])<<8)|int(pixels[i+2])
			if not palette.has(rgb):
				shared = false
	check(binary, label + " opaque pixels have binary alpha")
	check(shared, label + " uses the shared project palette")
	check(image.get_used_rect().has_area(), label + " retains visible subject")

func fixed_canvas_mask(texture: Texture2D, row: Dictionary, label: String) -> void:
	# Independent alpha expectation from reviewed source coordinates and placement
	# contract. This does not call Art's private crop/resize/palette helpers.
	if not check(texture.get_size() == pair(row.native_canvas), label + " canvas dimensions permit exact alpha comparison"):
		return
	var source := reviewed_source("animals-v1.png")
	if source == null:
		check(false,label + " source bytes decode for exact alpha comparison")
		return
	var rect: Array = row.source_rect_xywh
	var cropped := source.get_region(Rect2i(int(rect[0]),int(rect[1]),int(rect[2]),int(rect[3])))
	cropped.convert(Image.FORMAT_RGBA8)
	var height := int(row.native_content_height)
	var width := roundi(float(rect[2])*height/float(rect[3]))
	cropped.resize(width,height,Image.INTERPOLATE_NEAREST)
	var subject := cropped.get_data()
	var actual := texture.get_image()
	actual.convert(Image.FORMAT_RGBA8)
	var bytes := actual.get_data()
	var canvas := pair(row.native_canvas)
	var offset := Vector2i(floori((canvas.x-width)/2),int(row.native_feet[1])+1-height)
	var matches := true
	for y in range(int(canvas.y)):
		for x in range(int(canvas.x)):
			var expected := 0
			if x >= offset.x and x < offset.x+width and y >= offset.y and y < offset.y+height:
				expected = 255 if subject[((y-offset.y)*width+x-offset.x)*4+3] >= 200 else 0
			if bytes[(y*int(canvas.x)+x)*4+3] != expected:
				matches = false
	check(matches, label + " whole subject uses reviewed nearest sampling and floor-centered fixed canvas")

func runtime_art_contract() -> void:
	var palette := {}
	for value: String in art.PIXEL_PALETTE:
		var color := Color(value)
		palette[(color.r8<<16)|(color.g8<<8)|color.b8] = true
	var animal_signatures: Array[PackedByteArray] = []
	for kind in range(10):
		var label: String = SPECIES[kind]
		var row := entry("animals",label)
		var sprite: Dictionary = art.livestock_animal(kind)
		if not check(sprite.has("texture") and sprite.has("canvas") and sprite.has("feet"), label + " actual helper structure"):
			continue
		var texture: Texture2D = sprite.texture
		pixel_contract(texture,label,palette)
		if texture == null:
			continue
		check(texture.get_size() == pair(row.native_canvas) and Vector2(sprite.canvas)==pair(row.native_canvas), label + " runtime keeps fixed canvas")
		check(sprite.feet == pair(row.native_feet)+Vector2(0,1), label + " pixel-index soles convert once to ground boundary")
		check(texture.get_image().get_used_rect().end.y-1 == int(row.native_feet[1]), label + " opaque soles meet fixed baseline")
		fixed_canvas_mask(texture,row,label)
		var bytes: PackedByteArray = texture.get_image().get_data()
		check(not animal_signatures.has(bytes), label + " actual species has its own image")
		animal_signatures.append(bytes)
		check(art.livestock_animal(kind).texture == texture, label + " stable cached texture")
		for season in range(4):
			art.set_season(season)
			check(art.livestock_animal(kind).texture.get_image().get_data()==bytes, label + " seasons preserve pose and feet")
	var product_signatures: Array[PackedByteArray] = []
	for name in PRODUCT_IDS:
		var icon: int = PRODUCT_IDS[name]+20
		var texture: Texture2D = art.livestock_product(icon)
		pixel_contract(texture,name,palette)
		if texture == null:
			continue
		var rect: Array = entry("products",name).source_rect_xywh
		var scale := minf(24.0/float(rect[2]),24.0/float(rect[3]))
		check(texture.get_size()==Vector2(roundi(float(rect[2])*scale),roundi(float(rect[3])*scale)), name + " full region fits inventory with preserved aspect")
		var bytes: PackedByteArray = texture.get_image().get_data()
		check(not product_signatures.has(bytes), name + " product is not a shared placeholder")
		product_signatures.append(bytes)
		var inventory_texture: Texture2D = art.item(icon)
		check(inventory_texture != null and inventory_texture.get_image().get_data()==bytes, name + " inventory resolves actual product helper")
	for key in ["coop","barn"]:
		var sprite: Dictionary = art.livestock_building(key)
		var row := entry("buildings",key)
		if not check(sprite.has("texture") and sprite.has("anchor"), key + " actual building helper structure"):
			continue
		var texture: Texture2D = sprite.texture
		pixel_contract(texture,key,palette)
		if texture == null:
			continue
		check(texture.get_size()==pair(row.native_size), key + " both native dimensions are bounded")
		check(absf(float(sprite.anchor)*texture.get_width()-pair(row.native_door_ground_anchor).x)<0.001, key + " runtime anchor meets reviewed doorway")
		var top_left := pair(row.core_door_world)-Vector2(texture.get_width()*float(sprite.anchor),texture.get_height())*0.5
		var snapped := Vector2(roundf(top_left.x*2)/2,roundf(top_left.y*2)/2)
		check(snapped == (Vector2(88.5,237.5) if key=="coop" else Vector2(88,270)), key + " doorway geometry stays on world pixel grid")
	for invalid in [-1,10,4294967296]:
		check(art.livestock_animal(invalid).is_empty(), "invalid species returns no placeholder")
	check(art.livestock_building("absent").is_empty(), "invalid building returns no placeholder")
	for invalid in [-1,0,999999]:
		check(art.livestock_product(invalid)==null, "invalid product returns no placeholder")

func walk(goal: Vector2) -> bool:
	var route: Array = bridge.path_to(goal)
	if not check(not route.is_empty(), "actual route to " + str(goal)):
		return false
	for target in route:
		var reached := false
		for i in range(400):
			if bridge.snapshot().player.distance_to(target)<0.05:
				reached = true
				break
			bridge.move_towards(target,0.025)
		if not check(reached, "actual route waypoint reached"):
			return false
	bridge.move(Vector2.ZERO,0.025)
	return check(bridge.snapshot().player.distance_to(goal)<0.1, "actual route target reached")

func bridge_contract() -> void:
	bridge.new_game(20261106)
	for key in ["coop","barn"]:
		var door := Vector2.ZERO
		var found := false
		for place in bridge.snapshot().places:
			if place.key==key:
				found = true
				door = place.pos
				break
		var expected_coastal := Vector2(112,286) if key == "coop" else Vector2(140,310)
		check(found and door == expected_coastal, key + " live Coastal landmark exposes expected doorway")
		check(found and bridge.can_walk(door), key + " actual doorway remains walkable")
		if not walk(door):
			return
		var query: Dictionary = bridge.query_at(door)
		check(query.title==("鸡舍" if key=="coop" else "牲口棚"), key + " actual door Query")
		check(bridge.interact().ok and bridge.snapshot().scene_key==key, key + " actual door enters correct room")
		var before := JSON.stringify(bridge.snapshot())
		var data: Dictionary = bridge.husbandry_data()
		for animal in data.animals:
			var kind: int = animal.kind
			check(animal.name==NAMES[kind] and animal.product_id==PRODUCT_IDS[PRODUCTS[kind]], "actual herd species/product agrees with independent atlas map")
			check(animal.product_icon==PRODUCT_IDS[PRODUCTS[kind]]+20, "actual herd icon agrees with inventory mapping")
			check(art.livestock_product(animal.product_icon)!=null, "actual herd product has runtime art")
			check(bridge.query_at(animal.pos).title==animal.name, "actual animal Query matches semantic art")
		for facility in data.facilities:
			check(facility.center_is_target and bridge.query_at(facility.pos).kind==facility.kind, "actual facility remains accessible at art position")
		check(before==JSON.stringify(bridge.snapshot()), "art mapping and queries preserve gameplay")
		if not walk(Vector2(80,88)):
			return
		check(bridge.interact().ok and bridge.snapshot().scene_key=="overworld", key + " visible-room contract preserves actual exit")

func run() -> void:
	var output := OS.get_environment("MOC_HUSBANDRY_ART_TEST_DIR")
	if output.is_empty() or not output.is_absolute_path():
		printerr("Set MOC_HUSBANDRY_ART_TEST_DIR to an isolated absolute directory")
		quit(2)
		return
	var decoded = JSON.parse_string(FileAccess.get_file_as_string(BASE+"regions.json"))
	if not check(decoded is Dictionary,"actual livestock manifest readable"):
		quit(2)
		return
	metadata = decoded
	check(FileAccess.get_sha256(BASE+"regions.json")=="bad131e0491525d890b263a98d2c3414d35cb59afc8a1f8cfbd4ba64cbdbe95c","manifest matches frozen resource contract")
	source_contract()
	semantic_contract()
	var script = load("res://Art.gd")
	if script == null:
		quit(2)
		return
	art = script.new()
	bridge = ClassDB.instantiate("TideGameBridge")
	if not check(bridge != null,"actual integration extension loads"):
		quit(2)
		return
	runtime_art_contract()
	bridge_contract()
	var result := {"scope":"headless Art/source/native-geometry/Bridge-query contract; no visible renderer/window/PCK", "checks":checks,"failures":errors.size(),"errors":errors,"animal_animation":"single idle pose only"}
	var report := FileAccess.open(output.path_join("art-result.json"),FileAccess.WRITE)
	if report == null:
		quit(2)
		return
	report.store_string(JSON.stringify(result,"  ")+"\n")
	report.close()
	print("HUSBANDRY_ART_RESULT ",JSON.stringify(result))
	bridge = null
	art = null
	quit(0 if errors.is_empty() else 1)
