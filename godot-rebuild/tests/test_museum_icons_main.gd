extends "test_fishing_main.gd"
const RefArt = preload("museum_reference.gd")
## Actual Main + frozen Bridge/fixture; validates UI icon projection, not art
## identity for each artifact. All 53 modern artifacts use one category tag.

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
		check(icon != null and digest(icon) == category_hash, "modern artifact icon is the common category tag: " + str(code))
	check(art.item(160) == null and art.item(214) == null and art.item(999) == null, "unmapped codes outside range stay unmapped")
	var bait: Texture2D = art.item(1)
	check(bait != null and digest(bait) == RefArt.BAIT, "current bait matches the inventory reference")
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
			if row.category == "artifact":
				artifact_seen += 1
				check(digest(icon) == category_hash, "artifact row presents category icon")
		await tap(KEY_ESCAPE)
		check(not game.ui.is_modal_open(), "close cabinet normally")
	check(rows_seen == 108 and artifact_seen == 53, "all 108 rows and 53 artifact rows verified")
	print("MUSEUM_ICONS_ROWS total=", rows_seen, " artifacts=", artifact_seen, " shared_rgba=", category_hash)
	await finish()
