extends Node
## Autoload. No HP / stamina. Weighted loot stacks only.
## API preserved: add_item / remove_item / to_dict / from_dict + signal changed.

signal changed

var stacks: Array[Dictionary] = []
var money: int = 0


func add_item(id: String, amount: int = 1, rare: bool = false) -> void:
	if id.is_empty() or amount <= 0:
		return
	for s in stacks:
		if str(s.get("id", "")) == id:
			s["n"] = int(s.get("n", 0)) + amount
			# Keep first rare flag; if any lot is rare, mark rare.
			if rare:
				s["rare"] = true
			changed.emit()
			return
	stacks.append({"id": id, "n": amount, "rare": rare})
	changed.emit()


func count_of(id: String) -> int:
	for s in stacks:
		if str(s.get("id", "")) == id:
			return int(s.get("n", 0))
	return 0


func remove_item(id: String, amount: int = 1) -> bool:
	if id.is_empty() or amount <= 0:
		return false
	for i in range(stacks.size()):
		var s: Dictionary = stacks[i]
		if str(s.get("id", "")) != id:
			continue
		var cur := int(s.get("n", 0))
		if cur <= 0:
			stacks.remove_at(i)
			changed.emit()
			return false
		var n := cur - amount
		if n <= 0:
			stacks.remove_at(i)
		else:
			s["n"] = n
		changed.emit()
		return true
	return false


func to_dict() -> Dictionary:
	return {"stacks": stacks.duplicate(true), "money": money}


func from_dict(d: Dictionary) -> void:
	money = int(d.get("money", 0))
	stacks.clear()
	var raw: Variant = d.get("stacks", [])
	if raw is Array:
		for s in raw:
			if s is Dictionary:
				var id := str((s as Dictionary).get("id", "")).strip_edges()
				if id.is_empty():
					continue
				var n := int((s as Dictionary).get("n", 0))
				if n <= 0:
					continue
				var rare := bool((s as Dictionary).get("rare", false))
				stacks.append({"id": id, "n": n, "rare": rare})
	changed.emit()
