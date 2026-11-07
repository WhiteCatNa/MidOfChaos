extends SceneTree

# These are UI layout checks, not evidence of real NPC triggers or window input.
const UIScript = preload("res://SampleUI.gd")
const SOURCE_SHA := "6691fdf7e27a748ef1d91d8dd00daeb22d5335d929f26ddd3badd246f03c4ca7"
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("SOCIAL_DIALOG_FAIL: ", description)
	return ok

func source_cases(path: String) -> Array:
	var cases: Array = []
	if not check(FileAccess.file_exists(path), "Content.cpp exists"): return cases
	if not check(FileAccess.get_sha256(path) == SOURCE_SHA, "Content.cpp matches recorded source hash"): return cases
	var text := FileAccess.get_file_as_string(path)
	var begin := text.find("const char* HeartEventText(NpcId id, int hearts) {")
	var end := text.find("const char* IntroLetter()", begin)
	if not check(begin >= 0 and end > begin and text.count("const char* HeartEventText(NpcId id, int hearts) {") == 1, "unique bounded HeartEventText source"): return cases
	var source := text.substr(begin, end - begin)
	for heart in [2, 4, 6, 8, 10]:
		if not check(source.count("if (hearts == %d) {" % heart) == 1, "unique stage %d" % heart): return []
	if not check(source.count("if (hearts >= 12) {") == 1, "unique stage 12"): return []
	var entry := RegEx.new()
	entry.compile('^\\s*case NpcId::(Zhou|Ji|Hai): return "([^"\\\\]*)";\\s*$')
	var stage := 0
	var seen := {}
	for line: String in source.split("\n"):
		var stripped := line.strip_edges()
		for heart in [2, 4, 6, 8, 10]:
			if stripped == "if (hearts == %d) {" % heart: stage = heart
		if stripped == "if (hearts >= 12) {": stage = 12
		if stripped.begins_with("case NpcId::Zhou:") or stripped.begins_with("case NpcId::Ji:") or stripped.begins_with("case NpcId::Hai:"):
			var found := entry.search(line)
			if not check(found != null and stage in [2, 4, 6, 8, 10, 12], "supported single literal in known stage: " + stripped): return []
			var id := found.get_string(1)
			var key := "%s/%d" % [id, stage]
			if not check(not seen.has(key), "unique event " + key): return []
			seen[key] = true
			cases.append({"id": id, "hearts": stage, "text": found.get_string(2)})
	if not check(cases.size() == 18 and seen.size() == 18, "exactly three characters by six stages"): return []
	for id: String in ["Zhou", "Ji", "Hai"]:
		for heart in [2, 4, 6, 8, 10, 12]:
			if not check(seen.has("%s/%d" % [id, heart]), "event present %s/%d" % [id, heart]): return []
	return cases

func run() -> void:
	var source_path := OS.get_environment("MOC_SOCIAL_CONTENT_PATH")
	if source_path.is_empty(): source_path = ProjectSettings.globalize_path("res://../../src/Content.cpp")
	var cases := source_cases(source_path)
	print("SOCIAL_SOURCE path=", source_path, " sha256=", FileAccess.get_sha256(source_path) if FileAccess.file_exists(source_path) else "missing", " count=", cases.size())
	if cases.size() != 18:
		quit(1)
		return
	var font_path := ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
	if not check(FileAccess.file_exists(font_path), "source font exists"):
		quit(1)
		return
	var font := FontFile.new()
	var font_error := font.load_dynamic_font(font_path)
	if not check(font_error == OK and font.has_char(0x6d77), "source font loads and contains 海"):
		quit(1)
		return
	print("SOCIAL_FONT path=", font_path, " sha256=", FileAccess.get_sha256(font_path))
	print("SOCIAL_UI sha256=", FileAccess.get_sha256(ProjectSettings.globalize_path("res://SampleUI.gd")))
	var missing_glyphs := {}
	for item: Dictionary in cases:
		var body: String = item.text
		for i in range(body.length()):
			var cp := body.unicode_at(i)
			if cp >= 32 and not font.has_char(cp): missing_glyphs[cp] = true
	check(missing_glyphs.is_empty(), "actual font contains every character in the 18 source texts: " + str(missing_glyphs.keys()))
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	root.add_child(viewport)
	var ui = UIScript.new()
	viewport.add_child(ui)
	ui.build_ui(font, Callable())
	var truncated := 0
	for dimensions: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		viewport.size = dimensions
		ui._resize()
		check(ui._root.scale.x > 0.0, "viewport scale positive at " + str(dimensions))
		for item: Dictionary in cases:
			ui.show_dialog({"name": item.id, "role": "", "npc": 0, "lines": [item.text]})
			await process_frame
			await process_frame
			var label: Label = ui._dialog_text
			var parent: Control = label.get_parent()
			var gift: Button = null
			for node in parent.get_children():
				if node is Button and (node as Button).text.begins_with("G  "):
					gift = node
					break
			if not check(gift != null, "gift button exists"): continue
			var line_count := label.get_line_count()
			var visible_count := label.get_visible_line_count()
			var font_size := label.get_theme_font_size("font_size")
			var actual_font := label.get_theme_font("font")
			var font_height := actual_font.get_height(font_size)
			var line_spacing := float(label.get_theme_constant("line_spacing"))
			var available := gift.position.y - label.position.y
			var required := float(line_count) * font_height + maxi(0, line_count - 1) * line_spacing
			var clipped := visible_count < line_count or required > label.size.y + 0.1 or label.position.y + label.size.y > gift.position.y + 0.1
			if clipped: truncated += 1
			check(not clipped, "body fits assigned area and remains visible: %s/%d at %s" % [item.id, item.hearts, str(dimensions)])
			var transform: Transform2D = label.get_global_transform_with_canvas()
			var start: Vector2 = transform * Vector2.ZERO
			var finish: Vector2 = transform * label.size
			check(Rect2(Vector2.ZERO, Vector2(dimensions)).encloses(Rect2(start, finish - start)), "body stays inside viewport: %s/%d at %s" % [item.id, item.hearts, str(dimensions)])
			print("SOCIAL_LAYOUT ", item.id, "/", item.hearts, " size=", dimensions, " chars=", str(item.text).length(), " lines=", line_count, " visible=", visible_count, " font_height=", font_height, " spacing=", line_spacing, " required=", required, " to_button=", available, " label_size=", label.size, " clipped=", clipped, " text=", item.text)
	check(FileAccess.get_sha256(source_path) == SOURCE_SHA, "source unchanged after measurements")
	print("SOCIAL_LAYOUT_SUMMARY cases=", cases.size(), " dimensions=3 clipped=", truncated, " checks=", checks, " failures=", failures)
	viewport.queue_free()
	quit(1 if failures else 0)
