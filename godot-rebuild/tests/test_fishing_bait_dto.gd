extends SceneTree
var checks:=0
var failures:=0
func _initialize() -> void:call_deferred("run")
func check(ok: bool, label: String) -> bool:
 checks+=1
 if not ok:failures+=1;printerr("BAIT_DTO_FAIL ",label)
 return ok
func inventory_count(b: Object, name: String) -> int:
 var n:=0
 for row: Dictionary in b.snapshot().inventory:
  if row.get("name")==name:n+=int(row.get("count",0))
 return n
func catch_fish(b: Object, token: int) -> Dictionary:
 var result: Dictionary={}
 for i in range(4000):
  var state: Dictionary=b.fishing_data()
  if not state.get("active",false):break
  var gap: float=state.fish_center-state.bar_center
  result=b.fishing_step(token,0 if abs(gap)<.02 else (1 if gap>0 else -1),1.0/60.0)
 return result
func run() -> void:
 var dir:=OS.get_environment("MOC_BAIT_BRIDGE_FIXTURES")
 if not dir.is_absolute_path():printerr("BAIT_DTO_FAIL fixture directory");quit(2);return
 var b: Object=ClassDB.instantiate("TideGameBridge")
 if b==null:printerr("BAIT_DTO_FAIL bridge unavailable");quit(2);return
 b.new_game(1);b.set_save_path(dir.path_join("bait-0.txt"))
 if not check(b.load_game().get("ok",false),"mixed fixture loads"):quit(1);return
 var start: Dictionary=b.fishing_begin(0)
 if not check(start.get("ok",false),"ordinary selected cast starts"):quit(1);return
 var d: Dictionary=start.state
 check(d.bait_name=="鱼饵" and d.bait_count==6 and d.bait_kind==1 and abs(float(d.bait_loss_per_second)-.12)<.0001,"normal selected despite deluxe owned")
 check(d.bait_effect_text=="鱼饵：脱离绿条时进度流失更慢，每秒回退12个百分点；成功起网消耗1份。","normal exact UTF-8 effect")
 var frozen:=JSON.stringify(b.snapshot());var frozen_fish:=JSON.stringify(b.fishing_data())
 check(b.swap_slot(1).get("code")=="busy" and b.select_hotbar(1).get("code")=="busy" and b.gift(0).get("code")=="busy","active configuration mutations blocked")
 check(JSON.stringify(b.snapshot())==frozen and JSON.stringify(b.fishing_data())==frozen_fish,"rejection keeps snapshot and session")
 var first:=catch_fish(b,int(start.session_id));check(first.get("code")=="caught" and first.get("bait_cost")==1,"ordinary caught consumes one")
 d=b.fishing_data();check(d.bait_count==5 and d.bait_name=="鱼饵","terminal current selected-stack count")
 var deluxe_index:=-1
 for i in range(b.snapshot().inventory.size()):
  if b.snapshot().inventory[i].get("name")=="精饵":deluxe_index=i;break
 if not check(deluxe_index>=0,"deluxe stack present"):quit(1);return
 check(b.swap_slot(deluxe_index).get("ok",false),"select deluxe stack through public API")
 d=b.fishing_data();check(d.bait_name=="鱼饵" and d.bait_count==0 and d.prepared_bait_name=="精饵" and d.prepared_bait_count==2,"terminal last choice separate from prepared slot")
 start=b.fishing_begin(0)
 if not check(start.get("ok",false),"deluxe selected cast starts"):quit(1);return
 d=start.state;check(d.bait_name=="精饵" and d.bait_count==2 and d.bait_kind==2 and abs(float(d.bait_loss_per_second)-.06)<.0001,"deluxe selected correctly")
 check(d.bait_effect_text=="精饵：脱离绿条时进度流失更慢，每秒回退6个百分点；成功起网消耗1份。","deluxe exact UTF-8 effect")
 var second:=catch_fish(b,int(start.session_id));check(second.get("code")=="caught" and second.get("bait_cost")==1 and b.fishing_data().bait_count==1,"deluxe caught decrements selected stack")
 check(b.select_hotbar(2).get("ok",false),"select non-bait slot")
 d=b.fishing_data();check(d.bait_name=="精饵" and d.bait_count==1 and d.prepared_bait_name=="无饵","last deluxe state and next no-bait preview")
 var normal_before:=inventory_count(b,"鱼饵");var deluxe_before:=inventory_count(b,"精饵")
 start=b.fishing_begin(0)
 if not check(start.get("ok",false),"no-bait cast starts"):quit(1);return
 d=start.state;check(d.bait_name=="无饵" and d.bait_count==0 and d.bait_kind==0 and abs(float(d.bait_loss_per_second)-.18)<.0001,"no-bait selected despite bait owned")
 check(d.bait_effect_text=="无饵也能钓鱼；脱离绿条时每秒回退18个百分点。","no-bait exact UTF-8 effect")
 var third:=catch_fish(b,int(start.session_id));check(third.get("code")=="caught" and third.get("bait_cost")==0 and inventory_count(b,"鱼饵")==normal_before and inventory_count(b,"精饵")==deluxe_before,"no-bait catch preserves all bait")
 b.new_game(1);b.set_save_path(dir.path_join("bait-1.txt"))
 if not check(b.load_game().get("ok",false),"split-stack fixture loads"):quit(1);return
 start=b.fishing_begin(0)
 if not check(start.get("ok",false),"single selected stack cast starts"):quit(1);return
 check(start.state.bait_slot==1 and start.state.bait_count==1,"selected last unit is visible")
 var final:=catch_fish(b,int(start.session_id));d=b.fishing_data()
 check(final.get("code")=="caught" and final.get("bait_cost")==1,"selected final unit consumed in caught transaction")
 check(b.snapshot().inventory[0].get("name")=="鱼饵" and b.snapshot().inventory[0].get("count")==4,"other same-kind stack unchanged")
 check(d.bait_count==0,"terminal does not report captured count after slot exhausted")
 print("BAIT_DTO checks=",checks," failures=",failures)
 quit(1 if failures else 0)
