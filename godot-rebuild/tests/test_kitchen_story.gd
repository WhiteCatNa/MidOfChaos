extends "coast_journey.gd"
## The first silver egg must be visible and cancellable. Use normal chores,
## the real stove and player inputs. No clock or inventory injection.
func amount(name1: String) -> int:
	var sum := 0
	for row: Dictionary in snap().inventory:
		if row.name==name1: sum+=int(row.count)
	return sum

func prepare() -> bool:
	for house: String in ["coop","barn"]:
		if not await go(house,house): return false
		for animal: Dictionary in snap().husbandry.animals:
			if not animal.produce_ready: continue
			if not check(walk(animal.pos).kind==35,"walk to ready animal"): return false
			if not check(game.bridge.interact_player().ok,"collect directly"): return false
		if not await back(): return false
	return true

func open_book() -> bool:
	if not await go("home","home"): return false
	if not check(walk(place("stove")).kind==7,"at stove"): return false
	await key(KEY_E)
	return check(game.ui.modal_kind()=="cook" and game.ui._kitchen!=null,"open the recipe book")

func wait_again() -> void:
	await create_timer(0.33).timeout

func fit(line: Label, what: String) -> void:
	if line.text.is_empty(): return
	var font: Font = line.get_theme_font("font")
	var length := font.get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,line.get_theme_font_size("font_size")).x
	check(length<=line.size.x+1.0,"%s width %.1f / %.1f %s" % [what,length,line.size.x,line.text])

func navigate() -> void:
	var page = game.ui._kitchen
	check(page.group==0 and page.shown.size()==11,"11 of 92 immediately available")
	check(page.selected==3 and page.book[3].limit==3,"pot limit shown")
	check("上限" in page.legend.text,"tea is a capacity, not an ingredient cost")
	await key(KEY_F)
	check(page.filter_button.text.contains("垂钓手感") and page.shown.size()==3,"show three fish helpers")
	check(page.benefit.text.contains("范围更宽"),"describe what changes")
	await key(KEY_TAB)
	check(page.group==1 and page.shown.size()==3 and page.submit.disabled,"three family fish recipes, missing stock")
	await key(KEY_TAB)
	check(page.group==2 and page.shown.size()==16,"all recipes with fishing effect")
	for i: int in 6: await click(page.filter_button)
	check(page.effect==0 and page.shown.size()==92,"mouse resets filter")
	await key(KEY_END)
	check(page.selected==91 and page.pages.text=="16 / 16 页","last page")
	await key(KEY_LEFT)
	check(page.selected==85 and page.pages.text=="15 / 16 页","page left retains row")
	await click(page.next)
	check(page.selected==91,"mouse page right")
	await key(KEY_HOME)
	check(page.selected==0,"home key")
	var textures := {}
	var seen := {}
	var prior := snap()
	for i: int in 92:
		if i: await key(KEY_DOWN)
		if not check(page.selected==i,"keyboard can reach recipe %d" % i): return
		var recipe: Dictionary=page.book[i]
		check(recipe.ingredients.size()<=2 and page.title.text==recipe.name and page.detail.text==recipe.desc,"title, notes, ingredient rows")
		check(page.illustration.texture!=null and page.illustration.texture==game.ui._icon(recipe.icon),"shared serving picture")
		check(not textures.has(recipe.icon) and not seen.has(recipe.item_id),"unique dish and picture key")
		textures[recipe.icon]=true
		seen[recipe.item_id]=true
		check(page.submit.disabled!=recipe.available,"stove availability and plan agree")
		check(page.detail.get_line_count()<=2 and page.detail.get_visible_line_count()==page.detail.get_line_count(),"no clipped lines in "+recipe.name)
		for line: Label in [page.amount,page.title,page.boost,page.effects_line,page.benefit,page.status,page.hint,page.legend,page.requirements[0],page.requirements[1],page.measures[0],page.measures[1],page.names[i%6],page.tags[i%6]]:
			fit(line,recipe.name)
		if i==5:
			check(page.status.text.contains("秋天") and page.tags[5].text=="秋天","seasonal reason separate from ingredient shortage")
			await key(KEY_ENTER)
		elif i==11:
			check("鱼塘" in page.requirements[0].text and page.measures[0].text=="0 / 1","how to obtain roe")
		elif i==39 or i==69:
			check(recipe.ingredients.size()==1 and page.measures[0].text=="2 / 6","two seaweed rows are one real cost")
	check(prior.inventory==snap().inventory and prior.minute==snap().minute,"browsing and unavailable dishes are free")
	await click(page.groups[0])
	check(page.selected==3,"return to available tab")

