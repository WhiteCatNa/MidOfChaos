extends SceneTree
const View = preload("res://WorldView.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("V01_FAIL ",label)
func run() -> void:
	var view := View.new()
	root.add_child(view)
	var font: FontFile = load("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	view.setup(font)
	for text in ["孵化中","待喂 待摸","已喂 已摸","4096"]:
		for c in text:
			check(font.has_char(c.unicode_at(0)),"font contains "+c)
		var r: Rect2 = view._animal_label_rect(text,68,36)
		check(r.size.x >= font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x*0.5+2,"measured width contains text")
		check(r.size.y >= font.get_height(12)*0.5+1,"measured height contains native font")
		for width in [960,1280,1920]:
			var scale: float = 6.0*float(width)/1280.0
			check(0.5*scale>=2.0,"native pixel spans at least 2 screen pixels at "+str(width))
	var cases: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("MOC_LABEL_CASES")))
	for entry: Dictionary in cases:
		var data: Dictionary = entry.husbandry
		for row: Dictionary in data.animals:
			row.pos = Vector2(row.pos[0],row.pos[1])
		for a: Dictionary in data.animals:
			if int(a.index)!=int(data.focused_index): continue
			var canvas: Vector2i = view._art.livestock_animal(int(a.kind)).get("canvas",Vector2i(24,20))
			var pos := Vector2(a.pos)
			var text := "孵化中" if a.incubating else ("已喂" if a.fed else "待喂")+" "+("已摸" if a.petted else "待摸")
			var rect: Rect2 = view._animal_status_label_rect(text,pos-Vector2(0,canvas.y*0.5+2),a,data)
			for other: Dictionary in data.animals:
				if other.index==a.index: continue
				var size: Vector2i = view._art.livestock_animal(int(other.kind)).get("canvas",Vector2i(24,20))
				var p := Vector2(other.pos)
				var body := Rect2(p-Vector2(size.x*0.25,size.y*0.5),Vector2(size)*0.5)
				check(not rect.intersects(body),entry.path+" label avoids animal "+str(other.index))
	view.queue_free()
	await process_frame
	print("V01_OFFLINE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
