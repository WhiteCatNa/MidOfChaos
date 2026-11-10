extends SceneTree
var b: Object
var checks:=0
var failures:=0
var steps:=0
var savedir: String
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> bool:
 checks+=1
 if not ok: failures+=1;printerr("SUPPLY_BRIDGE_FAIL ",message)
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
func natural() -> void:
 b.new_game(20261106);b.set_save_path(savedir.path_join("natural.txt"))
 check(int(b.snapshot().money)==86,"new game has 86")
 check(tick_to_day(4),"natural first cart day")
 if not walk(place("cart")):return
 var cart: Dictionary=b.interact()
 print("CART_DEBUG day=",b.snapshot().day," clock=",b.snapshot().clock," player=",b.snapshot().player," query=",b.query_at(b.snapshot().player)," interaction=",cart)
 check(cart.get("kind")=="seeds","original cart entry preserved")
 var offers: Dictionary=cart.get("fishing_supplies",{})
 check(offers.get("ok",false) and offers.get("available",false) and offers.get("revision")==2,"cart exposes supply DTO")
 var rows: Array=offers.get("offers",[])
 if not check(rows.size()==3,"three offers"):return
 check(rows[0].get("offer_id")==0 and rows[0].get("price")==40 and rows[0].get("name")=="倒钩","barbed offer")
 check(rows[1].get("offer_id")==1 and rows[1].get("price")==80 and rows[1].get("name")=="精钩","quality offer")
 check(rows[2].get("offer_id")==2 and rows[2].get("price")==6 and rows[2].get("name")=="鱼饵","bait offer")
 rejects(0,1,"stale_revision")
 var bought: Dictionary=b.buy_fishing_supply(0,2)
 check(bought.get("ok",false) and bought.get("code")=="purchased" and bought.get("spent")==40 and bought.get("added")==1 and b.snapshot().money==46,"first purchase 86 to 46")
 rejects(1,2,"insufficient_funds")
 # Ship the existing wood stack; normal overnight settlement provides income.
 var inv: Array=b.snapshot().inventory;var wood:=-1
 for i in range(inv.size()):
  if str(inv[i].get("name"))=="木材" and int(inv[i].get("count",0))>0:wood=i;break
 if not check(wood>=0,"wood exists in new-game inventory"):return
 check(bool(b.swap_slot(wood).get("ok",false)),"select wood stack")
 if not walk(place("shipping")):return
 var shipped: Dictionary=b.interact()
 check(str(shipped.get("message","")).contains("出货箱"),"wood shipped")
 check(tick_to_day(11),"next natural cart visit")
 check(int(b.snapshot().money)>=80,"overnight actual shipping paid")
 if not walk(Vector2(100,285)):return
 if not walk(Vector2(180,300)):return
 if not walk(place("cart")):return
 cart=b.interact();check(cart.get("kind")=="seeds","second cart interaction")
 var before_money:=int(b.snapshot().money);bought=b.buy_fishing_supply(1,2)
 check(bought.get("ok",false) and bought.get("spent")==80 and bought.get("added")==1 and int(b.snapshot().money)==before_money-80,"second hook via earned money")
 var seeds: Dictionary=b.seed_cart()
 check(seeds.get("price")==24 and seeds.get("can_buy",false),"legacy seed offer and price")
 var seed_money:=int(b.snapshot().money);var seed_result: Dictionary=b.buy_seed()
 check(bool(seed_result.get("ok",false)) and int(b.snapshot().money)==seed_money-24,"legacy seed purchase retained")
 check(bool(b.save_game().get("ok",false)),"normal save")
 check(bool(b.load_game().get("ok",false)),"normal reload")
 var all: Dictionary=b.fishing_supply_offers();rows=all.get("offers",[])
 check(rows.size()==3 and rows[0].owned==1 and rows[1].owned==1,"both purchases survive save/load")
 print("SUPPLY_NORMAL checks=",checks," failures=",failures," steps=",steps," day=",b.snapshot().day)
func fixtures() -> void:
 var directory:=OS.get_environment("MOC_SUPPLY_FIXTURES")
 for mode in range(7):
  b.new_game(1);b.set_save_path(directory.path_join("supply-%d.txt" % mode))
  if not check(bool(b.load_game().get("ok",false)),"fixture load %d" % mode):continue
  if mode==0:
   var list: Dictionary=b.fishing_supply_offers()
   check(list.get("available",false) and list.get("offers",[]).size()==3,"fixture valid offers")
   rejects(-1,2,"invalid_offer");rejects(9223372036854775807,2,"invalid_offer");rejects(0,9223372036854775807,"stale_revision")
  elif mode==1 or mode==5:
   check(not b.fishing_supply_offers().get("available",true),"invalid context unavailable")
   rejects(0,2,"invalid_context")
  elif mode==2:rejects(0,2,"insufficient_funds")
  elif mode==3:rejects(0,2,"inventory_full")
  elif mode==4:
   var restored: Dictionary=b.fishing_data()
   check(restored.get("active",false) and restored.get("paused",false),"busy fixture restores real paused cast")
   check(not b.fishing_supply_offers().get("available",true),"busy unavailable")
   rejects(0,2,"busy")
  elif mode==6:
   var r: Dictionary=b.buy_fishing_supply(0,2)
   check(r.get("ok",false) and r.get("added")==1,"full bag matching stack succeeds")
 print("SUPPLY_FIXTURE_RESULT checks=",checks," failures=",failures)
func run() -> void:
 if not ClassDB.class_exists("TideGameBridge"):printerr("SUPPLY_BRIDGE_FAIL missing bridge");quit(1);return
 b=ClassDB.instantiate("TideGameBridge")
 savedir=OS.get_cache_dir().path_join("supply-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]);DirAccess.make_dir_recursive_absolute(savedir)
 natural();var prior:=checks;var old_fail:=failures;fixtures()
 print("SUPPLY_BRIDGE normal=",prior," fixture=",checks-prior," fixture_failures=",failures-old_fail," failures=",failures)
 quit(1 if failures else 0)
