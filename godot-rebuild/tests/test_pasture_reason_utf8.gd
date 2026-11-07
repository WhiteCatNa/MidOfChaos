extends SceneTree
# Core-authored fixtures + actual matching GDExtension; no OS or PCK claim.
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, desc: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  printerr("PASTURE_UTF8_FAIL: ", desc)
func run() -> void:
 var dir := OS.get_environment("MOC_PASTURE_REASON_FIXTURES")
 if dir.is_empty() or not dir.is_absolute_path():
  printerr("PASTURE_UTF8_FAIL: fixture directory required")
  quit(2)
  return
 var b: Object = ClassDB.instantiate("TideGameBridge")
 if b == null:
  printerr("PASTURE_UTF8_FAIL: GDExtension unavailable")
  quit(2)
  return
 var expected := ["走近棚舍门。", "还没有可以放牧的动物。", "天气不适合放牧。", "夜间动物留在棚里。", ""]
 for i in range(expected.size()):
  b.new_game(9234)
  b.set_save_path(dir.path_join("reason-%d.txt" % i))
  if not b.load_game().get("ok", false):
   check(false,"Core fixture %d loads" % i)
   continue
  var direct: Dictionary = b.husbandry_data()
  var whole: Dictionary = b.snapshot()
  var snap: Dictionary = whole.husbandry
  print("PASTURE_FIXTURE ",i," scene=",whole.scene_key," player=",whole.player," clock=",whole.clock," weather=",whole.weather," reason=",direct.get("pasture_reason"))
  if i == 0: check(Vector2(whole.player).distance_to(Vector2(80,88)) > 20, "far from interior door")
  elif i == 1: check(direct.get("total_animals") == 0, "no adult fixture")
  elif i == 2: check(whole.weather == "雨", "weather fixture is actually rainy after load")
  elif i == 3: check(str(whole.clock).contains("20:00"), "night fixture remains nighttime after load")
  elif i == 4: check(direct.get("can_release_animals") == true, "clear daytime door fixture allows release")
  check(direct.get("pasture_reason") == expected[i], "exact UTF-8 direct %d: %s" % [i, direct.get("pasture_reason")])
  check(snap.get("pasture_reason") == expected[i], "exact UTF-8 snapshot %d" % i)
 print("PASTURE_UTF8 checks=",checks," failures=",failures)
 b = null
 quit(1 if failures else 0)
