extends SceneTree
const Art = preload("res://Art.gd")
const BASE := "res://assets/art/livestock-motion-v1/"
const EXPECTED := ["a32af659d6c7b915da8f4942e5d096e10d08e90aec6c235f409b9581414eb6cf","0c87ac699f8a6a07f6b2e68e3993fb644ee4ce5b12c8f9581656700883478aab","c158c4e0fed3a57e34d3996ccf4c7a0cea7a7f692072f344c90a2ee7eff5ad1e","bc8841ef94039d1c3315c97b87ab1b1e5ecdc3ae06005fbce7a8c96dc1f0ec24","a999924872ee030965d07bbd87df0e639d160c04b369527fa636e79ea6b15485","0488285b469ef9d0becc02e5820dffff5db5472118102a4370278be9be1382af"]
var checks := 0
var failures: Array[String] = []
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		printerr("MOTION_READER_FAIL ",label)
func hash_pixels(image: Image) -> String:
	var data := image.get_data()
	for k in range(0,data.size(),4):
		if data[k+3] == 0:
			for j in range(3): data[k+j] = 0
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(data)
	return context.finish().hex_encode()
func run() -> void:
	var art := Art.new()
	if OS.get_environment("MOC_MOTION_PACKED_NO_RAW") == "1":
		check(not FileAccess.file_exists(BASE+"chicken-front-six-frames.png"),"pack deliberately omits raw PNG")
	var negative := OS.get_environment("MOC_MOTION_EXPECT_ERROR")
	if not negative.is_empty():
		check(art.chicken_motion_frame("idle",0)==null,"missing/bad resource returns null")
		check(art.chicken_motion_metadata().is_empty(),"bad metadata empty")
		check(art.chicken_motion_status()=={"ok":false,"error":negative},"controlled error reason")
		finish()
		return
	check(art.chicken_motion_frame("unknown",0)==null,"unknown state")
	for state in ["idle","walk"]:
		check(art.chicken_motion_frame(state,-1)==null,"negative frame")
		check(art.chicken_motion_frame(state,2 if state=="idle" else 4)==null,"out of range frame")
	check(not art._chicken_motion_loaded,"invalid input does not load")
	var images: Array[Image] = []
	for i in range(6):
		var state := "idle" if i<2 else "walk"
		var frame := i if i<2 else i-2
		var texture: Texture2D = art.chicken_motion_frame(state,frame)
		check(texture!=null,"valid frame texture")
		if texture==null: continue
		check(texture.get_size()==Vector2(24,20),"fixed native canvas")
		check(texture==art.chicken_motion_frame(state,frame),"cached frame instance")
		var image := texture.get_image()
		images.append(image)
		check(hash_pixels(image)==EXPECTED[i],"independent accepted RGBA frame hash "+str(i))
		check(image.get_used_rect()==Rect2i(4,1,16,19),"complete common silhouette bounds")
	check(art.chicken_motion_status()=={"ok":true,"error":""},"successful load status")
	var meta: Dictionary = art.chicken_motion_metadata()
	check(meta.get("native_canvas")==Vector2i(24,20),"metadata canvas")
	check(meta.get("native_feet")==Vector2(12,19) and meta.get("feet")==Vector2(12,20),"pixel versus boundary feet")
	check(meta.get("world_pixel_size")==0.5 and meta.get("direction")=="south","world scale and direction")
	check(meta.get("idle_count")==2 and meta.get("walk_count")==4,"state counts")
	meta["feet"]=Vector2.ZERO
	check(art.chicken_motion_metadata().feet==Vector2(12,20),"metadata caller cannot mutate reader")
	if images.size()==6:
		for i in range(2,6):
			check(images[i].get_region(Rect2i(0,0,24,17)).get_data()==images[0].get_region(Rect2i(0,0,24,17)).get_data(),"walk body exact "+str(i))
		var legs: Array[PackedByteArray] = []
		for i in range(2,6): legs.append(images[i].get_region(Rect2i(0,17,24,3)).get_data())
		for i in range(4):
			for j in range(i+1,4): check(legs[i]!=legs[j],"distinct walk legs")
		var corrupt: Image = Image.create(144,20,false,Image.FORMAT_RGBA8)
		check(art._chicken_motion_validate_pixels(corrupt)=="texture_pixels","changed visible pixels rejected")
		check(art._chicken_motion_validate_pixels(Image.create(24,20,false,Image.FORMAT_RGBA8))=="texture_size","wrong dimensions rejected")
	var decoded: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BASE+"regions.json"))
	for pair: Array in [["source","../wrong.png"],["source_sha256","0"],["direction","north"],["native_feet",[12,20]],["walk_sequence",[2,3,5,4]],["native_canvas",[25,20]]]:
		var changed: Dictionary = decoded.duplicate(true)
		changed[pair[0]]=pair[1]
		check(not art._chicken_motion_validate_metadata(changed).is_empty(),"metadata rejection "+str(pair[0]))
	var shifted: Dictionary = decoded.duplicate(true)
	shifted.frames[0].rect_xywh=[1,0,24,20]
	check(art._chicken_motion_validate_metadata(shifted)=="frame_region","shifted frame rejected")
	check(art._chicken_motion_validate_metadata([])=="metadata_not_dictionary","non-object metadata rejected")
	finish()
func finish() -> void:
	print("CHICKEN_MOTION_READER checks=%d failures=%d" % [checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
