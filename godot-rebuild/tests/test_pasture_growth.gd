extends "coast_journey.gd"
## Six actual incubations, six young, no edited saves or starting items.
var young := {"coop":0, "barn":0}

func bring_home(door := "coop") -> bool:
	walk(place(door))
	if not snap().husbandry.can_bring_in_animals: return true
	var result: Dictionary = game.bridge.bring_in_animals()
	game._refresh()
	return check(result.ok and snap().husbandry.animals.is_empty(), "recall both herds")

func at_home(i: int) -> Dictionary:
	for row: Dictionary in snap().husbandry.animals:
		if row.index == i: return row
	return {}

func choose(id: int) -> bool:
	var inv: Array = snap().inventory
	for i: int in inv.size():
		if inv[i].id == id and inv[i].count > 0:
			game._command("swap", {"slot":i})
			return check(snap().inventory[snap().hotbar].id == id, "select gathered egg")
	return false

func egg_at(house: String, index: int) -> bool:
	# Collect at the source. In bad weather an animal might need care first.
	for day: int in 7:
		if not bring_home() or not await go(house,house): return false
		var row := at_home(index)
		if not check(not row.is_empty(), "adult present"): return false
		var q := walk(row.pos)
		if not check(q.kind == 35 and q.index == index, "reach egg layer"): return false
		await key(KEY_E)
		var gathered: bool = row.can_collect and choose(row.product_id)
		if not await back(): return false
		if gathered: return true
		if not await night(): return false
	return check(false, "no egg after a week")

func inspect(house: String, newborn_index: int, stage: int, kind: int) -> bool:
	if not bring_home() or not await go(house,house): return false
	var row := at_home(newborn_index)
	if not check(not row.is_empty(), "real new slot " + house): return false
	if not check(row.kind == kind and row.incubating == (stage > 0) and row.incubate_days == stage, "hatch stage " + str(stage)): return false
	check(snap().husbandry.get("incubation_days",-1)==stage, "shared indicator follows the egg, including after sleep")
	var spots:=0
	for bed:Dictionary in snap().husbandry.beds:
		if bed.index==newborn_index:
			spots+=1
			check(bed.kind==kind and bed.pos==row.pos,"adult straw lies at the projected place")
	check(spots==int(stage==0),"one nest until hatching, then one adult bed")
	var q := walk(row.pos)
	if not check(q.kind == 35 and q.index == newborn_index, "exact new herd member"): return false
	if stage > 0:
		await key(KEY_H)
		var ui: CanvasLayer = game.ui
		if not check(ui.modal_kind()=="animals" and ui._animal_selected.get("index")==newborn_index,"select incubating egg by exact slot"): return false
		var hatch: Dictionary = ui._animal_page.farm.get("hatch",{})
		check(hatch.get("incubate_days")==stage and hatch.get("area_id")==row.area_id and hatch.get("name")==row.name,"one countdown for both houses")
		check(ui._animal_pet.disabled and not ui._animal_care.disabled,"egg inspection only")
		check(ui._pasture_book._painting._egg and ui._pasture_book._painting._sitter!=null,"draw the right egg, not an adult")
		check(("%d 天" % stage) in ui._pasture_book._yield.text,"left page countdown")
		await click(ui._animal_care)
		check(at_home(newborn_index)==row and ui._animal_selected.get("incubate_days")==stage,"read-only H inspection")
		await key(KEY_ESCAPE)
		game._refresh()
		await key(KEY_E)
		check(at_home(newborn_index) == row, "inspection cannot start feeding")
	else:
		check(not row.fed and not row.petted and not row.produce_ready, "newborn starts clean")
		await key(KEY_E)
		check(at_home(newborn_index).petted, "care for newborn")
	return await back()

func add(house: String, index: int, kind: int) -> bool:
	if not await egg_at(house,index): return false
	if not await go("coop","coop"): return false
	var incubator := Vector2.INF
	for f: Dictionary in snap().husbandry.facilities:
		if f.key == "incubator": incubator = f.pos
	if not check(incubator.is_finite(), "one shared incubator"): return false
	walk(incubator)
	check(snap().husbandry.get("incubation_days",-1)==0, "no egg left from prior hatch")
	await key(KEY_E)
	check(snap().husbandry.get("incubation_days",-1)==2, "light in the coop even when the hatchling will live in the barn")
	check(snap().prompt.verb=="查看", "busy incubator offers inspection")
	var before := snap()
	var info: Dictionary = game.bridge.interact_player()
	var destination := "牲口棚" if house=="barn" else "鸡舍"
	check(info.ok and info.action=="inspect_incubation" and destination in info.message and "2天" in info.message,"busy machine reports duration and destination")
	check(before.inventory==snap().inventory and before.husbandry==snap().husbandry, "inspection without adding or consuming")
	check(destination in game.ui._husbandry_lines[3].text and "2 天" in game.ui._husbandry_lines[1].text, "incubator card points to the nest")
	if not await back(): return false
	var slot: int = 5 + young[house]
	if not await inspect(house,slot,2,kind): return false
	if not await night() or not await inspect(house,slot,1,kind): return false
	if not check(game.bridge.save_game().ok and game.bridge.load_game().ok, "resume one night before hatching"): return false
	game._refresh()
	if not await night() or not await inspect(house,slot,0,kind): return false
	young[house] += 1
	print("YOUNG ",snap().clock," ",house," index=",slot," kind=",kind)
	return true

func scenario() -> void:
	# First care starts the dinosaur's laying cycle.
	if not await go("barn","barn"): return
	walk(at_home(4).pos)
	await key(KEY_E)
	if not await back(): return
	for i: int in 3:
		if not await add("coop",i,[0,4,1][i]): return
		if not await add("barn",4,9): return
	if not check(young.coop == 3 and young.barn == 3, "both houses filled naturally"): return
	for i: int in 14:
		if not bring_home(): return
		for tick: int in 2000:
			if snap().minute >= 365: break
			game.bridge.tick(.05)
		game._refresh()
		if snap().husbandry.can_release_animals: break
		if not await night(): return
	if not check(game.bridge.let_out_animals().ok, "clear morning pasture"): return
	game._refresh()
	var herd: Array = snap().husbandry.animals
	if not check(herd.size() == 16, "all 16 visible on pasture"): return
	await key(KEY_H)
	if not check(game.ui.modal_kind()=="animals","open full pasture book"): return
	check(game.ui._animal_page.farm.pasture_kinds.size()==16 and game.ui._pasture_book._painting._flock.size()==16,"full group picture after six hatchings")
	await key(KEY_ESCAPE)
	game._refresh()
	for row: Dictionary in herd:
		var q := walk(row.pos)
		if not check(q.kind == 35 and q.index == row.index and q.animal_area == row.area_id, "reach member " + row.name): return
		await key(KEY_E)
		check(snap().husbandry.animals.size() == 16, "no animals displaced by care")
	if not bring_home("barn"): return
	for house: String in ["coop", "barn"]:
		if not await go(house,house): return
		check(snap().husbandry.animals.size() == 8, "eight returned to " + house)
		if not await back(): return
	print("GROWTH ",snap().clock," ",young)
