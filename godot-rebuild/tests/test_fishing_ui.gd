extends SceneTree
# Typed UI fixtures only; no Main/Core, native window, PCK or player timing claim.
const UI = preload("res://SampleUI.gd")
var ui: CanvasLayer
var viewport: SubViewport
var commands: Array = []
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, what: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  printerr("FISHING_UI_FAIL: ", what)
func key(code: Key, pressed := true, echo := false) -> void:
 var ev := InputEventKey.new()
 ev.physical_keycode = code
 ev.pressed = pressed
 ev.echo = echo
 ui.handle_key(ev)
func pointer(button: Button, pressed: bool) -> void:
 var at: Vector2 = button.get_global_transform_with_canvas() * (button.size / 2)
 var move := InputEventMouseMotion.new()
 move.position = at
 move.global_position = at
 viewport.push_input(move)
 var ev := InputEventMouseButton.new()
 ev.button_index = MOUSE_BUTTON_LEFT
 ev.pressed = pressed
 ev.position = at
 ev.global_position = at
 viewport.push_input(ev)
func run() -> void:
 var font := FontFile.new()
 var font_path := ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
 if not FileAccess.file_exists(font_path) or font.load_dynamic_font(font_path) != OK or not font.has_char(0x9c7c):
  printerr("FISHING_UI_FAIL: invalid font")
  quit(1)
  return
 for character in "左右鱼影钓竿收钩饵确认取消←→":
  check(font.has_char(character.unicode_at(0)),"font contains "+character)
 viewport = SubViewport.new()
 viewport.size = Vector2i(1280,720)
 root.add_child(viewport)
 ui = UI.new()
 viewport.add_child(ui)
 ui.build_ui(font,Callable())
 ui.command.connect(func(a: String, p: Dictionary): commands.append([a,p.duplicate(true)]))
 ui.show_fishing({"session_id":0,"active":false})
 check(not ui.is_modal_open(),"idle token cannot open a cast")
 var state := {"session_id":45,"active":true,"paused":false,"bar_min":0.20,"bar_max":0.47,"fish_center":0.36,"progress":0.54,"inside":true,"can_confirm":false,"rod_name":"竹竿","bait_name":"精饵","bait_count":6,"bait_policy_label":"自动优先精饵→鱼饵；无饵也可","hooks":[{"name":"倒钩","count":1},{"name":"精钩","count":1}],"name":"不可提前显示的鱼名"}
 var paused_initial: Dictionary=state.duplicate(true)
 paused_initial.paused=true
 ui.show_fishing(paused_initial)
 await process_frame
 check(viewport.gui_get_focus_owner()==ui._fish_cancel and ui._fish_confirm.disabled,"paused entry focuses usable cancel")
 ui.update_fishing_state(state)
 ui._fish_confirm.grab_focus()
 await process_frame
 check(ui.modal_kind()=="fishing" and ui._fish_session==45,"live modal and token")
 check(ui._fish_detail.get_line_count() <= ui._fish_detail.get_visible_line_count(),"actual rod bait and hook text fits")
 var hint: Label=ui._modal_layer.find_child("FishingHelp",true,false)
 check(is_instance_valid(hint) and "← / A 向左" in hint.text and "→ / D 向右" in hint.text,"visible help matches horizontal axis")
 check(ui._fish_marker_outline.size.x > ui._fish_marker.size.x,"fish marker has contrasting outline")
 check(ui._fish_down.position.x < ui._fish_up.position.x,"left and right buttons follow spatial order")
 check("尚未稳住" in ui._fish_status.text,"Core can_confirm false is displayed without disabling early attempt")
 check(ui._fish_track.visible and is_equal_approx(ui._fish_zone.position.x,164.0) and is_equal_approx(ui._fish_zone.size.x,221.4),"real Core edges map to track")
 check(is_equal_approx(ui._fish_marker.position.x+4,295.2) and is_equal_approx(ui._fish_progress.value,0.54),"real fish and progress")
 check("竹竿" in ui._fish_detail.text and "精饵 × 6" in ui._fish_detail.text and "自动优先精饵" in ui._fish_detail.text and "倒钩 × 1" in ui._fish_detail.text and "不可提前显示" not in ui._fish_detail.text,"no hidden species leak")
 commands.clear()
 key(KEY_W)
 key(KEY_W,true,true)
 check(commands==[["fishing_hold",{"session_id":45,"axis":1}]],"held key begins once")
 key(KEY_S)
 check(commands.back()==["fishing_release",{"session_id":45}],"opposite keys neutral")
 key(KEY_W,false)
 check(commands.back()==["fishing_hold",{"session_id":45,"axis":-1}],"remaining key takes over")
 key(KEY_S,false)
 check(commands.back()==["fishing_release",{"session_id":45}],"key release neutral")
 for pair in [[KEY_D,1],[KEY_RIGHT,1],[KEY_W,1],[KEY_UP,1],[KEY_A,-1],[KEY_LEFT,-1],[KEY_S,-1],[KEY_DOWN,-1]]:
  commands.clear()
  key(pair[0])
  check(commands==[["fishing_hold",{"session_id":45,"axis":pair[1]}]],"each direction sends exact axis "+str(pair[0]))
  key(pair[0],false)
  check(commands.back()==["fishing_release",{"session_id":45}],"each direction releases "+str(pair[0]))
 for group in [[KEY_D,KEY_RIGHT,KEY_W,KEY_UP],[KEY_A,KEY_LEFT,KEY_S,KEY_DOWN]]:
  var expected_axis: int=1 if group[0]==KEY_D else -1
  for i in range(group.size()):
   for j in range(i+1,group.size()):
    commands.clear()
    key(group[i]);key(group[j]);key(group[i],false)
    check(commands==[["fishing_hold",{"session_id":45,"axis":expected_axis}]],"same-direction pair remains held")
    key(group[j],false)
    check(commands.back()==["fishing_release",{"session_id":45}],"same-direction pair releases once")
 for positive in [KEY_D,KEY_RIGHT,KEY_W,KEY_UP]:
  for negative in [KEY_A,KEY_LEFT,KEY_S,KEY_DOWN]:
   commands.clear()
   key(positive);key(negative)
   check(commands.back()==["fishing_release",{"session_id":45}],"opposite pair neutral")
   key(positive,false)
   check(commands.back()==["fishing_hold",{"session_id":45,"axis":-1}],"opposite pair restores remaining axis")
   key(negative,false)
   check(commands.back()==["fishing_release",{"session_id":45}],"opposite pair fully released")
 var movement:=InputEventKey.new()
 movement.physical_keycode=KEY_A
 movement.pressed=true
 check(ui.handle_key(movement),"fishing consumes movement key before world input")
 movement.pressed=false
 check(ui.handle_key(movement),"fishing consumes movement key release")
 var bag:=InputEventKey.new();bag.physical_keycode=KEY_TAB;bag.pressed=true
 check(ui.handle_key(bag) and ui.modal_kind()=="fishing","fishing blocks bag and uses Tab for focus")
 commands.clear()
 key(KEY_D);key(KEY_UP)
 check(commands==[["fishing_hold",{"session_id":45,"axis":1}]],"same-direction aliases do not duplicate hold")
 key(KEY_D,false)
 check(commands.size()==1,"releasing one of same-direction aliases keeps hold")
 key(KEY_A)
 check(commands.back()==["fishing_release",{"session_id":45}],"opposite axis becomes neutral")
 key(KEY_UP,false)
 check(commands.back()==["fishing_hold",{"session_id":45,"axis":-1}],"remaining opposite key resumes left")
 key(KEY_A,false)
 check(commands.back()==["fishing_release",{"session_id":45}],"releasing all axes neutral")
 var count:=commands.size()
 key(KEY_TAB)
 check(commands.size()==count,"tab changes focus only")
 key(KEY_E)
 key(KEY_E,true,true)
 check(commands.back()==["fishing_confirm",{"session_id":45}] and commands.size()==count+1,"early confirm emitted once; Core decides")
 key(KEY_W)
 ui.show_progress_guard("quit")
 check(commands.back()==["fishing_release",{"session_id":45}],"guard releases held input")
 count=commands.size()
 key(KEY_W)
 check(commands.size()==count,"guard prevents held input")
 ui.close_progress_guard()
 check(ui.modal_kind()=="fishing" and ui._fish_axis==0,"guard cancellation restores neutral session")
 commands.clear()
 ui._fish_cancel.grab_focus()
 key(KEY_ENTER)
 check(commands==[["fishing_cancel",{"session_id":45}]],"Enter activates focused cancel, not confirm")
 commands.clear()
 ui._fish_down.grab_focus()
 key(KEY_ENTER)
 check(commands==[["fishing_hold",{"session_id":45,"axis":-1}]],"Enter holds focused left button")
 key(KEY_ENTER,false)
 check(commands.back()==["fishing_release",{"session_id":45}],"Enter release stops focused left button")
 commands.clear()
 ui._fish_up.grab_focus()
 key(KEY_KP_ENTER)
 check(commands==[["fishing_hold",{"session_id":45,"axis":1}]],"keypad Enter holds focused right button")
 ui.show_progress_guard("quit")
 check(commands.back()==["fishing_release",{"session_id":45}],"guard clears focused Enter hold")
 ui.close_progress_guard()
 key(KEY_KP_ENTER,false)
 check(ui._fish_axis==0,"release after guard remains neutral")
 commands.clear()
 ui._fish_up.grab_focus();key(KEY_ENTER)
 ui._fish_down.grab_focus();key(KEY_KP_ENTER)
 check(commands.back()==["fishing_release",{"session_id":45}],"opposite focused Enter holds neutral")
 key(KEY_ENTER,false)
 check(commands.back()==["fishing_hold",{"session_id":45,"axis":-1}],"releasing one focused Enter restores other")
 key(KEY_KP_ENTER,false)
 check(commands.back()==["fishing_release",{"session_id":45}],"both focused Enter holds release")
 ui._fish_confirm.grab_focus()
 ui._fish_up.button_down.emit()
 check(commands.back()==["fishing_hold",{"session_id":45,"axis":1}],"mouse press holds")
 ui._fish_up.mouse_exited.emit()
 check(commands.back()==["fishing_release",{"session_id":45}],"mouse leave releases")
 ui.update_fishing_state({"session_id":46,"bar_min":0.0,"bar_max":1.0,"fish_center":0.2,"progress":0.9})
 check(is_equal_approx(ui._fish_progress.value,0.54),"stale session ignored")
 ui.update_fishing_state({"session_id":45,"bar_min":0.8,"bar_max":0.2,"fish_center":0.2,"progress":0.9})
 check(not ui._fish_track.visible and ui._fish_confirm.disabled,"invalid geometry does not invent a hit zone")
 ui.update_fishing_state({"session_id":45,"active":false,"bar_min":0.2,"bar_max":0.4,"fish_center":0.3,"progress":0.2})
 check(ui._fish_confirm.disabled and ui._fish_up.disabled,"inactive state cannot issue controls")
 var ready: Dictionary=state.duplicate(true)
 ready.can_confirm=true
 ui.update_fishing_state(ready)
 check("可起网" in ui._fish_status.text,"Core can_confirm true is displayed")
 ui.update_fishing_state(state)
 ui.update_fishing_result({"session_id":45,"ok":false,"code":"invalid_argument","message":"状态缺失"})
 check(ui.modal_kind()=="fishing" and ui._fish_error_text.text=="状态缺失","malformed result does not close active cast")
 var active_error := "参数未接受".repeat(60)+"完整错误末尾"
 ui.update_fishing_result({"session_id":45,"ok":false,"code":"invalid_argument","message":active_error,"state":state})
 await process_frame
 await process_frame
 check(ui.modal_kind()=="fishing" and ui._fish_session==45 and ui._fish_error_text.text==active_error,"rejected nonterminal result preserves active cast and error")
 key(KEY_PAGEDOWN)
 check(ui._fish_error_scroll.scroll_vertical>0,"active error remains scrollable")
 for code in ["stale_session","busy","invalid_argument","not_at_spot","unsupported_scene","exhausted","no_fish"]:
  ui.update_fishing_result({"session_id":45,"ok":false,"code":code,"message":"错误："+code,"state":state})
  check(ui.modal_kind()=="fishing" and ui._fish_error_text.text=="错误："+code,"nonterminal error preserves active session "+code)
 var paused_state: Dictionary=state.duplicate(true)
 paused_state.paused=true
 ui.update_fishing_result({"session_id":45,"ok":true,"code":"paused","message":"已暂停。","state":paused_state})
 check(ui.modal_kind()=="fishing" and ui._fish_confirm.disabled,"pause is not terminal")
 ui.update_fishing_state(state)
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  viewport.size=size
  ui._resize()
  await process_frame
  var panel: Control = ui._modal_layer.get_child(0)
  var rect:=Rect2(ui._root.position+panel.position*ui._root.scale,panel.size*ui._root.scale)
  check(Rect2(Vector2.ZERO,Vector2(size)).encloses(rect),"panel fits "+str(size))
  check(hint.get_line_count() <= hint.get_visible_line_count(),"direction help is readable "+str(size))
  check(is_equal_approx(ui._fish_zone.position.x / ui._fish_track.size.x,0.2) and is_equal_approx((ui._fish_marker.position.x+4)/ui._fish_track.size.x,0.36),"Core mapping retained "+str(size))
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  viewport.size=size
  ui._resize()
  await process_frame
  commands.clear()
  pointer(ui._fish_up,true)
  await process_frame
  check(commands.back()==["fishing_hold",{"session_id":45,"axis":1}],"mouse press begins hold "+str(size))
  pointer(ui._fish_up,false)
  await process_frame
  check(commands.back()==["fishing_release",{"session_id":45}],"mouse release ends hold "+str(size))
 commands.clear()
 key(KEY_D)
 var next_state: Dictionary=state.duplicate(true)
 next_state.session_id=46
 ui.show_fishing(next_state)
 check(commands==[["fishing_hold",{"session_id":45,"axis":1}],["fishing_release",{"session_id":45}]] and ui._fish_axis==0 and ui._fish_session==46,"new session releases old hold and starts neutral")
 ui.update_fishing_result({"session_id":45,"ok":false,"code":"cancelled","message":"旧结果","state":{"session_id":45,"active":false,"paused":false,"phase":"terminal"}})
 check(ui.modal_kind()=="fishing" and ui._fish_session==46,"late old result cannot close new cast")
 ui.show_fishing(state)
 var text := "钓鱼未完成。".repeat(100)+"完整结尾"
 ui.update_fishing_result({"session_id":45,"ok":false,"code":"inventory_full","message":text,"state":{"session_id":45,"active":false,"paused":false,"phase":"terminal"},"awards":[{"name":"不应显示的鱼","count":1}]})
 await process_frame
 await process_frame
 check(ui.modal_kind()=="fishing_result" and ui._fish_result_text.text==text,"full failure and no false awards")
 key(KEY_PAGEDOWN)
 check(ui._fish_result_scroll.scroll_vertical>0,"long result scrollable")
 commands.clear()
 key(KEY_Q)
 check(commands==[["quit", {}]],"result quit still requests progress guard")
 key(KEY_ESCAPE)
 check(not ui.is_modal_open(),"result closes")
 ui.show_fishing(state)
 ui.update_fishing_result({"session_id":45,"ok":false,"code":"caught","message":"未完成","state":{"session_id":45,"active":false,"paused":false,"phase":"terminal"},"awards":[{"name":"不应显示","count":1}]})
 check("不应显示" not in ui._fish_result_text.text,"contradictory failure never displays awards")
 ui.close_modal()
 ui.show_fishing(state)
 ui.update_fishing_result({"session_id":45,"ok":true,"code":"caught","message":"钓上来了。","state":{"session_id":45,"active":false,"paused":false,"phase":"terminal"},"awards":[{"name":"鲈鱼","quality_name":"银星","count":2}],"bait_cost":1,"xp_delta":10})
 check("鲈鱼（银星） × 2" in ui._fish_result_text.text and "鱼饵消耗：1" in ui._fish_result_text.text and "钓鱼经验：+10" in ui._fish_result_text.text,"caught displays typed award and costs")
 ui.close_modal()
 for outcome in ["escaped","cancelled","conditions_changed","legend_already_caught"]:
  ui.show_fishing(state)
  ui.update_fishing_result({"session_id":45,"ok":false,"code":outcome,"message":"完整结果："+outcome,"state":{"session_id":45,"active":false,"paused":false,"phase":"terminal"}})
  check(ui.modal_kind()=="fishing_result" and outcome in ui._fish_result_text.text,"terminal outcome displayed "+outcome)
  ui.close_modal()
 ui.show_fishing(state)
 ui.update_fishing_result({"session_id":44,"ok":false,"code":"stale_session","message":"旧会话","state":{"session_id":44,"active":false,"paused":false,"phase":"terminal"}})
 check(ui.modal_kind()=="fishing" and ui._fish_session==45,"old terminal cannot close new session")
 ui.update_fishing_result({"session_id":0,"ok":true,"code":"recovery_cancelled","message":"原来的鱼影已失效，已收竿。","state":{"session_id":0,"active":false,"paused":false,"phase":"idle"}})
 check(ui.modal_kind()=="fishing" and ui._fish_session==45,"idle recovery result cannot close a later cast")
 ui.close_modal()
 ui.refresh({"money":200})
 ui.show_seed_cart({"name":"菜苗","price":24,"can_buy":true,"varieties":[{"name":"豆","days":4,"owned":2}]})
 await process_frame
 commands.clear()
 key(KEY_E)
 check(commands==[["buy_seed",{}]],"existing E seed purchase remains unchanged")
 var offers := {"ok":true,"available":true,"revision":1,"offers":[{"offer_id":0,"name":"倒钩","price":40,"owned":0,"can_buy":true,"reason":""},{"offer_id":1,"name":"精钩","price":80,"owned":2,"can_buy":false,"reason":"inventory_full","reason_message":"竹筐已满"}]}
 ui.update_fishing_supplies(offers)
 key(KEY_2)
 await process_frame
 check(ui._supply_tab_active and not ui._seed_content.visible and ui._supply_content.visible,"supply tab opens")
 key(KEY_TAB)
 check(viewport.gui_get_focus_owner()==ui._supply_buttons[0],"Tab reaches first enabled supply offer")
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  viewport.size=size
  ui._resize()
  await process_frame
  commands.clear()
  pointer(ui._supply_buttons[0],true)
  pointer(ui._supply_buttons[0],false)
  await process_frame
  check(commands==[["buy_fishing_supply",{"offer_id":0,"revision":1}]],"supply mouse purchase "+str(size))
 check("40" in ui._supply_labels[0].text and "80" in ui._supply_labels[1].text and "竹筐已满" in ui._supply_message.text,"DTO prices and disabled reason visible")
 commands.clear()
 ui._supply_buttons[0].grab_focus()
 key(KEY_ENTER)
 check(commands==[["buy_fishing_supply",{"offer_id":0,"revision":1}]],"focused buy uses real id and revision")
 commands.clear()
 ui._supply_buttons[1].pressed.emit()
 check(commands.is_empty(),"disabled offer cannot buy")
 var original_button: Button=ui._supply_buttons[0]
 var supply_error := "购买未完成".repeat(100)+"尾部"
 ui.update_fishing_supply_result({"ok":false,"message":supply_error})
 ui.update_fishing_supplies(offers)
 await process_frame
 check(ui._supply_buttons[0]==original_button and viewport.gui_get_focus_owner()==original_button,"DTO refresh preserves controls and focus")
 check(supply_error in ui._supply_message.text and "竹筐已满" in ui._supply_message.text,"complete result and reason preserved")
 ui._supply_message_scroll.grab_focus()
 key(KEY_PAGEDOWN)
 await process_frame
 check(ui._supply_message_scroll.scroll_vertical>0,"supply error scrollable")
 var prior_scroll: int=ui._supply_message_scroll.scroll_vertical
 ui.update_fishing_supplies(offers)
 await process_frame
 check(ui._supply_message_scroll.scroll_vertical==prior_scroll and viewport.gui_get_focus_owner()==ui._supply_message_scroll,"refresh preserves scroll and focused message")
 ui._supply_buttons[0].grab_focus()
 var unavailable: Dictionary=offers.duplicate(true)
 unavailable.offers[0].can_buy=false
 unavailable.offers[0].reason="insufficient_funds"
 unavailable.offers[0].reason_message="钱不够"
 ui.update_fishing_supplies(unavailable)
 check(ui._supply_buttons[0].disabled and viewport.gui_get_focus_owner()==ui._supply_tab,"disabled focused offer falls back to tab")
 commands.clear()
 ui._supply_buttons[0].pressed.emit()
 check(commands.is_empty(),"newly disabled offer cannot emit")
 var not_here: Dictionary=offers.duplicate(true)
 not_here.available=false
 not_here.message="请先走近货郎。"
 not_here.offers[0].reason="invalid_context"
 not_here.offers[0].reason_message="请先走近货郎。"
 ui.update_fishing_supplies(not_here)
 check(ui._supply_buttons.size()==2 and ui._supply_buttons[0].disabled and ui._supply_buttons[1].disabled,"unavailable merchant retains both disabled DTO rows")
 check("倒钩" in ui._supply_labels[0].text and "40" in ui._supply_labels[0].text and "请先走近货郎。" in ui._supply_message.text and "invalid_context" not in ui._supply_message.text,"unavailable merchant shows data and Chinese reason")
 key(KEY_1)
 commands.clear()
 key(KEY_E)
 check(commands==[["buy_seed",{}]],"return to seed still purchases seed")
 print("FISHING_UI checks=",checks," failures=",failures)
 viewport.queue_free()
 quit(1 if failures else 0)
