extends RefCounted
## A catch date is part of a stack's identity. Never infer perishability
## from its name, category, slot, the presence of a day, or the icon number.
const INK := Color("422b27")
const TEAL := Color("164c51")
const BROWN := Color("74421e")
const RUST := Color("8b3625")

static func date(item: Dictionary, brief := false) -> String:
	var age: Variant = item.get("catch_age")
	if not age is int or age < 0: return ""
	if age == 0: return "今天"
	if age == 1: return "昨天"
	if brief and age > 99: return "99天+"
	return "%d天前" % age

static func forecast(item: Dictionary) -> String:
	if date(item).is_empty() or not item.get("kept_value") is int or item.kept_value <= 0: return ""
	return "留到明天约 %d 金 / 件" % item.kept_value

static func make(ui: CanvasLayer, cell: Control, x: int, y: int, width: int) -> Label:
	var stamp: Label = ui._label("", 12, TEAL)
	stamp.name = "CatchDate"
	ui._body_copy(stamp)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp.clip_text = true
	stamp.visible = false
	ui._place(stamp, cell, Vector2(x,y), Vector2(width,22))
	return stamp

static func fill(stamp: Label, item: Dictionary) -> void:
	var words := date(item,true)
	stamp.visible = not words.is_empty() and int(item.get("count",0)) > 0
	stamp.text = words
	if not stamp.visible: return
	stamp.add_theme_color_override("font_color",TEAL if item.catch_age == 0 else BROWN if item.catch_age == 1 else RUST)

static func grade(label: Label, quality: int) -> void:
	# Shape as well as tint survives low saturation and a dim screen.
	label.text = "银" if quality == 1 else "金" if quality == 2 else "砗"
	label.add_theme_color_override("font_color", Color("f2f8ff") if quality == 1 else Color("ffdd83") if quality == 2 else Color("f5deff"))
