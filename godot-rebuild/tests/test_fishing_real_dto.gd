extends SceneTree
# Consumes recorded real Bridge dictionaries, but exercises UI only; there is
# no live Bridge, production Main, OS input or packaged PCK in this test.
const UI=preload("res://SampleUI.gd")
var checks:=0
var failures:=0
func _initialize() -> void: call_deferred("run")
func check(ok:bool, what:String) -> void:
 checks+=1
 if not ok:
  failures+=1
  printerr("FISH_DTO_UI_FAIL: ",what)
func read_fixture(dir:String,name:String) -> Dictionary:
 var path:=dir.path_join(name)
 if not FileAccess.file_exists(path):
  check(false,"missing recorded Bridge DTO "+path)
  return {}
 var value:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not value is Dictionary:
  check(false,"invalid DTO "+path)
  return {}
 print("FISH_DTO_INPUT ",name," sha256=",FileAccess.get_sha256(path))
 return value
func run() -> void:
 var dir:=OS.get_environment("MOC_FISH_DTO_DIR")
 if dir.is_empty() or not dir.is_absolute_path():
  printerr("FISH_DTO_UI_FAIL: explicit absolute MOC_FISH_DTO_DIR required")
  quit(2);return
 var active:=read_fixture(dir,"actual-active-dto.json")
 var no_bait:=read_fixture(dir,"actual-no-bait-dto.json")
 var terminal:=read_fixture(dir,"actual-terminal-dto.json")
 if failures>0: quit(1);return
 # JSON parsing produces floating-point numbers. Restore the integer fields
 # from the recorded Bridge schema before testing strict Variant typing.
 for result in [active,no_bait,terminal]:
  result.session_id=int(result.session_id)
  result.bait_cost=int(result.bait_cost)
  result.xp_delta=int(result.xp_delta)
  result.state.session_id=int(result.state.session_id)
  result.state.bait_count=int(result.state.bait_count)
  for award in result.awards: award.count=int(award.count)
 var font:=FontFile.new()
 var path:=ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
 if not FileAccess.file_exists(path) or font.load_dynamic_font(path)!=OK or not font.has_char(0x9c7c):
  printerr("FISH_DTO_UI_FAIL: source font invalid");quit(2);return
 var viewport:=SubViewport.new();viewport.size=Vector2i(1280,720);root.add_child(viewport)
 var ui=UI.new();viewport.add_child(ui);ui.build_ui(font,Callable())
 for size in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,1080)]:
  viewport.size=size;ui._resize();ui.show_fishing(active.state)
  await process_frame;await process_frame
  check(ui.modal_kind()=="fishing" and ui._fish_session==active.session_id,"active real session "+str(size))
  if ui.modal_kind()!="fishing": continue
  check(is_equal_approx(ui._fish_zone.position.x/ui._fish_track.size.x,float(active.state.bar_min)) and is_equal_approx(ui._fish_zone.size.x/ui._fish_track.size.x,float(active.state.bar_max)-float(active.state.bar_min)),"actual Core track bounds "+str(size))
  check("竹竿" in ui._fish_detail.text and "鱼饵 × 6" in ui._fish_detail.text and "从快捷栏选饵" in ui._fish_detail.text and active.state.bait_policy_label in ui._fish_detail.text,"actual rod/bait/policy "+str(size))
  check(ui._fish_detail.get_line_count()<=ui._fish_detail.get_visible_line_count(),"actual detail not clipped "+str(size))
  check("潮鱼" not in ui._fish_detail.text and "潮鱼" not in ui._fish_status.text,"no species leak while active "+str(size))
  ui.close_modal()
  ui.show_fishing(no_bait.state)
  await process_frame
  check("无饵" in ui._fish_detail.text,"actual no-bait state "+str(size))
  ui.close_modal()
  # Different recorded session: test only presentation of its terminal DTO.
  ui.show_fishing(terminal.state)
  ui.update_fishing_result(terminal)
  await process_frame
  check(terminal.code=="caught" and not terminal.awards.is_empty(), "real typed catch "+str(size))
  for award in terminal.awards:
   var line := "%s（%s） × %d" % [award.name, award.quality_name, award.count]
   check(line in ui._fish_result_text.text, "actual reward "+line+" "+str(size))
   check(award.name not in active.state.get("message", ""), "a start message never announces an award")
  check(ui.modal_kind()=="fishing_result" and "鱼饵消耗：1" in ui._fish_result_text.text and "钓鱼经验：+10" in ui._fish_result_text.text,"actual terminal award/cost "+str(size))
  ui.close_modal()
 print("FISH_DTO_UI checks=",checks," failures=",failures)
 viewport.queue_free();quit(1 if failures else 0)
