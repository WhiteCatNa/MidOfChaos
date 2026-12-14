extends "coast_journey.gd"
## Real map route and guest list. No time, inventory, or relation writes.
const Hall=preload("res://CinemaRoom.gd")

func press_at(pos:Vector2)->void:
	var m:=InputEventMouseMotion.new()
	m.position=pos
	m.global_position=pos
	root.push_input(m,true)
	for down:bool in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		event.position=pos
		event.global_position=pos
		root.push_input(event,true)
		await process_frame

func arrive()->void:
	for step:int in 600:
		if game.route.is_empty():break
		game._physics_process(.05)
	game._refresh()
	await process_frame

func fits(label:Label)->bool:
	var width:=label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x
	return width<=label.size.x+.01

func scenario()->void:
	await key(KEY_M)
	if not check(game.ui.modal_kind()=="map","M chart"):return
	var chart:Control=game.ui._map_view
	chart._ensure_caches()
	var rect:=Rect2()
	for target:Dictionary in chart._targets:
		if target.key=="movie" and target.label=="影院":rect=target.pill_rect
	if not check(rect.has_area(),"movie sign"):return
	await press_at(chart.get_global_transform_with_canvas()*rect.get_center())
	await arrive()
	if not check(snap().prompt.title=="影院" and snap().scene_key=="overworld","chart leads to door only"):return
	await key(KEY_E)
	if not check(snap().scene_key=="movie","E enters"):return
	var anchor:=place("movie_seat")
	var screen:=Hall.SCREEN.get_center()
	check(game._query_click_target(screen).get("pos")==anchor,"screen is an invitation point")
	for row:int in 3:
		for side:int in [-1,1]:
			for col:int in 4:
				var point:=Hall.bench(row,col,side)-Vector2(0,4)
				var target:Dictionary=game._query_click_target(point)
				if not check(target.get("pos")==anchor and target.has("approach"),"seat and aisle "+str(point)):return
				check(game.bridge.query_at(target.approach).title=="座位","seat approach")
	check(not Hall.points_at_show(Vector2(80,72)),"the aisle remains walkable")
	for step:int in 8:game._advance_transition_curtain(.1)
	game.camera.force_update_scroll()
	await process_frame
	await press_at(game.get_viewport().get_canvas_transform()*screen)
	await arrive()
	if not check(game.ui.modal_kind()=="movie_offer" and not snap().movie_today,"one screen click walks to chooser only"):return
	var visit:RefCounted=game.ui._cinema_visit
	check(visit.choices.size()==17 and visit.choices[0].has_focus() and visit.selected<0 and visit.confirm.disabled,"no default invitation")
	for b:Button in visit.choices:
		for child:Control in b.get_children():
			check(b.get_global_rect().encloses(child.get_global_rect()),"inside ticket "+b.name)
			if child is Label:check(fits(child),"name and role fit "+child.text)
			if child is TextureRect:check(child.texture!=null,"guest portrait "+b.name)
	await key(KEY_RIGHT)
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	check(visit.choices[13].has_focus(),"row navigation")
	await key(KEY_END)
	await key(KEY_LEFT)
	await key(KEY_E)
	check(visit.selected==15 and visit.confirm.has_focus(),"select without spending")
	check(not snap().movie_today,"not yet confirmed")
	await key(KEY_ESCAPE)
	check(not game.ui.is_modal_open() and not snap().movie_today,"cancel without spending")
	await key(KEY_E)
	visit=game.ui._cinema_visit
	if not check(visit!=null and visit.selected==-1,"clear previous selection"):return
	await press_at(visit.choices[2].get_global_transform_with_canvas()*Vector2(22,34))
	check(visit.selected==2 and "小林" in visit.confirm.text and not snap().movie_today,"portrait click only selects")
	await press_at(visit.choices[0].get_global_transform_with_canvas()*Vector2(82,22))
	check(visit.selected==0 and "老陈" in visit.confirm.text and not snap().movie_today,"can change one's mind")
	await press_at(visit.leave.get_global_transform_with_canvas()*(visit.leave.size/2.))
	check(not game.ui.is_modal_open() and not snap().movie_today,"mouse cancel")
	if not await back():return
