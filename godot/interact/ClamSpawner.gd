extends Node2D
## Places seeded clam spots on the sand flats. No PackedScene preload.


func _ready() -> void:
	name = "ClamSpawner"
	var spots := [
		Vector2(200, 148), Vector2(248, 140), Vector2(176, 156),
		Vector2(300, 144), Vector2(220, 132), Vector2(268, 160),
	]
	for p in spots:
		var s := ClamSpot.new()
		s.position = p
		var col := CollisionShape2D.new()
		var sh := CircleShape2D.new()
		sh.radius = 8.0
		col.shape = sh
		s.add_child(col)
		var vis := ColorRect.new()
		vis.size = Vector2(6, 4)
		vis.position = Vector2(-3, -2)
		vis.color = Color(0.55, 0.48, 0.32)
		s.add_child(vis)
		add_child(s)
