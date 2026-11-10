extends SceneTree
var checks:=0
var failures:=0
func _initialize() -> void: call_deferred("run")
func check(value: bool, label: String) -> void:
 checks+=1
 if not value: failures+=1;printerr("SUPPLY_DTO_FAIL ",label)
func run() -> void:
 if not ClassDB.class_exists("TideGameBridge"):printerr("SUPPLY_DTO_FAIL missing bridge");quit(1);return
 var b: Object=ClassDB.instantiate("TideGameBridge")
 var dir:=OS.get_environment("MOC_SUPPLY_FIXTURES")
 for mode in range(7):
  b.new_game(1);b.set_save_path(dir.path_join("supply-%d.txt" % mode))
  if not b.load_game().get("ok",false):check(false,"fixture %d" % mode);continue
  var data: Dictionary=b.fishing_supply_offers();var rows: Array=data.get("offers",[])
  check(data.get("ok",false) and data.get("revision")==2 and rows.size()==3,"DTO shape %d" % mode)
  if rows.size()!=3:continue
  for id in range(3):
   var code: String="";var message: String=""
   if mode==1 or mode==5:code="invalid_context";message="请在货郎到访时走近货郎担。"
   elif mode==2 and id!=2:code="insufficient_funds";message="零钱不够。"
   elif mode==3 or (mode==6 and id!=0):code="inventory_full";message="竹筐满了。"
   elif mode==4:code="busy";message="先结束钓鱼，再来买渔具。"
   var row: Dictionary=rows[id]
   check(row.get("offer_id")==id and row.get("reason")==code and row.get("reason_message")==message and row.get("can_buy")==(code==""),"reason and Chinese message %d/%d" % [mode,id])
 print("SUPPLY_DTO checks=",checks," failures=",failures)
 quit(1 if failures else 0)
