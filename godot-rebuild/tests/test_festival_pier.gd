extends "coast_journey.gd"
## Twelve events in a continuous year, with real sleep, clock and map. The
## stall is findable before opening but no reward can be obtained then.
const Events := {13:"蛋节",24:"花舞",39:"海宴",56:"水母夜",71:"灯会",72:"农展",83:"鬼潮",92:"冰钓",99:"夜市",100:"夜市",101:"夜市",109:"冬宴"}
var visits := 0

func count(name: String) -> int:
	var total := 0
	for item: Dictionary in snap().inventory:
		if item.name == name: total += item.count
	return total

func to_stall(day: int, name: String) -> bool:
	await key(KEY_M)
	if not check(game.ui.modal_kind()=="map","open the chart"): return false
	var chart: Control = game.ui._map_view
	chart._ensure_caches()
	var hit := -1
	for i: int in chart._targets.size():
		var target: Dictionary = chart._targets[i]
		if target.key == "festival":
			hit = i
			check(target.world_pos==place("festival") and name in target.label and "16:00" in target.hint,"event place and opening")
			if snap().festival_missing_slots > 0:
				check("先腾 %d 格" % snap().festival_missing_slots in target.hint, "capacity visible on the map")
			if target.pill_rect.has_area(): check(chart._closest_target(target.pill_rect.get_center())==hit,"event label is clickable")
	if not check(hit>=0,"festival appears on chart"): return false
	for i: int in chart._targets.size()+1:
		await key(KEY_TAB)
		if chart._hover_index==hit: break
	if not check(chart._hover_index==hit,"select event by keyboard"): return false
	await key(KEY_ENTER)
	if not check(not game.ui.is_modal_open() and not game.route.is_empty(),"festival route starts"): return false
	for frame: int in 600:
		if game.route.is_empty(): break
		game._physics_process(0.05)
	game._refresh()
	var s := snap()
	return check(game.route.is_empty() and s.prompt.kind==22 and s.prompt.title==name and s.prompt.verb=="筹备中","reach festival before opening %d"%day)

func make_room(missing: int) -> bool:
	var before := snap()
	var rejected: Dictionary = game.bridge.interact_player()
	if not check(not rejected.ok and rejected.code == "inventory_full" and "%d 格" % missing in rejected.message, "accurate capacity warning"): return false
	await key(KEY_E)
	check(before.inventory == snap().inventory and before.money == snap().money and not snap().festival_claimed, "refusal has no side effects")
	if not check(walk(place("shipping")).kind == 21, "reach shipping bin"): return false
	await key(KEY_B)
	if not check(game.ui.modal_kind() == "shipping_book", "open shipping book"): return false
	var book: Variant = game.ui._shipping_book
	for i: int in range(12,24):
		if snap().festival_missing_slots == 0: break
		var item: Dictionary = book.data.basket[i]
		if item.name not in ["盐水蛤蜊","海鱼","南瓜"] or item.limit == 0: continue
		await click(book.cells[0][i])
		await click(book.all)
		await click(book.submit)
	await key(KEY_ESCAPE)
	if not check(snap().festival_missing_slots == 0 and snap().shipping_used == missing, "enough room after shipping"): return false
	return check(walk(place("festival")).kind == 22, "return to stall")

# A headless window can be only 64 pixels wide. The renderer rounds
# translations on the output grid, so compare that grid, not world offsets.
func framing_matches(rise: float) -> bool:
	var screen: Transform2D = game.get_viewport().get_final_transform()
	var scale: Vector2 = screen.get_scale()*game.camera.zoom
	var center: Vector2 = screen*game.get_viewport().get_visible_rect().get_center()
	var target: Vector2 = game.camera.position+Vector2.UP*rise
	var actual: Vector2 = game.camera.position+game.camera.offset
	var expected := (center-target*scale).round()
	var drawn := center-actual*scale
	return absf(game._sea_view-rise)<.02 and drawn.distance_to(expected)<.01

