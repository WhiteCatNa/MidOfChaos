extends "test_fishing_main.gd"
const RefArt = preload("museum_reference.gd")
## Keep the historical category keys, then check every modern illustration
## as it appears in the full list and on a carried item.

func digest(texture: Texture2D) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(texture.get_image().get_data())
	return hash.finish().hex_encode()

func finish() -> void:
	await destroy_game()
	print("MUSEUM_ICONS_MAIN checks=", checks, " failures=", failures, " scope=fixture_main_headless")
	quit(1 if failures else 0)

func run() -> void:
	create_timer(90).timeout.connect(func() -> void: printerr("MUSEUM_ICONS_MAIN_FAIL timeout"); quit(3))
	directory = OS.get_environment("MOC_MUSEUM_ICONS_DIR")
	var fixtures := OS.get_environment("MOC_MUSEUM_FIXTURES")
	if not directory.is_absolute_path() or not fixtures.is_absolute_path():
		printerr("MUSEUM_ICONS_MAIN_FAIL absolute paths required"); quit(2); return
	DirAccess.make_dir_recursive_absolute(directory)
	slot = directory.path_join("game.txt")
	settings = directory.path_join("audio.cfg")
	await create_game(settings)
	var art: SampleArt = game.world_view._art
	var shared: Texture2D = art.item(161)
	if not check(shared != null, "artifact category icon exists"):
		await finish(); return
	var category_hash := digest(shared)
	for code in range(161, 214):
		var icon: Texture2D = art.item(code)
		check(icon != null and digest(icon) == category_hash, "archived artifact icon is the common category tag: " + str(code))
	check(art.item(160) == null and art.item(214) == null and art.item(999) == null, "unmapped codes outside range stay unmapped")
	var bait: Texture2D = art.item(1)
	check(bait != null and digest(bait) == RefArt.BAIT, "current bait matches the inventory reference")
	var titles := {}
	var notes := {}
	var full := {}
	var tiny := {}
	var mineral_seen := 0
	var rows_seen := 0
	var artifact_seen := 0
	for spec: Array in [[0, 0], [5, 1]]:
		if not check(DirAccess.copy_absolute(fixtures.path_join("museum-%d.txt" % spec[0]), slot) == OK, "copy private fixture"):
			await finish(); return
		game._command("load", {})
		await tap(KEY_E)
		if not check(game.ui.modal_kind() == "museum" and int(game.ui._museum_data.cabinet) == spec[1], "actual case opens"):
			await finish(); return
		var list: ItemList = game.ui._museum_list
		var rows: Array = game.ui._museum_data.entries
		for row: Dictionary in rows:
			var found := -1
			for i in range(list.item_count):
				if int(list.get_item_metadata(i)) == int(row.item_id): found = i; break
			if not check(found >= 0, "row remains reachable by item ID"): continue
			var icon: Texture2D = list.get_item_icon(found)
			var expected: Texture2D = art.item(int(row.icon))
			if not check(icon != null and expected != null, "actual UI row and art provider have icon"): continue
			check(digest(icon) == digest(expected), "UI row uses provider pixels")
			rows_seen += 1
			if row.category not in ["artifact","mineral"]: continue
			var relic: bool = row.category == "artifact"
			if relic: artifact_seen += 1
			else: mineral_seen += 1
			var number := int(row.item_id) - (141 if relic else 194)
			var label := str(row.name)
			var text := str(row.description)
			var tag := str(row.item_id)+" "+label
			check(number>=0 and number<53 and int(row.icon)==(10000 if relic else 10100)+number,"catalogue key "+tag)
			check(not label.is_empty() and not label.begins_with("文物") and not label.begins_with("矿物") and not titles.has(label),"named "+tag)
			check(not notes.has(text) and text.length()>=12,"distinct observation "+tag)
			titles[label]=true
			notes[text]=true
			var large := digest(icon)
			var small := art.item_small(int(row.icon),10)
			check(large!=category_hash and large!=RefArt.CATALOGUE[5] and not full.has(large),"individual picture "+tag)
			check(icon.get_size()==Vector2(24,24) and icon.get_image().get_used_rect().has_area(),"24px illustration "+tag)
			full[large]=true
			if not check(small!=null and small.get_height()==10 and small.get_image().get_used_rect().has_area(),"carried "+tag): continue
			var thumb := digest(small)
			check(not tiny.has(thumb),"distinct held pixels "+tag)
			tiny[thumb]=true
		await tap(KEY_ESCAPE)
		check(not game.ui.is_modal_open(), "close cabinet normally")
	check(rows_seen == 108 and artifact_seen == 53, "all 108 rows and 53 artifact rows verified")
	check(mineral_seen==53 and titles.size()==106 and notes.size()==106 and full.size()==106 and tiny.size()==106,"two complete cabinets")
	print("MUSEUM_ICONS_ROWS total=", rows_seen, " artifacts=", artifact_seen, " minerals=",mineral_seen," full=",full.size()," carried=",tiny.size()," archive=", category_hash)
	await finish()