func cook_and_reload() -> void:
	var page = game.ui._kitchen
	await click(page.cells[2])
	check(page.selected==7 and "银星" in page.requirements[0].text and "带星" in page.submit.text,"egg warning before spending")
	var before := snap()
	await key(KEY_ENTER)
	check(page.confirming and "确认" in page.submit.text and before.inventory==snap().inventory,"first press asks only")
	await key(KEY_ESCAPE)
	check(not page.confirming and game.ui.modal_kind()=="cook" and amount("鸡蛋")==1,"cancel spares the egg")
	await wait_again()
	await click(page.submit)
	check(page.confirming and amount("鸡蛋")==1,"mouse also asks")
	await click(page.submit)
	check(amount("鸡蛋")==1 and amount("煎蛋")==0,"no accidental double click")
	await wait_again()
	await click(page.submit)
	check(amount("鸡蛋")==0 and amount("煎蛋")==1,"confirmed serving consumes one egg")
	check(game.ui._kitchen==page and page.selected==7 and page.submit.disabled and not page.confirming,"last egg cannot switch to a different recipe")
	check(page.book[7].made and "1 / 12" in page.progress.text,"family count persisted")
	await key(KEY_ENTER)
	check(amount("煎蛋")==1,"disabled command does nothing")
	await key(KEY_DOWN)
	check(page.selected==17 and not page.shown.has(7),"explicit selection releases the just-made row")
	var milk := amount("鲜奶")
	check(milk==2 and page.requirements[0].text.contains("银星"),"know the grade of the milk")
	await wait_again()
	await key(KEY_ENTER)
	await wait_again()
	await key(KEY_ENTER)
	check(amount("双皮奶")==1 and amount("鲜奶")==milk-1 and page.book[17].owned_count==1,"cook one serving on the same page")
	check(page.book[17].food_buff_name=="海运亨通" and page.book[17].stamina==18,"preview agrees with meal")
	await key(KEY_HOME)
	check(page.selected==3,"select tea")
	for i: int in 3:
		await wait_again()
		await key(KEY_ENTER)
		check(amount("粗茶")==i+1,"brew to limit one at a time")
	check(page.submit.disabled and page.selected==3 and "先喝掉" in page.status.text,"full tea pot shown honestly")
	await key(KEY_ENTER)
	check(amount("粗茶")==3,"fourth cup refused")
	await key(KEY_DOWN)
	check(page.selected==6 and page.book[6].charges==4,"seasonal jar measured")
	var wine := amount("米酒")
	await wait_again()
	await key(KEY_ENTER)
	check(page.book[6].charges==3 and amount("米酒")==wine+1,"one charge for one warmed bottle")
	await key(KEY_ESCAPE)
	check(not game.ui.is_modal_open(),"close")
	game._command("cook",{"index":6})
	check(amount("米酒")==wine+1,"stale button after close cannot cook")
	var basket: Array = snap().inventory
	check(game.bridge.save_game().ok,"save cooked basket")
	check(game.bridge.load_game().ok,"load cooked basket")
	game._refresh()
	check(basket==snap().inventory and amount("双皮奶")==1,"basket survives reload")
	var list: Array=game.bridge.recipe_list()
	check(list[3].made and list[6].made and list[7].made and list[6].charges==3,"loads family history and jar")
	await key(KEY_TAB)
	var slot := -1
	for i: int in basket.size():
		if basket[i].name=="双皮奶" and basket[i].count==1: slot=i
	if check(slot>=0 and game.ui.modal_kind()=="bag","open cooked dish in the bag"):
		await click(game.ui._bag_cells[slot])
		var meal: Dictionary = snap().inventory[slot]
		check(meal.icon==8017 and meal.edible and meal.stamina==18 and meal.food_buff==6,"bag identity and effect")
		await key(KEY_F)
		check(amount("双皮奶")==0 and snap().food_buff==6 and snap().food_buff_days==1,"first bite from the bag")

func scenario() -> void:
	if not await prepare() or not await open_book(): return
	await navigate()
	if failures>0: return
	await cook_and_reload()
