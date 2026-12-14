extends SceneTree
var b: Object
var checks:=0
var failures:=0
var steps:=0
var savedir: String
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> bool:
 checks+=1
 if not ok: failures+=1;printerr("BAIT_SUPPLY_FAIL ",message)
 return ok
func place(key: String) -> Vector2:
 for p: Dictionary in b.snapshot().get("places",[]):
  if str(p.get("key"))==key: return p.pos
 check(false,"missing place "+key)
 return Vector2.ZERO
func walk(goal: Vector2) -> bool:
 var path: Array=b.path_to(goal)
 if not check(not path.is_empty(),"path "+str(goal)):return false
 for point: Vector2 in path:
  for i in range(400):
   var before: Vector2=b.snapshot().player
   if before.distance_to(point)<0.6:break
   b.move_towards(point,0.025);b.tick(0.025);steps+=1
   if Vector2(b.snapshot().player).distance_to(before)<0.0001:
    print("BLOCK_DEBUG goal=",goal," waypoint=",point," pos=",before," query=",b.query_at(before))
    return check(false,"blocked "+str(point))
 return check(Vector2(b.snapshot().player).distance_to(goal)<2,"arrive "+str(goal))
func tick_to_day(day: int) -> bool:
 for i in range(100000):
  if i%20==0 and int(b.snapshot().get("day",0))>=day:return true
  b.tick(0.05)
 return check(false,"day timeout %d" % day)
func fingerprint() -> String:
 return JSON.stringify(b.snapshot())
func rejects(id: int, rev: int, code: String) -> void:
 var before:=fingerprint();var result: Dictionary=b.buy_fishing_supply(id,rev)
 check(not result.get("ok",true) and result.get("code")==code and result.get("spent")==0 and result.get("added")==0,"reject "+code)
 check(fingerprint()==before,"reject preserves state "+code)
func item_count(name: String) -> int:
 var total:=0
 for row: Dictionary in b.snapshot().inventory:
  if row.get("name")==name: total+=int(row.get("count",0))
 return total
func run() -> void:
 if not ClassDB.class_exists("TideGameBridge"):printerr("BAIT_SUPPLY_FAIL no bridge");quit(1);return
 b=ClassDB.instantiate("TideGameBridge");b.new_game(20261106)
 savedir=OS.get_cache_dir().path_join("bait-supply-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]);DirAccess.make_dir_recursive_absolute(savedir)
 b.set_save_path(savedir.path_join("slot.txt"))
 for i in range(10000):
  if i%10==0 and b.snapshot().flats_walkable:break
  b.tick(.05)
 check(bool(b.snapshot().flats_walkable),"natural low tide")
 for pos in [Vector2(200,155),Vector2(230,150),Vector2(260,155)]:
  if not walk(pos):quit(1);return
  if not check(b.query_at(b.snapshot().player).get("title")=="沙地","actual sand"):quit(1);return
  b.interact()
  if item_count("沙虫")>0:break
 if not check(item_count("沙虫")>0,"natural sandworm gained"):quit(1);return
 if not walk(place("home")):quit(1);return
 check(b.interact().get("ok",false) and b.snapshot().scene_key=="home","enter home")
 if not walk(place("craft")):quit(1);return
 var recipe:=-1
 for row: Dictionary in b.craft_list():
  if row.get("name")=="鱼饵":recipe=int(row.index);break
 check(recipe>=0,"S1 bait recipe exposed")
 if recipe>=0:
  var before_bait:=item_count("鱼饵");var before_worm:=item_count("沙虫")
  var made: Dictionary=b.craft(recipe)
  check(made.get("ok",false) and item_count("鱼饵")==before_bait+1 and item_count("沙虫")==before_worm-1,"normal Sandworm1 produces Bait1")
 if not walk(Vector2(80,88)):quit(1);return
 check(b.interact().get("ok",false) and b.snapshot().scene_key=="overworld","leave home")
 check(tick_to_day(4),"normal cart day")
 if not walk(place("cart")):quit(1);return
 var cart: Dictionary=b.interact();check(cart.get("kind")=="seeds","real cart")
 var sheet: Dictionary=b.fishing_supply_offers();var row: Dictionary={}
 for offer: Dictionary in sheet.get("offers",[]):
  if offer.get("name")=="鱼饵":row=offer
 check(not row.is_empty() and row.get("price")==6,"S4 bait offer price 6")
 if not row.is_empty():
  var before_money:=int(b.snapshot().money);var before_bait:=item_count("鱼饵")
  var bought: Dictionary=b.buy_fishing_supply(int(row.offer_id),int(sheet.revision))
  check(bought.get("ok",false) and bought.get("spent")==6 and bought.get("added")==1 and int(b.snapshot().money)==before_money-6 and item_count("鱼饵")==before_bait+1,"normal S4 purchase atomic")
  check(b.save_game().get("ok",false) and b.load_game().get("ok",false) and item_count("鱼饵")==before_bait+1,"bait purchase saved and loaded")
 if not walk(preload("fishing_route.gd").standing(b)):quit(1);return
 for i in range(4000):
  if float(b.snapshot().minute)>=360:break
  b.tick(.05)
 var bait_slot:=-1
 for i in range(b.snapshot().inventory.size()):
  if b.snapshot().inventory[i].get("name")=="鱼饵":bait_slot=i;break
 if not check(bait_slot>=0 and b.swap_slot(bait_slot).get("ok",false),"select acquired bait"):quit(1);return
 var before_cast:=item_count("鱼饵");var cast: Dictionary=b.interact()
 if not check(cast.get("ok",false) and cast.get("code")=="active" and cast.state.bait_name=="鱼饵","cast using acquired bait"):quit(1);return
 var outcome: Dictionary={}
 for i in range(4000):
  var state: Dictionary=b.fishing_data()
  if not state.get("active",false):break
  var gap: float=state.fish_center-state.bar_center
  outcome=b.fishing_step(int(cast.session_id),0 if abs(gap)<.02 else (1 if gap>0 else -1),1.0/60.0)
 check(outcome.get("code")=="caught" and outcome.get("bait_cost")==1 and item_count("鱼饵")==before_cast-1,"actual catch consumes acquired bait")
 print("BAIT_SUPPLY_NORMAL checks=",checks," failures=",failures," steps=",steps)
 quit(1 if failures else 0)
