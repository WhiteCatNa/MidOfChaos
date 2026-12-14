extends SceneTree
var checks:=0
var failures:=0
var b: Object
var directory: String
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> bool:
 checks+=1
 if not ok:failures+=1;printerr("MUSEUM_BRIDGE_FAIL ",label)
 return ok
func load_fixture(index: int) -> bool:
 b.new_game(1);b.set_save_path(directory.path_join("museum-%d.txt" % index))
 return check(b.load_game().get("ok",false),"fixture %d loads" % index)
func state() -> String:return JSON.stringify(b.snapshot())
func capture(name: String, value: Dictionary) -> void:
 var out:=OS.get_environment("MOC_MUSEUM_DTO_OUT")
 if out.is_absolute_path():
  var f:=FileAccess.open(out.path_join(name+".json"),FileAccess.WRITE)
  if f==null:check(false,"cannot save DTO "+name);return
  f.store_string(JSON.stringify(value,"  "));f.close()
func run() -> void:
 directory=OS.get_environment("MOC_MUSEUM_FIXTURES")
 if not directory.is_absolute_path():printerr("MUSEUM_BRIDGE_FAIL missing fixtures");quit(2);return
 b=ClassDB.instantiate("TideGameBridge")
 if not load_fixture(0):quit(1);return
 check(b.snapshot().scene_key=="museum" and b.snapshot().npcs.is_empty(),"museum supported without unrelated NPCs")
 var before:=state();var opened: Dictionary=b.interact()
 check(opened.get("ok",false) and opened.get("kind")=="museum" and opened.get("cabinet")==0,"open cabinet")
 check(state()==before,"opening never donates")
 var data: Dictionary=b.museum_data(170)
 check(data.get("ok",false) and data.get("artifact_total")==53 and data.get("mineral_total")==53 and data.get("total_count")==0,"counts")
 check(data.get("entries",[]).size()==55,"53 artifacts plus legacy specimens")
 capture("museum-ready",data)
 var selected: Dictionary=data.get("selected",{})
 check(selected.get("can_donate",false) and selected.get("consume_slot")==0 and selected.get("consume_count_before")==2 and selected.get("consume_quality")==3 and not str(selected.get("consume_quality_name","")).is_empty(),"preview actual first stack and quality")
 var rev_a:=int(data.revision);data=b.museum_data(171);var rev_b:=int(data.revision)
 check(rev_a!=rev_b,"different selection changes revision")
 before=state();var denied: Dictionary=b.museum_donate(170,rev_b)
 check(not denied.get("ok",true) and denied.get("code")=="stale" and denied.get("kind")=="museum_result" and state()==before,"selected A cannot be submitted under B revision")
 capture("museum-stale",denied)
 var absent: Dictionary=b.museum_data(172);check(absent.selected.get("code")=="not_owned","unowned entry")
 capture("museum-not-owned",absent)
 data=b.museum_data(170);var old_revision:=int(data.revision)
 check(b.swap_slot(9).get("ok",false),"mutate different inventory slot")
 before=state();denied=b.museum_donate(170,old_revision)
 check(denied.get("code")=="stale" and not denied.get("ok",true) and state()==before,"full inventory change invalidates revision atomically")
 data=b.museum_data(170);var actual_slot:=int(data.selected.consume_slot);var actual_count:=int(data.selected.consume_count_before)
 before=state();denied=b.museum_donate(9223372036854775807,int(data.revision))
 check(not denied.get("ok",true) and state()==before,"wide mismatched id rejected")
 data=b.museum_data(170);var success: Dictionary=b.museum_donate(170,int(data.revision))
 check(success.get("ok",false) and success.get("code")=="donated" and success.get("consumed_count")==1 and success.get("consume_slot")==actual_slot and success.get("consume_count_before")==actual_count and success.get("xp_delta")==8,"donation and exact consumed stack")
 capture("museum-donated",success)
 check(b.snapshot().inventory[actual_slot].get("count")==actual_count-1 and b.snapshot().museum.artifact_count==1 and b.snapshot().museum.total_count==1,"exact stack consumed and counts updated")
 before=state();denied=b.museum_donate(170,int(data.revision))
 check(denied.get("code")=="stale" and state()==before,"replay cannot donate twice after museum changed")
 data=b.museum_data(170);check(data.selected.get("code")=="already_donated" and not data.selected.get("can_donate",true),"duplicate correctly rejected")
 capture("museum-already-donated",data)
 b.museum_close();denied=b.museum_donate(170,int(data.revision))
 check(denied.get("kind")=="museum_result" and denied.get("code")=="not_open" and not denied.get("data",{}).get("ok",true),"close invalidates old revision")
 capture("museum-context-closed",denied)
 if not load_fixture(1):quit(1);return
 b.interact();data=b.museum_data(170);before=state()
 check(data.selected.get("code")=="reward_inventory_full" and not data.selected.get("can_donate",true),"fifth reward full preview")
 capture("museum-reward-full",data)
 denied=b.museum_donate(170,int(data.revision))
 check(not denied.get("ok",true) and denied.get("code")=="reward_inventory_full" and state()==before,"full reward bag rolls back everything")
 if not load_fixture(2):quit(1);return
 check(b.snapshot().scene_key=="smith" and b.snapshot().npcs.is_empty(),"smith supported without unrelated NPCs")
 before=state();opened=b.interact()
 check(opened.get("kind")=="geode" and opened.get("data",{}).get("geode_count")==2 and state()==before,"open geode menu is read-only")
 capture("geode-preview",opened)
 var reopened: Dictionary=b.load_game()
 check(reopened.get("ok",false) and b.open_geode().get("code")=="not_open","load invalidates geode context")
 opened=b.interact();check(opened.get("kind")=="geode","reopen anvil explicitly")
 var outcome: Dictionary=b.open_geode()
 capture("geode-opened",outcome)
 check(outcome.get("ok",false) and outcome.get("kind")=="geode_result" and outcome.get("code")=="opened","explicit geode succeeds")
 check(str(outcome.get("message","")).contains(str(outcome.get("item_name",""))) and not str(outcome.get("item_name","")).is_empty(),"actual reward name in Core message")
 var inventory: Array=b.snapshot().inventory
 check(inventory[0].get("count")==1 and inventory[1].get("count")==5,"geode used without smelting copper")
 b.close_interaction();before=state();outcome=b.open_geode()
 check(outcome.get("kind")=="geode_result" and outcome.get("code")=="not_open" and not outcome.get("data",{}).get("ok",true) and state()==before,"closed anvil cannot open")
 for entry in [[3,"not_owned"],[4,"inventory_full"]]:
  if not load_fixture(entry[0]):quit(1);return
  check(b.open_geode().get("code")=="not_open","anvil requires explicit open")
  b.interact();before=state();outcome=b.open_geode()
  check(not outcome.get("ok",true) and outcome.get("code")==entry[1] and outcome.get("kind")=="geode_result" and int(outcome.get("item_id",-1))==0 and outcome.get("data",{}).get("ok",false) and state()==before,"geode failure atomic "+entry[1])
  capture("geode-"+entry[1],outcome)
 if not load_fixture(5):quit(1);return
 opened=b.interact();check(opened.get("cabinet")==1,"mineral cabinet opens")
 data=b.museum_data(170);check(data.get("entries",[]).size()==53 and data.selected.get("code")=="wrong_cabinet","wrong category rejected without fallback")
 capture("museum-wrong-cabinet",data)
 before=state();denied=b.museum_donate(170,int(data.revision))
 check(denied.get("code")=="wrong_cabinet" and state()==before,"wrong cabinet donation preserves state")
 data=b.museum_data(194);capture("mineral-ready",data);success=b.museum_donate(194,int(data.revision))
 check(success.get("ok",false) and b.snapshot().museum.mineral_count==1 and b.snapshot().museum.artifact_count==0,"explicit mineral donation increments right cabinet")
 before=state()
 var placed: Dictionary=b.museum_data(194)
 check(placed.selected.code=="already_donated" and placed.selected.consume_slot==-1 and not placed.selected.can_donate,"last copy is in cabinet, no new debit")
 check(placed.entries[0].donated and placed.entries[0].owned_count==0 and state()==before,"viewing does not mutate the donation")
 print("MUSEUM_BRIDGE checks=",checks," failures=",failures)
 quit(1 if failures else 0)
