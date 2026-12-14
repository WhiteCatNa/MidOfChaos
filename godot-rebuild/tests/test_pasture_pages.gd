extends "test_hud_edges.gd"
## Synthetic UI rows exercise the full range of allowed page sizes, including
## six simultaneous choices and the last page of a large imported herd.
var scene: Dictionary
var book: Control
var cases := 0

func collect(node: Node, views: Array[Control]) -> void:
	for child: Node in node.get_children():
		if not child is Control or not child.is_visible_in_tree(): continue
		if child is Label or child is Button:
			if not child.text.is_empty(): views.append(child)
		elif child == book._painting or child == book._meter or child == book._item:
			if child != book._item or book._item.texture: views.append(child)
		else: collect(child,views)

func inspect(size: Vector2i, n: int) -> void:
	var views: Array[Control] = []
	collect(ui._modal_layer,views)
	var bounds := Rect2(Vector2.ZERO,Vector2(size)).grow(1)
	var at := " in page %d " % n
	for i: int in views.size():
		var v := views[i]
		var text := str(v.text) if v is Label or v is Button else str(v.name)
		var rect := v.get_global_rect()
		verify(bounds.encloses(rect), "keep visible"+at+text)
		if v is Label or v is Button:
			var pixels := v.get_theme_font("font").get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,v.get_theme_font_size("font_size"))
			var extra := 0.0
			if v is Button:
				extra = v.get_theme_stylebox("normal").get_minimum_size().x
				if v.icon: extra += v.icon.get_width()+v.get_theme_constant("h_separation")
			verify(pixels.x+extra<=v.size.x+1, "read entire line"+at+text+" measured "+str(pixels.x+extra)+" in "+str(v.size))
		for j: int in range(i+1,views.size()):
			var other := views[j]
			var cap := str(other.text) if other is Label or other is Button else str(other.name)
			verify(not rect.grow(-.8).intersects(other.get_global_rect().grow(-.8)), "uncovered"+at+text+" + "+cap)
	cases += 1

func sample(n: int, mode: int) -> void:
	scene.husbandry.can_release_animals = mode==0
	scene.husbandry.can_bring_in_animals = mode in [0,1]
	var data := {"ok":true,"offset":0,"animals":[],"epoch":41,"total":n,"next_offset":-1}
	var farm := {"near_gate":mode in [0,1],"outside":3,"adults":15,"fed":6,"petted":8,"ready":6,"left":10,"hungry":6,"eggs":1,
		"coop":{"adults":7,"fed":6,"petted":6,"ready":5},"barn":{"adults":8,"fed":0,"petted":2,"ready":1},
		"hatch":{"name":"虚空鸡","area_id":0,"incubate_days":2},"pasture_kinds":[0,4,6],
		"next":{"area_id":1,"index":3,"kind":5,"epoch":41,"name":"虚空鸡","petted":true,"product_name":"虚空蛋"}}
	data.farm = farm
	if n>=5:
		data.offset = 4086
		data.next_offset = 4092 if n == 6 else -1
		data.total = 4096 if n == 6 else data.offset + n
	for i: int in n:
		var egg := mode==2 and i==0
		data.animals.append({"area_id":0,"index":int(data.offset)+i,"kind":5,"name":"虚空鸡","epoch":41,
			"incubating":egg,"incubate_days":2,"can_care":not egg,"mood":100,"pet_mood":100,"petted":false,
			"fed":false,"can_collect":not egg,"has_room":mode!=1,"product_name":"虚空蛋","quality":1,"quality_name":"银星",
			"pet_quality":2,"pet_quality_name":"金星","room_after_pet":false,"product_icon":71})
	ui.refresh(scene)
	ui.show_animal_targets(data)
	book = ui._pasture_book
	verify(book._painting._season == (scene.day/28)%4,"first morning of each season, including second year")
	if n>0:
		ui._animal_rows.get_child(0).pressed.emit()
		ui.update_animal_selection({"ok":true,"area_id":0,"index":data.offset,"epoch":41})
	await process_frame
	await process_frame
	inspect(vp.size,n)
	ui.close_modal()

func run() -> void:
	vp.size=SIZES[0]
	root.add_child(vp)
	vp.add_child(ui)
	var art := preload("res://Art.gd").new()
	ui.build_ui(load("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf"),art.item)
	ui.set_livestock_provider(func(a: Dictionary)->Texture2D: return art.livestock_animal(a.kind).texture)
	var bridge: Object = ClassDB.instantiate("TideGameBridge")
	bridge.new_game(20261106)
	scene = bridge.snapshot().duplicate(true)
	for size: Vector2i in SIZES:
		vp.size=size
		await process_frame
		scene.day = SIZES.find(size)*28
		for i: int in 7:
			for mode: int in 3:
				await sample(i,mode)
	print("PASTURE_PAGES views=",SIZES.size()," cases=",cases," checks=",checks," failures=",failures)
	bridge = null
	vp.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures else 0)
