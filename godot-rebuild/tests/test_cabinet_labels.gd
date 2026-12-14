extends "test_museum_real_dto.gd"
## Use the real 108 descriptions, names and textures. Group counts are simulated
## in copies of the read-only data. The real donation route is tested by Main.
const Stories = preload("res://CabinetStories.gd")

func one_line(label:Label)->bool:
	var width:=label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x
	return width<=label.size.x

func fits(scroll:ScrollContainer)->bool:
	var bar:=scroll.get_v_scroll_bar()
	return bar.max_value<=scroll.size.y+.5

func run()->void:
	var path:=OS.get_environment("MOC_MUSEUM_DTO_DIR")
	if not path.is_absolute_path():
		printerr("CABINET_LABELS_FAIL: museum_bridge data path required")
		quit(2)
		return
	var font:=FontFile.new()
	if font.load_dynamic_font(ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf"))!=OK:
		quit(2)
		return
	var art=load("res://Art.gd").new()
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(960,540)
	root.add_child(viewport)
	var ui=UI.new()
	viewport.add_child(ui)
	ui.build_ui(font,Callable(art,"item"))
	var stories:={}
	var n:=0
	for source:String in ["museum-ready","mineral-ready"]:
		var data:=read_dto(path,source)
		if data.is_empty():quit(1);return
		ui.open_museum(data)
		await process_frame
		ui._toggle_museum_album()
		for row:Dictionary in data.entries:
			n+=1
			var tag:=str(row.item_id)
			ui._museum_selected_id=row.item_id
			ui.update_museum(data)
			await process_frame
			check(ui._museum_picture.texture==art.item(row.icon) and ui._museum_plate.visible,"actual art "+tag)
			check(ui._museum_album.current_id()==row.item_id,"album "+tag)
			check(ui._museum_details.text.replace("\n","").contains(row.description),"description preserved "+tag)
			check(fits(ui._museum_details_scroll) and fits(ui._museum_status_scroll),"fits "+tag)
			if row.description.length()>=20:
				var lines:PackedStringArray=ui._museum_details.text.split("\n")
				check(lines[1].length()>=5 and lines[1].length()<=18 and lines[2].length()>=5 and lines[2].length()<=18 and lines[1]+lines[2]==row.description,"balanced breaks "+tag)
			var index:int=n-1 if source=="museum-ready" else n-56
			var album:Control=ui._museum_album
			check(album._get_tooltip(album.cell_rect(index).get_center()).begins_with(row.name),"name under pointer "+tag)
			if index%8!=0 and index!=53:continue
			var total:=8 if index<48 else 5 if index==48 else 2
			var counts:=[0,1,3,total] if total!=2 else [0,1,2]
			for got:int in counts:
				var view:Dictionary=data.duplicate(true)
				for i:int in range(index,index+got):
					view.entries[i].donated=true
				view.total_count=got
				if index<53:
					view["mineral_count" if data.cabinet==1 else "artifact_count"]=got
				ui.update_museum(view)
				await process_frame
				var caption:String=ui._museum_status.text
				var text:=caption.get_slice("\n",1)
				var key:=tag+" at "+str(got)
				check("小林手记" in caption and "%d / %d" % [got,total] in caption and ("已集齐" in caption)==(got==total),"correct stage "+key)
				check(not text.is_empty() and not stories.has(text),"unique writing "+key)
				stories[text]=true
				check(fits(ui._museum_status_scroll),"legible note "+key)
				check(ui._museum_progress_bar.value==got and ui._museum_progress_bar.max_value==108,"two beach items count "+key)
				view.entries.append(view.entries[index])
				check(Stories.caption(view.entries,row,data.cabinet)==caption,"ignore duplicates "+key)
		for size:Vector2i in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1680,720)]:
			viewport.size=size
			ui._resize()
			var full:Dictionary=data.duplicate(true)
			full.merge({"artifact_count":53,"mineral_count":53,"total_count":108},true)
			ui.update_museum(full)
			await process_frame
			await process_frame
			check("海边 2 / 2" in ui._museum_counts.text and one_line(ui._museum_counts),"honest counts "+str(size))
			check(one_line(ui._museum_rewards),"rewards fit "+str(size))
			check(ui._museum_progress_bar.value==108,"full "+str(size))
		ui._close_museum()
		await process_frame
	check(stories.size()==59 and n==108,"complete text")
	print("CABINET_LABELS items=",n," paragraphs=",stories.size()," checks=",checks," failures=",failures)
	viewport.queue_free()
	quit(1 if failures else 0)
