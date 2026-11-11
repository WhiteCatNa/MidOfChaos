extends "test_fishing_main.gd"
## Controlled four-donation fixture; checks routing, not natural acquisition.

func book_page(data: Dictionary, key: String) -> Dictionary:
	for page: Dictionary in data.get("pages", []):
		if page.get("content_key", "") == key: return page
	return {}

func finish() -> void:
	await destroy_game()
	print("LOST_BOOKS_CLIENT_MAIN checks=", checks, " failures=", failures, " scope=fixture_main_headless")
	quit(1 if failures else 0)

func run() -> void:
	create_timer(120).timeout.connect(func() -> void: printerr("LOST_BOOKS_CLIENT_MAIN_FAIL timeout"); quit(3))
	directory = OS.get_environment("MOC_LOST_BOOKS_CLIENT_DIR")
	var fixture := OS.get_environment("MOC_LOST_BOOKS_CLIENT_FIXTURE")
	if not directory.is_absolute_path() or not fixture.is_absolute_path():
		printerr("LOST_BOOKS_CLIENT_MAIN_FAIL absolute isolated paths required"); quit(2); return
	DirAccess.make_dir_recursive_absolute(directory)
	slot = directory.path_join("game.txt")
	settings = directory.path_join("audio.cfg")
	await create_game(settings)
	if not check(DirAccess.copy_absolute(fixture, slot) == OK, "copy controlled fixture"):
		await finish(); return
	game._command("load", {})
	if not check(game.state.scene_key == "museum" and int(game.state.museum.total_count) == 4, "load four-donation fixture"):
		await finish(); return
	var page_before := book_page(game.bridge.journal_data(), "lost_book:0")
	check(not page_before.is_empty() and not bool(page_before.get("unlocked", true)), "first book initially locked")
	await tap(KEY_E)
	if not check(game.ui.modal_kind() == "museum", "actual cabinet opens"):
		await finish(); return
	var selected := -1
	for i in range(game.ui._museum_list.item_count):
		if int(game.ui._museum_list.get_item_metadata(i)) == 170: selected = i; break
	if not check(selected >= 0, "fixture specimen is present in cabinet"):
		await finish(); return
	var before_selection := fingerprint()
	game.ui._select_museum_item(selected)
	check(fingerprint() == before_selection, "selection is read-only")
	if not check(not game.ui._museum_donate.disabled, "fifth donation available"):
		await finish(); return
	game.ui._museum_donate.pressed.emit()
	if not check(game.ui.modal_kind() == "museum" and int(game.state.museum.total_count) == 5, "fifth donation keeps result on cabinet"):
		await finish(); return
	if not check(game.ui._museum_read.visible and game.ui._museum_new_book_key == "lost_book:0", "new book entry reaches UI"):
		await finish(); return
	var before_read := fingerprint()
	game.ui._museum_read.pressed.emit()
	check(game.ui.modal_kind() == "journal", "explicit read opens journal")
	check(not game.bridge.museum_data(-1).get("ok", true), "cabinet context closes before reading")
	var actual: Dictionary = book_page(game.bridge.journal_data(), "lost_book:0")
	check(bool(actual.get("unlocked", false)) and not str(actual.get("body", "")).is_empty(), "authoritative first page is unlocked with body")
	check(game.ui._book_selected_key == "lost_book:0", "journal selects requested content key")
	check(fingerprint() == before_read, "reading does not mutate world or award items")
	game.ui.close_modal()
	game._command("save", {})
	if not check(FileAccess.file_exists(slot), "Main saves the controlled state"):
		await finish(); return
	await destroy_game()
	await create_game(settings)
	game._progress_choice("continue")
	check(game._session_started and int(game.state.museum.total_count) == 5, "new Main instance continues saved collection")
	var restored := book_page(game.bridge.journal_data(), "lost_book:0")
	check(restored.get("unlocked", false) and restored.get("body", "") == actual.get("body", ""), "new Main instance restores readable page")
	game._command("journal", {})
	check(game.ui.modal_kind() == "journal", "ordinary journal remains accessible")
	await finish()
