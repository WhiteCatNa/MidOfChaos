extends SceneTree
## Actual extension, private Core-generated fixtures. No native window or player-save claim.
var checks := 0
var failures := 0
var b: Object
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("SAVE11_BRIDGE_FAIL ", label)
func read(path: String) -> String:
	return FileAccess.get_file_as_string(path)
func run() -> void:
	var fixtures := OS.get_environment("MOC_SAVE11_FIXTURE_DIR")
	var legacy := OS.get_environment("MOC_SAVE11_LEGACY_DIR")
	var output := OS.get_environment("MOC_SAVE11_TEST_DIR")
	if not fixtures.is_absolute_path() or not legacy.is_absolute_path() or not output.is_absolute_path():
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(output)
	check(ClassDB.class_exists("TideGameBridge"),"actual newly rebuilt extension registered")
	b=ClassDB.instantiate("TideGameBridge")
	for id in [6,10,11]:
		for phase in ["queued","delivered"]:
			var path:=fixtures.path_join("%s-%d.txt" % [phase,id])
			var hash_before:=FileAccess.get_sha256(path)
			b.set_save_path(path)
			check(bool(b.load_game().get("ok",false)),phase+" fixture load")
			var before:=JSON.stringify(b.snapshot())
			var book: Dictionary=b.journal_data()
			var found:=false
			for person: Dictionary in book.people:
				if int(person.id)!=id:continue
				found=true
				check(person.memories.size()==(0 if phase=="queued" else 6),"only actually delivered dedicated content unlocks history")
				for memory: Dictionary in person.memories:
					check(int(memory.revision)==1,"history revision")
					check(str(memory.content_key)=="heart:%d:%d:1" % [id,int(memory.hearts)],"stable history content key")
					check(not str(memory.text).is_empty(),"dedicated body present")
			check(found,"met NPC history exists independent of visible cast whitelist")
			check(before==JSON.stringify(b.snapshot()),"journal projection read-only")
			check(hash_before==FileAccess.get_sha256(path),"input fixture unchanged")
			var dest:=output.path_join("%s-%d.txt" % [phase,id])
			b.set_save_path(dest)
			check(bool(b.save_game().get("ok",false)),"modern re-save")
			check(read(dest)==read(path),"complete new fields roundtrip through real extension")
	for pair in [2,3]:
		var path:=fixtures.path_join("archive-%d.txt" % pair)
		b.set_save_path(path)
		check(bool(b.load_game().get("ok",false)),"legacy archive modern load")
		var book: Dictionary=b.journal_data()
		var archive: Dictionary=book.legacy_heart_archive
		check(bool(archive.present),"archive presence retained")
		check(int(archive.original_npc)==(28 if pair==2 else 6),"exact original NPC, no invented attribution")
		var pages:=0
		for page: Dictionary in book.pages:
			if str(page.get("kind",""))=="legacy_heart_archive":
				pages+=1
				check(str(page.title)=="旧记录" and str(page.body)==str(archive.text),"neutral exact archive page")
		check(pages==(1 if pair==2 else 0),"empty archive metadata makes no phantom page")
		var archive_dest:=output.path_join("archive-%d.txt" % pair)
		b.set_save_path(archive_dest)
		check(bool(b.save_game().get("ok",false)),"archive re-save")
		check(read(archive_dest)==read(path),"archive exact process boundary record")
	var legacy_files_before:=DirAccess.get_files_at(legacy)
	legacy_files_before.sort()
	var staged_legacy_dir:=output.path_join("staged-legacy")
	DirAccess.make_dir_recursive_absolute(staged_legacy_dir)
	for version in range(1,11):
		var src_path:=legacy.path_join("legacy-v%d.txt" % version)
		var src_hash:=FileAccess.get_sha256(src_path)
		var path:=staged_legacy_dir.path_join("legacy-v%d.txt" % version)
		if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
		var staged_bak:=path+".pre-layout-s12.bak"
		if FileAccess.file_exists(staged_bak):DirAccess.remove_absolute(staged_bak)
		check(DirAccess.copy_absolute(src_path,path)==OK,"stage legacy fixture copy %d" % version)
		b.set_save_path(path)
		check(bool(b.load_game().get("ok",false)),"actual legacy grammar accepted %d" % version)
		check(FileAccess.get_sha256(src_path)==src_hash,"source legacy fixture unchanged %d" % version)
		var dest:=output.path_join("legacy-v%d-modern.txt" % version)
		b.set_save_path(dest)
		check(bool(b.save_game().get("ok",false)),"legacy modern save")
		check(read(dest).begins_with("CHAOjian 12\nlayout_id 2\n"),"modern writer is12 coastal")
		check(read(dest).contains("tree_sap11 ") and read(dest).contains("legacy_heart_archive11 "),"migration emits complete schema")
	var legacy_files_after:=DirAccess.get_files_at(legacy)
	legacy_files_after.sort()
	check(legacy_files_after==legacy_files_before,"legacy fixture directory remains clean (no .bak generated)")
	var path:=output.path_join("future13.txt")
	var base_v12:=read(output.path_join("legacy-v10-modern.txt"))
	check(base_v12.begins_with("CHAOjian 12\n"),"valid v12 baseline exists for future13 mutation")
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string("CHAOjian 13\n"+base_v12.substr("CHAOjian 12\n".length()));file.close()
	var before:=JSON.stringify(b.snapshot())
	b.set_save_path(path)
	check(not bool(b.load_game().get("ok",true)),"future13 rejected")
	check(before==JSON.stringify(b.snapshot()),"bad load transaction preserves current world")
	print("SAVE11_BRIDGE checks=%d failures=%d" % [checks,failures])
	b=null
	quit(1 if failures else 0)
