extends "test_fishing_main.gd"
## Main, real museum cases, fresh private fixtures built with the matching
## core. Use the keyboard and pointer action paths, not direct donations.
func finish() -> void:
	await destroy_game()
	print("CABINET_ALBUM checks=",checks," failures=",failures)
	quit(1 if failures else 0)

func press_at(point:Vector2) -> void:
	for down:bool in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=point
		event.pressed=down
		root.push_input(event,true)
		await process_frame

func run()->void:
	directory=OS.get_environment("MOC_CABINET")
	var fixtures:=OS.get_environment("MOC_MUSEUM_FIXTURES")
	if not directory.is_absolute_path() or not fixtures.is_absolute_path():
		printerr("CABINET_ALBUM_FAIL isolated paths required")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(directory)
	slot=directory.path_join("progress.txt")
	settings=directory.path_join("sound.cfg")
	await create_game(settings)
	for choice:int in [0,5,1]:
		if not check(DirAccess.copy_absolute(fixtures.path_join("museum-%d.txt"%choice),slot)==OK,"private case"):
			await finish()
			return
		game._command("load",{})
		await tap(KEY_E)
		var ui:CanvasLayer=game.ui
		if not check(ui.modal_kind()=="museum","inside"):
			await finish()
			return
		var old:=fingerprint()
		var held:=194 if choice==5 else 170
		check(ui._museum_selected_id==-1 and ui._museum_donate.disabled,"no default donation")
		await tap(KEY_N)
		if not check(ui._museum_selected_id==held,"jump to first carried copy"):
			await finish()
			return
		check(ui._museum_donate.disabled==(choice==1),"full reward inventory still blocks donation")
		check(ui._museum_details.text.contains("将扣")==(choice!=1),"only show a debit if possible")
		check(ui._museum_details_scroll.get_v_scroll_bar().max_value<=ui._museum_details_scroll.size.y+1,"the full real preview fits")
		check(ui._museum_status.text.contains("小林"),"collection story available")
		if choice==0:
			await tap(KEY_N)
			check(ui._museum_selected_id==171,"cycle second held")
			await tap(KEY_N)
			check(ui._museum_selected_id==held,"wrap to first held")
		await tap(KEY_G)
		var tray:Control=ui.get("_museum_album")
		if not check(tray!=null and tray.visible and tray.has_focus() and not ui._museum_list.visible,"picture view focus"):
			await finish()
			return
		check(ui._museum_selected_id==held and tray.current_id()==held,"selection follows item and not inventory order")
		await tap(KEY_RIGHT)
		check(ui._museum_selected_id==held+1,"move to next number")
		await tap(KEY_LEFT)
		check(ui._museum_selected_id==held,"move left")
		await tap(KEY_DOWN)
		check(ui._museum_selected_id==held+8,"next group")
		await tap(KEY_UP)
		check(ui._museum_selected_id==held,"previous group")
		await tap(KEY_END)
		check(ui._museum_selected_id==(246 if choice==5 else 14),"last entry including legacy specimens")
		await tap(KEY_HOME)
		var start_id:=194 if choice==5 else 141
		check(ui._museum_selected_id==start_id,"first entry")
		check(tray.rows.size()==(53 if choice==5 else 55),"all rows")
		var target:=held-start_id
		var at:Vector2=tray.get_global_transform_with_canvas()*tray.cell_rect(target).get_center()
		await press_at(at)
		check(ui._museum_selected_id==held and tray.current_id()==held,"click finds exact catalogue entry")
		check(ui._museum_donate.disabled==(choice==1),"clicking the picture never donates")
		await tap(KEY_G)
		check(ui._museum_list.has_focus() and ui._museum_list.visible and not tray.visible,"back to list")
		check(ui._museum_selected_id==held,"same selection after two toggles")
		check(fingerprint()==old,"browsing these uncollected items never changes the world")
		if choice==1:
			await tap(KEY_TAB)
			check(not ui._museum_donate.has_focus(),"disabled donation skipped")
			await tap(KEY_ESCAPE)
			continue
		await tap(KEY_G)
		await tap(KEY_TAB)
		check(ui._museum_donate.has_focus(),"donation is one tab from a valid selection")
		await tap(KEY_ENTER)
		var snapshot:Dictionary=game.bridge.snapshot()
		check(snapshot.museum.total_count==1 and ui._museum_donate.disabled,"one copy donated")
		check(tray.has_focus() and tray.current_id()==held,"remain on same catalogue plaque after list changes")
		check("已收藏" in ui._museum_details.text and "将扣" not in ui._museum_details.text and "背包里没有" not in ui._museum_details.text,"donated preview")
		check(ui._museum_status.text.contains("小林收下"),"receipt preserved")
		await tap(KEY_RIGHT)
		await tap(KEY_LEFT)
		check(ui._museum_status.text.contains("小林") and "1 / 8" in ui._museum_status.text,"first caption earned")
		await tap(KEY_N)
		if choice==5:
			check(ui._museum_selected_id==held and ui._museum_donate.disabled,"no remaining candidate")
		else:
			check(ui._museum_selected_id==171 and not ui._museum_donate.disabled,"next item after donation")
		check(game.bridge.snapshot().museum.total_count==1,"selection never makes another gift")
		await tap(KEY_ESCAPE)
		check(not ui.is_modal_open(),"close")
	await finish()
