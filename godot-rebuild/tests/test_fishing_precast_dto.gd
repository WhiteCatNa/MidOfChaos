extends SceneTree
var checks:=0
var failures:=0
const NORMAL:="鱼饵：脱离绿条时进度流失更慢，每秒回退12个百分点；成功起网消耗1份。"
const DELUXE:="精饵：脱离绿条时进度流失更慢，每秒回退6个百分点；成功起网消耗1份。"
const NONE:="无饵也能钓鱼；脱离绿条时每秒回退18个百分点。"
func _initialize() -> void:call_deferred("run")
func check(ok: bool, label: String) -> bool:
 checks+=1
 if not ok:failures+=1;printerr("PRECAST_DTO_FAIL ",label)
 return ok
func prepared(b: Object, name: String, count: int, text: String) -> void:
 var f: Dictionary=b.fishing_data()
 check(f.get("prepared_bait_name")==name and f.get("prepared_bait_count")==count and f.get("prepared_bait_effect_text")==text,"prepared exact UTF8 "+name)
func finish_cast(b: Object, token: int) -> Dictionary:
 var result: Dictionary={}
 for i in range(4000):
  var f: Dictionary=b.fishing_data()
  if not f.get("active",false):break
  var gap: float=f.fish_center-f.bar_center
  result=b.fishing_step(token,0 if abs(gap)<.02 else (1 if gap>0 else -1),1.0/60.0)
 return result
func run() -> void:
 var dir:=OS.get_environment("MOC_BAIT_BRIDGE_FIXTURES")
 if not dir.is_absolute_path():printerr("PRECAST_DTO_FAIL fixture directory");quit(2);return
 var b: Object=ClassDB.instantiate("TideGameBridge")
 var other: Object=ClassDB.instantiate("TideGameBridge")
 b.new_game(1);other.new_game(1)
 b.set_save_path(dir.path_join("bait-0.txt"));other.set_save_path(dir.path_join("bait-0.txt"))
 if not check(b.load_game().get("ok",false) and other.load_game().get("ok",false),"both fixed fixtures load"):quit(1);return
 var snapshot: Dictionary=b.snapshot()
 check(snapshot.prompt.get("is_fishing_precast_target",false),"real selected fishing target flagged")
 prepared(b,"鱼饵",6,NORMAL)
 var before:=JSON.stringify(snapshot);var fish_before:=JSON.stringify(b.fishing_data())
 for i in range(20): b.snapshot();b.fishing_data()
 check(JSON.stringify(b.snapshot())==before and JSON.stringify(b.fishing_data())==fish_before,"repeated reads preserve entire public state")
 var cast: Dictionary=b.fishing_begin(0);var control: Dictionary=other.fishing_begin(0)
 if not check(cast.get("ok",false) and control.get("ok",false),"matching casts begin"):quit(1);return
 check(JSON.stringify(cast.state)==JSON.stringify(control.state),"read-only preflight preserves same-seed cast and RNG")
 check(not b.snapshot().prompt.get("is_fishing_precast_target",true),"active cast hides prompt")
 check(b.fishing_pause(int(cast.session_id)).get("ok",false),"pause")
 check(not b.snapshot().prompt.get("is_fishing_precast_target",true),"paused cast hides prompt")
 check(b.fishing_resume(int(cast.session_id)).get("ok",false),"resume")
 var caught:=finish_cast(b,int(cast.session_id))
 check(caught.get("code")=="caught" and caught.get("bait_cost")==1,"normal selected bait caught")
 check(b.snapshot().prompt.get("is_fishing_precast_target",false),"terminal at current spot shows prompt")
 var deluxe_index:=-1
 for i in range(b.snapshot().inventory.size()):
  if b.snapshot().inventory[i].get("name")=="精饵":deluxe_index=i;break
 if not check(deluxe_index>=0 and b.swap_slot(deluxe_index).get("ok",false),"select deluxe"):quit(1);return
 prepared(b,"精饵",2,DELUXE)
 var terminal: Dictionary=b.fishing_data()
 check(terminal.get("bait_name")=="鱼饵" and terminal.get("bait_effect_text")==NORMAL and terminal.get("prepared_bait_effect_text")==DELUXE,"previous cast and next selection stay distinct")
 check(b.select_hotbar(2).get("ok",false),"select nonbait")
 prepared(b,"无饵",0,NONE)
 var path: Array=b.path_to(Vector2(175,220))
 if not check(not path.is_empty(),"path away from spot"):quit(1);return
 for point: Vector2 in path:
  for i in range(400):
   if Vector2(b.snapshot().player).distance_to(point)<.6:break
   b.move_towards(point,.025)
 check(not b.snapshot().prompt.get("is_fishing_precast_target",true),"historical terminal spot does not flag away position")
 for entry in [["precast-exhausted.txt","exhausted"],["precast-night.txt","no_fish"]]:
  b.new_game(1);b.set_save_path(dir.path_join(entry[0]));
  if not check(b.load_game().get("ok",false),"load "+entry[0]):continue
  check(b.snapshot().prompt.get("is_fishing_precast_target",false),"precast target independent of "+entry[1])
  var refused: Dictionary=b.fishing_begin(0)
  check(not refused.get("ok",true) and refused.get("code")==entry[1],"actual begin still rejects "+entry[1])
 print("PRECAST_DTO checks=",checks," failures=",failures)
 quit(1 if failures else 0)
