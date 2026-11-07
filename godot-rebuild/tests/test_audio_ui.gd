extends SceneTree

# UI-only fixture: Main and AudioDirector are intentionally not instantiated.
const UISource = preload("res://SampleUI.gd")
var checks := 0
var failures := 0
var received: Array[Dictionary] = []
var ui: CanvasLayer
var fixture := {"master": 0.75, "music": 0.4, "ambience": 0.0, "sfx": 1.0}
var fail_next := false
var accept_next := false
var long_error := "未能保存声音设置，已保留原来的音量。\n" + "这是一段很长的错误说明，需要滚动才能看到完整原因。\n".repeat(30) + "错误说明结束。"

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("AUDIO_UI_FAIL: ", description)

func key(code: Key, shift := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	event.shift_pressed = shift
	ui.handle_key(event)

func on_command(action: String, payload: Dictionary) -> void:
	received.append({"action": action, "payload": payload.duplicate(true)})
	match action:
		"audio_settings": ui.show_audio_settings(fixture)
		"audio_volume":
			if fail_next:
				fail_next = false
				ui.update_audio_settings(fixture, long_error)
			elif accept_next:
				accept_next = false
				fixture[payload.channel] = payload.value
				ui.update_audio_settings(fixture)
		"audio_back": ui.show_pause()
		"quit": ui.show_progress_guard("quit")
		"progress_choice":
			if payload.get("choice") == "cancel": ui.close_progress_guard()

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	root.add_child(viewport)
	ui = UISource.new()
	viewport.add_child(ui)
	# FontFile may return OK even after reporting a missing font. Validate both
	# the source file and an actual Chinese glyph before checking UI layout.
	var font_path := ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
	check(FileAccess.file_exists(font_path), "source font exists")
	if not FileAccess.file_exists(font_path):
		viewport.queue_free()
		quit(1)
		return
	var font := FontFile.new()
	var font_error := font.load_dynamic_font(font_path)
	check(font_error == OK and font.has_char(0x97f3), "source font loads and contains the sound glyph")
	if font_error != OK or not font.has_char(0x97f3):
		viewport.queue_free()
		quit(1)
		return
	ui.build_ui(font, Callable())
	ui.command.connect(on_command)
	ui.show_pause()
	await process_frame
	check(viewport.gui_get_focus_owner() == ui._pause_buttons[0], "pause starts focused on resume")
	key(KEY_TAB)
	key(KEY_TAB) # no save: skips disabled load
	check(viewport.gui_get_focus_owner() == ui._pause_buttons[3], "sound entry is reachable with Tab")
	key(KEY_ENTER)
	check(ui.modal_kind() == "audio", "keyboard opens audio through command")
	check(received.size() == 1 and received[0].action == "audio_settings", "opening sends no volume changes")
	for i in range(4):
		check(is_equal_approx(ui._audio_sliders[i].value, fixture[ui.AUDIO_CHANNELS[i]]), "initial value " + str(i))
	check(ui._audio_value_labels[2].text == "0%", "zero shows muted")
	check(viewport.gui_get_focus_owner() == ui._audio_sliders[0], "audio starts at master")
	key(KEY_LEFT)
	check(received.back().action == "audio_volume" and received.back().payload.channel == "master" and is_equal_approx(received.back().payload.value, 0.7), "left adjusts master through command")
	check(ui._audio_value_labels[0].text == "70%", "current master value displayed")
	key(KEY_TAB)
	key(KEY_RIGHT)
	check(received.back().payload.channel == "music" and is_equal_approx(received.back().payload.value, 0.45), "next channel adjusts independently")
	key(KEY_TAB)
	key(KEY_LEFT)
	check(ui._audio_sliders[2].value == 0.0, "volume clamps at zero")
	key(KEY_TAB)
	key(KEY_RIGHT)
	check(ui._audio_sliders[3].value == 1.0, "volume clamps at one")
	var focus_before := viewport.gui_get_focus_owner()
	key(KEY_Q)
	check(ui.progress_guard_kind() == "quit", "quit opens guard over audio")
	var before := received.size()
	key(KEY_LEFT)
	check(received.size() == before, "guard stops underlying volume input")
	key(KEY_ESCAPE)
	check(ui.modal_kind() == "audio" and viewport.gui_get_focus_owner() == focus_before, "cancel quit restores audio focus")
	key(KEY_TAB)
	check(viewport.gui_get_focus_owner() == ui._audio_back_button, "keyboard reaches back")
	key(KEY_ENTER)
	check(received.back().action == "audio_back" and ui.modal_kind() == "pause", "back returns through command")
	check(viewport.gui_get_focus_owner() == ui._pause_buttons[3], "return retains sound entry focus")
	key(KEY_ENTER)
	for dimensions in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		viewport.size = dimensions
		ui._resize()
		await process_frame
		var panel: Control = ui._modal_layer.get_child(0)
		var visible := Rect2(ui._root.position + panel.position * ui._root.scale, panel.size * ui._root.scale)
		check(visible.position.x >= 0 and visible.position.y >= 0 and visible.end.x <= dimensions.x and visible.end.y <= dimensions.y, "audio frame in viewport " + str(dimensions))
		for slider: HSlider in ui._audio_sliders:
			check(slider.size.x > 0 and slider.size.y > 0 and slider.position.y + slider.size.y <= panel.size.y - 16, "slider inside frame " + str(dimensions))
		check(ui._audio_back_button.position.y + ui._audio_back_button.size.y <= panel.size.y - 16, "back inside frame " + str(dimensions))
	ui._audio_sliders[1].grab_focus()
	var prior_control: HSlider = ui._audio_sliders[1]
	var before_failure := received.size()
	fail_next = true
	key(KEY_RIGHT)
	check(received.size() == before_failure + 1 and received.back().payload.channel == "music", "failed attempt sends only one intended command")
	check(ui._audio_sliders[1] == prior_control and viewport.gui_get_focus_owner() == prior_control, "rollback updates in place and preserves affected focus")
	check(is_equal_approx(prior_control.value, fixture.music) and ui._audio_value_labels[1].text == "40%", "failure restores actual value and label")
	check(ui._audio_error_label.text == long_error and ui._audio_error_scroll.visible, "complete error is displayed")
	await process_frame
	await process_frame
	for dimensions in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		viewport.size = dimensions
		ui._resize()
		await process_frame
		var panel: Control = ui._modal_layer.get_child(0)
		var error_rect: Rect2 = ui._audio_error_scroll.get_rect()
		check(error_rect.end.y < ui._audio_back_button.position.y and ui._audio_error_heading.position.y > ui._audio_sliders[3].position.y + ui._audio_sliders[3].size.y, "long error does not overlap controls " + str(dimensions))
		var visible := Rect2(ui._root.position + panel.position * ui._root.scale, panel.size * ui._root.scale)
		check(visible.position.x >= 0 and visible.position.y >= 0 and visible.end.x <= dimensions.x and visible.end.y <= dimensions.y, "error frame in viewport " + str(dimensions))
	ui._audio_error_scroll.grab_focus()
	key(KEY_PAGEDOWN)
	check(ui._audio_error_scroll.scroll_vertical > 0, "long error scrolls with keyboard")
	var max_scroll := int(ui._audio_error_scroll.get_v_scroll_bar().max_value - ui._audio_error_scroll.get_v_scroll_bar().page)
	for i in range(100): key(KEY_PAGEDOWN)
	check(max_scroll > 0 and ui._audio_error_scroll.scroll_vertical == max_scroll, "keyboard reaches end of full error")
	key(KEY_Q)
	key(KEY_ESCAPE)
	check(viewport.gui_get_focus_owner() == ui._audio_error_scroll, "quit cancel restores error focus")
	ui._audio_back_button.grab_focus()
	ui.update_audio_settings(fixture, long_error)
	check(viewport.gui_get_focus_owner() == ui._audio_back_button, "updates preserve back focus")
	ui._audio_sliders[1].grab_focus()
	accept_next = true
	var before_success := received.size()
	key(KEY_RIGHT)
	check(received.size() == before_success + 1 and viewport.gui_get_focus_owner() == ui._audio_sliders[1], "success update does not reenter or lose focus")
	check(not ui._audio_error_scroll.visible and not ui._audio_error_heading.visible and is_equal_approx(ui._audio_sliders[1].value, 0.45), "success clears error and shows saved value")
	key(KEY_LEFT)
	check(received.back().payload.channel == "music", "keyboard remains usable after recovery")
	key(KEY_ESCAPE)
	await process_frame
	var pause_panel: Control = ui._modal_layer.get_child(0)
	var pause_buttons: Control = ui._pause_buttons[0].get_parent()
	check(pause_buttons.position.y + pause_buttons.size.y <= pause_panel.size.y - 16, "six pause actions fit without overlap")
	for dimensions in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
		viewport.size = dimensions
		ui._resize()
		var pause_rect := Rect2(ui._root.position + pause_panel.position * ui._root.scale, pause_panel.size * ui._root.scale)
		check(pause_rect.position.x >= 0 and pause_rect.position.y >= 0 and pause_rect.end.x <= dimensions.x and pause_rect.end.y <= dimensions.y, "pause frame in viewport " + str(dimensions))
	ui.show_audio_settings({"master": NAN, "music": 0.5})
	check(ui._audio_value_labels[0].text == "不可用" and not ui._audio_sliders[0].editable, "invalid value is not invented")
	check(ui._audio_value_labels[2].text == "不可用" and not ui._audio_sliders[2].editable, "missing value is not invented")
	check(viewport.gui_get_focus_owner() == ui._audio_sliders[1], "keyboard skips unavailable channel")
	var commands_before_invalid := received.size()
	ui._audio_sliders[0].value = 0.8
	check(received.size() == commands_before_invalid, "unavailable channel emits no change")
	key(KEY_ESCAPE)
	ui.show_sleep()
	check(ui.modal_kind() == "sleep", "sleep panel remains available")
	ui.show_progress_guard("quit")
	ui.show_audio_settings(fixture)
	check(ui.progress_guard_kind() == "quit", "audio cannot replace progress guard")
	ui.close_progress_guard()
	check(ui.modal_kind() == "sleep", "sleep survives guard")
	print("AUDIO_UI: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
