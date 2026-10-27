extends Node2D
## Composition root. Child systems may be replaced by packed scenes when present.


func _ready() -> void:
	add_child(preload("res://ui/DebugHUD.gd").new())
	_try_scene("res://world/World.tscn")
	_try_scene("res://player/Player.tscn")
	_try_script_node("res://world/DayTint.gd")
	_try_script_node("res://world/WaterOverlay.gd")
	_try_script_node("res://world/TideRegion.gd")
	_try_script_node("res://interact/DriftSpawner.gd")
	_try_script_node("res://interact/ClamSpawner.gd")
	_try_script_node("res://systems/DayCycle.gd")
	_try_script_node("res://npc/ChenSpawner.gd")
	_try_script_node("res://shop/TackleShop.gd")
	_try_script_node("res://ui/BagPanel.gd")
	_try_script_node("res://ui/DialogUI.gd")
	if not ResourceLoader.exists("res://world/World.tscn"):
		_placeholder_world()
	if not ResourceLoader.exists("res://player/Player.tscn"):
		_placeholder_player()


func _try_scene(path: String) -> void:
	if ResourceLoader.exists(path):
		add_child((load(path) as PackedScene).instantiate())


func _try_script_node(path: String) -> void:
	if ResourceLoader.exists(path):
		var scr: Script = load(path)
		if scr:
			var n: Node = scr.new()
			add_child(n)


func _placeholder_world() -> void:
	var sand := ColorRect.new()
	sand.color = Color(0.76, 0.66, 0.42)
	sand.position = Vector2(0, 160)
	sand.size = Vector2(640, 120)
	sand.name = "SandPlaceholder"
	add_child(sand)
	var town := ColorRect.new()
	town.color = Color(0.42, 0.48, 0.38)
	town.position = Vector2(0, 280)
	town.size = Vector2(640, 80)
	town.name = "TownPlaceholder"
	add_child(town)
	var shop := ColorRect.new()
	shop.color = Color(0.55, 0.38, 0.28)
	shop.position = Vector2(148, 228)
	shop.size = Vector2(48, 32)
	shop.name = "ShopPlaceholder"
	add_child(shop)
	var dike := ColorRect.new()
	dike.color = Color(0.62, 0.58, 0.50)
	dike.position = Vector2(0, 176)
	dike.size = Vector2(640, 12)
	dike.name = "DikePlaceholder"
	add_child(dike)


func _placeholder_player() -> void:
	var body := CharacterBody2D.new()
	body.name = "Player"
	body.position = Vector2(160, 236)
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(8, 12)
	col.shape = sh
	body.add_child(col)
	var vis := ColorRect.new()
	vis.color = Color(0.90, 0.82, 0.55)
	vis.position = Vector2(-4, -10)
	vis.size = Vector2(8, 12)
	body.add_child(vis)
	body.set_script(load("res://player/Player.gd"))
	add_child(body)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("save_game"):
		SaveManager.save_game()
	elif event.is_action_pressed("load_game"):
		SaveManager.load_game()
	elif event.is_action_pressed("sleep"):
		var dc := get_tree().root.find_child("DayCycle", true, false)
		if dc != null and dc.has_method("sleep_now"):
			dc.call("sleep_now")
		else:
			GameClock.sleep_until_dawn()
			TideSystem.refresh()
			WeatherSystem.roll_for_day()
