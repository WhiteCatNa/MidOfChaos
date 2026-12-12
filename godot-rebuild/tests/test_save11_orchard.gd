extends SceneTree
## Independent tree9 syntax/transaction regression. Every file is generated in
## a unique test directory using the real Bridge Save, never a player save.
## Baseline a6a120cd: 12 malformed booleans accepted, 36 failed assertions.
## Legal v8/v9/v10 controls stay separate from syntax rejection requirements.
var b: Object
var errors: Array[String] = []
var checks := 0
var bad_boolean_accepted := 0
var expected_rejections := 0
var actual_rejections := 0
var controls_accepted := 0
var output := ""
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		errors.append(label)
		printerr("ORCHARD_SAVE_FAIL ", label)
	return ok
func write_file(path: String, contents: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not check(f != null, "isolated fixture writable " + path.get_file()):
		return false
	f.store_string(contents)
	f.close()
	return true

func edit_tree(text: String, field: int, value: int) -> String:
	var lines := text.split("\n")
	var changed := 0
	for i in range(lines.size()):
		if lines[i].begins_with("tree9 0 "):
			var fields := lines[i].split(" ")
			if not check(fields.size() == 9, "actual tree9 record has documented nine tokens"):
				return ""
			fields[field] = str(value)
			lines[i] = " ".join(fields)
			changed += 1
	check(changed == 1, "exactly one first-tree record edited")
	return "\n".join(lines)

func legacy_version(text: String, version: int) -> String:
	var lines: Array[String] = []
	for line in text.split("\n"):
		if line.begins_with("layout_id ") or line.begins_with("tree_sap11 ") or line.begins_with("heart_content11 ") or line.begins_with("pending_heart11 ") or line.begins_with("legacy_heart_archive11 "):
			continue
		if version == 9 and (line.begins_with("mineai10 ") or line.begins_with("minestory10 ")):
			continue
		lines.append("CHAOjian %d" % version if line == "CHAOjian 12" else line)
	return "\n".join(lines)

func prepare_cases() -> Array[Dictionary]:
	b.new_game(20261106)
	var base_path := output.path_join("core-saved-base.txt")
	b.set_save_path(base_path)
	if not check(b.save_game().ok, "real Bridge generates legal complete base save"):
		return []
	var base := FileAccess.get_file_as_string(base_path)
	check(base.begins_with("CHAOjian 12\nlayout_id 2\n"), "explicit version12 coastal writer baseline")
	var cases: Array[Dictionary] = []
	var names := {5:"tapped",6:"harvested",7:"blocked"}
	for version in [9,10]:
		var source := legacy_version(base, version)
		for field in [5,6,7,4]:
			var values := [-1,2,0,1] if field != 4 else [-1,4,0,3]
			for i in range(values.size()):
				var value: int = values[i]
				var name := "v%d-%s-%d" % [version,str(names.get(field,"stage")),value]
				var path := output.path_join(name + ".txt")
				if not write_file(path,edit_tree(source,field,value)):
					return []
				cases.append({"name":name,"path":path,"sha256":FileAccess.get_sha256(path),"accepted":i>=2,"field":field,"value":value,"category":"boolean" if field!=4 else "stage"})
	var legacy := output.path_join("minimal-v8.txt")
	if write_file(legacy,"CHAOjian 8\nseed 18008\nyear 2 day 30 minute 600\nmoney 777 eco 4 ecology 0.5 flags 0\n"):
		cases.append({"name":"minimal-v8","path":legacy,"sha256":FileAccess.get_sha256(legacy),"accepted":true,"category":"legacy_v8"})
	write_file(output.path_join("cases.json"),JSON.stringify(cases,"  ")+"\n")
	return cases

func run() -> void:
	output = OS.get_environment("MOC_ORCHARD_SAVE_TEST_DIR")
	if output.is_empty() or not output.is_absolute_path():
		quit(2)
		return
	output = output.path_join("orchard-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		printerr("Cannot create isolated orchard test directory")
		quit(2)
		return
	b = ClassDB.instantiate("TideGameBridge")
	if b == null:
		quit(2)
		return
	var cases := prepare_cases()
	check(cases.size() == 33, "all tree syntax and legacy cases prepared")
	for c in cases:
		# Establish a distinct unsaved world before EACH candidate load.
		b.new_game(19191)
		var original := output.path_join(c.name + "-original-slot.txt")
		b.set_save_path(original)
		check(b.save_game().ok, c.name + " save old slot")
		var old_sha := FileAccess.get_sha256(original)
		b.move(Vector2(1, 0), 0.05)
		b.tick(0.05)
		b.move(Vector2.ZERO, 0.025)
		b.set_save_path(output.path_join(c.name + "-canonical-before.txt"))
		check(b.save_game().ok, c.name + " serialize current state")
		var current := FileAccess.get_file_as_string(output.path_join(c.name + "-canonical-before.txt"))
		b.set_save_path(c.path)
		var before := JSON.stringify(b.snapshot())
		var result: Dictionary = b.load_game()
		if not c.accepted:
			expected_rejections += 1
			if not result.ok:
				actual_rejections += 1
			if result.ok and c.category == "boolean":
				bad_boolean_accepted += 1
				print("ORCHARD_SAVE_ACCEPTED_INVALID ", c.name)
			check(not result.ok, c.name + " must reject malformed syntax")
			check(JSON.stringify(b.snapshot()) == before, c.name + " current snapshot retained")
			b.set_save_path(output.path_join(c.name + "-canonical-after.txt"))
			check(b.save_game().ok, c.name + " serialize after load")
			check(FileAccess.get_file_as_string(output.path_join(c.name + "-canonical-after.txt")) == current, c.name + " serialized state retained")
		else:
			check(result.ok, c.name + " valid syntax accepted")
			if result.ok:
				controls_accepted += 1
				b.set_save_path(output.path_join(c.name + "-legal-roundtrip.txt"))
				check(b.save_game().ok, c.name + " legal roundtrip save")
				var found := false
				if c.category == "legacy_v8":
					check(b.snapshot().seed == 18008 and b.snapshot().money == 777 and b.snapshot().year == 2, "v8 exact persisted control state")
				for line in FileAccess.get_file_as_string(output.path_join(c.name + "-legal-roundtrip.txt")).split("\n"):
					if line.begins_with("tree9 0 "):
						found = true
						if c.category != "legacy_v8":
							check(int(line.split(" ")[c.field]) == int(c.value), c.name + " exact saved field")
				check(found, c.name + " tree record retained")
		check(FileAccess.get_sha256(original) == old_sha, c.name + " original slot bytes retained")
		check(FileAccess.get_sha256(c.path) == c.sha256, c.name + " candidate input bytes retained")
	check(expected_rejections == 16 and controls_accepted == 17, "all malformed and legal controls executed")
	var data := {"scope":"real Bridge explicit tree9 syntax audit; no UI/window/PCK", "checks":checks,"output_dir":output,"failures":errors.size(),"errors":errors,"expected_rejections":expected_rejections,"actual_rejections":actual_rejections,"bad_boolean_accepted":bad_boolean_accepted,"legal_controls_accepted":controls_accepted}
	var f := FileAccess.open(output.path_join("result.json"), FileAccess.WRITE)
	if f == null:
		quit(2)
		return
	f.store_string(JSON.stringify(data,"  ")+"\n")
	f.close()
	print("ORCHARD_SAVE_AUDIT ",JSON.stringify(data))
	b = null
	quit(0 if errors.is_empty() else 1)
