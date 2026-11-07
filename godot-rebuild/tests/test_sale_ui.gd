extends SceneTree

# UI-only fixtures, not proof of the real Bridge, real inventory or window input.
const UIScript = preload("res://SampleUI.gd")
var checks := 0
var failures := 0
var commands: Array = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("SALE_UI_FAIL: ", description)

func key(code: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = code
	return event

func detail_text(ui: CanvasLayer) -> String:
	var text := ""
	for node in ui._detail.get_children():
		if node is Label: text += (node as Label).text + "\n"
	return text

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	root.add_child(viewport)
	var ui = UIScript.new()
	viewport.add_child(ui)
	# Check the source font directly; this isolated worktree has no imported cache.
	var font_path := ProjectSettings.globalize_path("res://assets/fonts/FusionPixel-12px-Proportional-zh-Hans.otf")
	check(FileAccess.file_exists(font_path), "source font exists")
	if not FileAccess.file_exists(font_path):
		viewport.queue_free()
		quit(1)
		return
	var font := FontFile.new()
	var font_error := font.load_dynamic_font(font_path)
	var font_valid := font_error == OK and font.has_char(0x6d77)
	check(font_valid, "source font loads and contains the sea glyph")
	if not font_valid:
		viewport.queue_free()
		quit(1)
		return
	ui.build_ui(font, Callable())
	ui.command.connect(func(action: String, payload: Dictionary): commands.append([action, payload]))
	var items := [
		{"name":"海星", "count":1, "fresh":true, "zhen_sale_status":"not_bought", "zhen_sale_text":"阿珍不收这一类物品。"},
		{"name":"蛤蜊", "count":2, "fresh":true, "zhen_sale_status":"accepted", "zhen_sale_text":"这份新鲜渔获符合阿珍的收购条件。"},
		{"name":"旧蛤蜊", "count":1, "fresh":false, "zhen_sale_status":"not_fresh", "zhen_sale_text":"这份渔获已不新鲜，阿珍不收。"},
		{"name":"无状态物品", "count":1, "fresh":true},
		{"name":"空", "count":0, "zhen_sale_status":"empty", "zhen_sale_text":"不应显示"}
	]
	var state := {"inventory":items, "hotbar":0, "money":12, "trade_kind":0}
	var snapshot_before := state.duplicate(true)
	ui.refresh(state)
	ui.open_bag()
	await process_frame
	check("新鲜渔获，适合尽早出售" not in detail_text(ui), "fresh sea star not represented as sellable")
	check("阿珍" not in detail_text(ui), "ordinary bag does not reveal merchant-specific status")
	ui._select_bag(1)
	check("新鲜渔获，适合尽早出售" in detail_text(ui), "accepted fresh item keeps guidance")
	ui._select_bag(2)
	check("新鲜渔获，适合尽早出售" not in detail_text(ui), "rejected older item not called sellable")
	ui._select_bag(3)
	check("新鲜渔获，适合尽早出售" not in detail_text(ui), "missing status is not guessed from fresh")
	ui._select_bag(4)
	check("空着的一格" in detail_text(ui) and "不应显示" not in detail_text(ui), "empty slot has no sale explanation")
	ui.show_trade()
	await process_frame
	await process_frame
	var summary: String = ui._trade_summary.text
	check("海星 × 1：阿珍不收这一类物品。" in summary, "actual trade screen names rejected kind and reason")
	check("蛤蜊 × 2：这份新鲜渔获符合阿珍的收购条件。" in summary, "accepted item visible")
	check("旧蛤蜊 × 1：这份渔获已不新鲜，阿珍不收。" in summary, "old item uses Core explanation without corruption claim")
	check("无状态物品 × 1：收购情况暂不可用" in summary, "missing status not guessed")
	check("不应显示" not in summary, "empty slot excluded")
	check(state == snapshot_before, "presentation does not mutate snapshot")
	check(ui._trade_scroll_hint.visible, "merchant list has keyboard scrolling hint")
	var long_message := "交易结果：" + "阿珍收下部分渔获，其他物品仍留在竹筐。".repeat(12) + "结尾标记。"
	ui.set_trade_result({"kind":"trade_result", "message":long_message, "sold_count":123456789, "not_bought_count":4, "not_fresh_count":3, "gained":2147483647})
	check(long_message in ui._trade_summary.text and "结尾标记。" in ui._trade_summary.text, "full Core result text retained")
	check("售出 123456789 件" in ui._trade_summary.text and "到账 2147483647 金" in ui._trade_summary.text, "large typed counts and actual gained remain exact")
	check("海星 × 1：阿珍不收这一类物品。" in ui._trade_summary.text and ui._trade_summary.text.find(long_message) < ui._trade_summary.text.find("海星"), "result precedes retained inventory details")
	var result_snapshot: String = ui._trade_summary.text
	ui.refresh(state)
	check(ui._trade_summary.text == result_snapshot, "ordinary refresh preserves current result")
	ui.set_trade_result({"kind":"trade_result", "message":"零钱上限不足，本次未交易。", "sale_status":"balance_limit", "sold_count":0, "not_bought_count":1, "not_fresh_count":1, "gained":0})
	check("零钱上限不足，本次未交易。" in ui._trade_summary.text and "售出 0 件" in ui._trade_summary.text and "到账 0 金" in ui._trade_summary.text, "balance rejection reports actual result rather than inferred sale")
	check("蛤蜊 × 2：这份新鲜渔获符合阿珍的收购条件。" in ui._trade_summary.text, "accepted items remain visible after rejected transaction")
	ui.set_trade_result({"kind":"trade_result", "message":"只提供结果原文。"})
	check("只提供结果原文。" in ui._trade_summary.text and "售出 " not in ui._trade_summary.text and "到账 " not in ui._trade_summary.text, "missing numeric fields are not invented")
	ui.set_trade_result({"kind":"trade_result", "sold_count":2})
	check("售出 2 件" in ui._trade_summary.text and "到账 " not in ui._trade_summary.text, "numeric-only result uses supplied fields only")
	ui.set_trade_result({})
	check("本次交易" not in ui._trade_summary.text, "empty result clears earlier result")
	ui.handle_key(key(KEY_1))
	check(commands.size() == 1 and commands[0][0] == "sell" and commands[0][1].kind == 0, "existing batch sale key preserved")
	ui.set_trade_result({"kind":"trade_result", "message":"阿珍已收下渔获。", "sold_count":2, "gained":10})
	var successful_result: String = ui._trade_summary.text
	ui.handle_key(key(KEY_2))
	check(commands.size() == 1 and ui._trade_summary.text == successful_result, "disabled shop shortcut cannot emit or replace successful Zhen result")
	var fish_button: Button = null
	for node in ui._modal_layer.find_children("*", "Button", true, false):
		if (node as Button).text.begins_with("1  "): fish_button = node
	check(is_instance_valid(fish_button), "Zhen sale button found")
	if is_instance_valid(fish_button):
		fish_button.disabled = true
		ui.handle_key(key(KEY_1))
		check(commands.size() == 1 and ui._trade_summary.text == successful_result, "disabled button is respected even in matching merchant context")
		fish_button.disabled = false
	ui.set_trade_result({"kind":"trade_result", "message":"退出取消后仍可读。", "sold_count":0})
	var before_guard: String = ui._trade_summary.text
	ui.show_progress_guard("quit")
	check(ui.progress_guard_kind() == "quit", "quit guard opens above trade")
	ui.close_progress_guard()
	check(ui.modal_kind() == "trade" and ui._trade_summary.text == before_guard and "退出取消后仍可读。" in ui._trade_summary.text, "quit guard restores transaction result")
	ui.close_modal()
	ui.show_sleep()
	check(ui.modal_kind() == "sleep" and ui._sleep_buttons.size() == 2, "sleep choices remain available")
	ui.close_modal()
	ui.set_trade_result({"kind":"trade_result", "message":"不可泄漏到下一次交易"})
	state.trade_kind = 1
	ui.refresh(state)
	ui.show_trade()
	check("渔具铺柜台" in ui._trade_summary.text and "阿珍" not in ui._trade_summary.text and "不可泄漏到下一次交易" not in ui._trade_summary.text and not ui._trade_scroll_hint.visible, "shop does not display prior or merchant-specific explanations")
	var before_shop_shortcut := commands.size()
	ui.handle_key(key(KEY_1))
	check(commands.size() == before_shop_shortcut, "disabled Zhen shortcut cannot emit in shop")
	ui.handle_key(key(KEY_2))
	check(commands.size() == before_shop_shortcut + 1 and commands.back()[0] == "sell" and commands.back()[1].kind == 1, "enabled shop shortcut emits shop sale")
	ui.set_trade_result({"kind":"trade_result", "message":"商店交易完成。", "gained":4})
	check("商店交易完成。" in ui._trade_summary.text and ui._trade_scroll_hint.visible, "shop result also remains readable")
	state.trade_kind = 0
	ui.refresh(state)
	check("商店交易完成。" not in ui._trade_summary.text and "阿珍的收购" in ui._trade_summary.text, "merchant switch clears previous result")
	ui.set_trade_result({"kind":"trade_result", "message":"旧会话结果"})
	ui.close_modal()
	ui.show_trade()
	check("旧会话结果" not in ui._trade_summary.text, "reopening trade clears previous session")
	ui.close_modal()
	state.trade_kind = -1
	ui.refresh(state)
	ui.show_trade()
	var before_unknown_shortcuts := commands.size()
	ui.handle_key(key(KEY_1))
	ui.handle_key(key(KEY_2))
	check(commands.size() == before_unknown_shortcuts, "unknown merchant never emits either sale shortcut")
	ui.close_modal()
	state.trade_kind = 0
	state.inventory = []
	for index in range(24):
		state.inventory.append({"name":"物品%02d" % index, "count":1, "zhen_sale_status":"not_bought", "zhen_sale_text":"阿珍不收这一类物品。"})
	ui.refresh(state)
	ui.show_trade()
	ui.set_trade_result({"kind":"trade_result", "message":long_message, "sold_count":0, "not_bought_count":24, "not_fresh_count":0, "gained":0})
	for dimensions: Vector2i in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1920,1080)]:
		viewport.size = dimensions
		ui._resize()
		await process_frame
		await process_frame
		ui._trade_scroll.scroll_vertical = 0
		for repeat in range(40): ui.handle_key(key(KEY_PAGEDOWN))
		await process_frame
		var bar: VScrollBar = ui._trade_scroll.get_v_scroll_bar()
		check(bar.max_value > bar.page and ui._trade_scroll.scroll_vertical >= int(bar.max_value - bar.page) - 1, "can scroll to last inventory line at " + str(dimensions))
		check("物品23" in ui._trade_summary.text, "last item retained at " + str(dimensions))
		check(long_message in ui._trade_summary.text, "long result survives scrolling and layout " + str(dimensions))
		var factor: float = ui._root.scale.x
		var panel: Control = ui._trade_scroll
		var panel_rect := panel.get_global_rect()
		check(Rect2(Vector2.ZERO, Vector2(dimensions)).encloses(panel_rect), "scroll area within viewport " + str(dimensions))
		check(factor > 0.0 and panel.size == Vector2(760,252), "scroll region stays inside dedicated area " + str(dimensions))
	ui.handle_key(key(KEY_ESCAPE))
	check(not ui.is_modal_open(), "escape still closes trade")
	print("SALE_UI_FIXTURE checks=%d failures=%d" % [checks, failures])
	viewport.queue_free()
	quit(1 if failures else 0)