func watch_sea(day: int) -> bool:
	# Stay until nightfall, then switch from the gift to the shore.
	for i: int in 2000:
		if i%10==0 and snap().minute>=1140.: break
		game.bridge.tick(.05)
	game._refresh()
	await key(KEY_M)
	if not check(game.ui.modal_kind()=="map","open chart after claiming"): return false
	var chart: Control = game.ui._map_view
	chart._ensure_caches()
	var hit := -1
	for i: int in chart._targets.size():
		var t: Dictionary = chart._targets[i]
		if t.key != "dike_sit": continue
		hit = i
		check(t.world_pos==place("dike_sit") and "18:00" in t.hint and ("水母" if day==56 else "河灯") in t.hint,"evening destination and hint")
		if t.pill_rect.has_area(): check(chart._closest_target(t.pill_rect.get_center())==i,"seat label is clickable")
	if not check(hit>=0,"night pin after collecting"): return false
	for i: int in chart._targets.size()+1:
		await key(KEY_TAB)
		if chart._hover_index==hit: break
	if not check(chart._hover_index==hit,"keyboard reaches evening pin"): return false
	await key(KEY_ENTER)
	for i: int in 300:
		if game.route.is_empty(): break
		game._physics_process(.05)
	game._refresh()
	if not check(snap().prompt.kind==9 and "坐下看海" in game.ui._prompt_text.text,"arrive on dike"): return false
	var s := snap()
	await key(KEY_E)
	if not check(snap().sitting and not snap().moving and snap().facing < -1.5 and snap().prompt.verb=="起身","face the water and sit"): return false
	check("V 留影" in game.ui._prompt_text.text and not game.ui._objective_panel.visible and not game.ui._status_chips_row.visible,"uncluttered waterline")
	var previous := 0.
	for frame: int in 180:
		game._advance_camera_choreography(1./60.)
		check(game._sea_view >= previous and game._sea_view <= 34.,"continuous pan without overshoot")
		previous=game._sea_view
	check(framing_matches(34.) and game.camera.position.y+game.camera.offset.y>=90.,"look over water, within bounds")
	var arrival: Vector2 = game.camera.offset
	await key(KEY_V)
	if not check(game._framing and not game.ui._root.visible,"V enters viewfinder"): return false
	for frame: int in 40: game._physics_process(.05)
	check(game.camera.offset==arrival and snap().minute==s.minute and snap().player==s.player,"photo holds camera, clock and player")
	await key(KEY_ESCAPE)
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(framing_matches(34.) and snap().sitting,"focus loss keeps the horizon still")
	game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	if day==56:
		await key(KEY_E)
	else:
		game.bridge.move(Vector2.LEFT,.05)
		game.bridge.move(Vector2.ZERO,.05)
		game._refresh()
	check(not snap().sitting and not game._framing and game.ui._root.visible,"stand up with E or take a step")
	for frame: int in 120: game._advance_camera_choreography(1./60.)
	check(framing_matches(0.),"return to ordinary pixel-aligned camera")
	check(game.ui._status_chips_row.visible,"restore status chips")
	return true

func collect(day: int, name: String) -> bool:
	if not await to_stall(day,name): return false
	var before := snap()
	check(not before.festival_open and not before.festival_claimed,"still setting up")
	var early: Dictionary = game.bridge.interact_player()
	check(not early.ok and "16:00" in early.message and before.inventory==snap().inventory and before.money==snap().money,"no early claim")
	for i: int in 6000:
		if i%10==0 and snap().minute>=960.0: break
		game.bridge.tick(0.05)
	game._refresh()
	var open := snap()
	if not check(open.festival_open and open.prompt.kind==22,"opening and exact interaction point"): return false
	var missing := int(open.festival_missing_slots)
	if day == 109: check(missing == 1, "keeping a year of festival souvenirs fills the basket")
	if missing > 0:
		if not check("先腾 %d 格" % missing in game.ui._prompt_text.text, "full basket prompt"): return false
		if not await make_room(missing): return false
		open = snap()
	if not check("领节礼" in game.ui._prompt_text.text, "ready for gift"): return false
	var tea := count("粗茶")
	var flowers := count("潮花")
	var thread := count("红线")
	await key(KEY_E)
	var after := snap()
	if not check(after.festival_claimed and after.money==open.money+(52 if day==72 else 2),"one payout"): return false
	check(count("粗茶")==tea+1 and count("潮花")==flowers+(2 if day==24 else 1),"complete gifts")
	check(count("红线")==thread+int(day==71),"only the lantern festival gives the thread")
	if day==13: check(count("草帽")==1,"egg festival keepsake")
	check("已收下" in game.ui._prompt_text.text,"claimed state is visible")
	await key(KEY_E)
	check(after.inventory==snap().inventory and after.money==snap().money,"second E is harmless")
	if day in [13,71,99,100,101,109]:
		if not check(game.bridge.save_game().ok and game.bridge.load_game().ok,"save and restore at stall"): return false
		game._refresh()
		check(snap().festival_claimed and game.bridge.claim_festival().code=="already_claimed","no duplicate after reload")
	if day in [56,71] and not await watch_sea(day): return false
	visits += 1
	print("FESTIVAL_DAY ",day," ",name," ",after.clock," ",after.player," money=",after.money)
	return true

func scenario() -> void:
	for day: int in range(1,113):
		var s := snap()
		if not check(s.day==day-1 and s.get("festival_name","")==Events.get(day,""),"calendar agrees with core"): return
		if Events.has(day):
			if not await collect(day,Events[day]): return
		else:
			check(game.bridge.query_at(place("festival")).kind!=22,"no false stall on ordinary days")
		if day<112 and not await night(): return
	check(visits==12,"all twelve festival days")
	print("FESTIVAL_YEAR visits=",visits," days=",snap().day+1)
