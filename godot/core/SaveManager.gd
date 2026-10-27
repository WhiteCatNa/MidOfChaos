extends Node
## Autoload. JSON at user://chaojian_save.json. S/L must not reroll loot.

signal saved
signal loaded


func save_game() -> bool:
	var blob: Dictionary = {
		"version": Constants.SAVE_VERSION,
		"clock": GameClock.to_dict(),
		"weather": WeatherSystem.to_dict(),
		"inventory": Inventory.to_dict(),
		"affinity": _collect_affinity(),
		"flags": _collect_flags(),
		"rng_salt": _collect_rng_salt(),
		"persist": _collect_persist(),
	}
	if has_node("/root/WorldState"):
		var ws: Node = get_node("/root/WorldState")
		if ws.has_method("to_dict"):
			blob["world"] = ws.call("to_dict")
	var f := FileAccess.open(Constants.SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: cannot write %s" % Constants.SAVE_PATH)
		return false
	f.store_string(JSON.stringify(blob, "\t"))
	saved.emit()
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(Constants.SAVE_PATH):
		return false
	var txt := FileAccess.get_file_as_string(Constants.SAVE_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("SaveManager: bad json")
		return false
	var d: Dictionary = parsed
	GameClock.from_dict(d.get("clock", {}))
	WeatherSystem.from_dict(d.get("weather", {}))
	# exact stacks — no reroll, use Inventory.from_dict which duplicates
	Inventory.from_dict(d.get("inventory", {}))
	_apply_affinity(d.get("affinity", {}))
	_apply_persist(d.get("persist", {}))
	if has_node("/root/WorldState") and get_node("/root/WorldState").has_method("from_dict"):
		get_node("/root/WorldState").call("from_dict", d.get("world", {}))
	TideSystem.refresh()
	loaded.emit()
	return true


func _collect_affinity() -> Dictionary:
	var n: Node = get_node_or_null("/root/Affinity")
	if n == null:
		# also check systems/Affinity file existence — probe tree by name
		var has_file := ResourceLoader.exists("res://systems/Affinity.gd") or ResourceLoader.exists("res://systems/Affinity.tscn")
		# try find by group or name if file exists or node may be elsewhere
		if has_file or has_node("/root/systems/Affinity"):
			n = get_node_or_null("/root/systems/Affinity")
		if n == null and get_tree() != null:
			# search by group "affinity" or by name
			var by_group: Array[Node] = get_tree().get_nodes_in_group("affinity")
			if by_group.size() > 0:
				n = by_group[0]
			else:
				n = get_tree().root.find_child("Affinity", true, false)
	if n == null:
		return {}
	if n.has_method("to_dict"):
		var v: Variant = n.call("to_dict")
		if v is Dictionary:
			return (v as Dictionary).duplicate(true)
	if n.has_method("get_save_data"):
		var v2: Variant = n.call("get_save_data")
		if v2 is Dictionary:
			return (v2 as Dictionary).duplicate(true)
	# fallback: common properties
	var out: Dictionary = {}
	for key in ["data", "affinity", "hearts", "relations", "values", "levels"]:
		if key in n:
			out[key] = n.get(key)
	# also try to read all affinity-like int properties if none found
	if out.is_empty():
		for prop in n.get_property_list():
			var pname: String = str(prop.get("name", ""))
			if pname.begins_with("affinity") or pname.begins_with("heart") or pname == "relations":
				out[pname] = n.get(pname)
	return out.duplicate(true)


func _apply_affinity(data: Variant) -> void:
	if data == null:
		return
	var dict: Dictionary = {}
	if data is Dictionary:
		dict = data as Dictionary
	else:
		return
	if dict.is_empty():
		return
	var n: Node = get_node_or_null("/root/Affinity")
	if n == null and get_tree() != null:
		var by_group: Array[Node] = get_tree().get_nodes_in_group("affinity")
		if by_group.size() > 0:
			n = by_group[0]
		else:
			n = get_tree().root.find_child("Affinity", true, false)
		if n == null and ResourceLoader.exists("res://systems/Affinity.gd"):
			n = get_node_or_null("/root/Affinity")
		if n == null and ResourceLoader.exists("res://systems/Affinity.tscn"):
			n = get_node_or_null("/root/Affinity")
	if n == null:
		return
	if n.has_method("from_dict"):
		n.call("from_dict", dict)
		return
	if n.has_method("set_save_data"):
		n.call("set_save_data", dict)
		return
	if n.has_method("load_data"):
		n.call("load_data", dict)
		return
	for k in dict.keys():
		if k in n:
			n.set(k, dict[k])


func _collect_flags() -> Dictionary:
	if has_node("/root/WorldState"):
		var ws: Node = get_node("/root/WorldState")
		if "flags" in ws:
			var v: Variant = ws.get("flags")
			if v is Dictionary:
				return (v as Dictionary).duplicate(true)
			# flags may be uint64 bits
			return {"value": v}
	return {}


func _collect_rng_salt() -> int:
	if typeof(WeatherSystem) != TYPE_NIL and "world_seed" in WeatherSystem:
		return int(WeatherSystem.world_seed)
	if has_node("/root/WorldState"):
		var ws: Node = get_node("/root/WorldState")
		if "seed" in ws:
			return int(ws.get("seed"))
		if "rng_salt" in ws:
			return int(ws.get("rng_salt"))
	return 0


func _collect_persist() -> Dictionary:
	var out: Dictionary = {}
	var tree: SceneTree = get_tree()
	if tree == null:
		return out
	var nodes: Array[Node] = tree.get_nodes_in_group("persist")
	for node in nodes:
		if not is_instance_valid(node):
			continue
		var key: String = ""
		if "persist_key" in node:
			key = str(node.get("persist_key"))
		elif "save_key" in node:
			key = str(node.get("save_key"))
		else:
			# use path as stable key; fallback to name
			if node.is_inside_tree():
				key = str(node.get_path())
			else:
				key = str(node.name)
		if key.is_empty():
			key = str(node.name)
		var data: Dictionary = {}
		if node.has_method("to_dict"):
			var v: Variant = node.call("to_dict")
			if v is Dictionary:
				data = (v as Dictionary).duplicate(true)
		elif node.has_method("get_persist_data"):
			var v2: Variant = node.call("get_persist_data")
			if v2 is Dictionary:
				data = (v2 as Dictionary).duplicate(true)
		elif node.has_method("save_data"):
			var v3: Variant = node.call("save_data")
			if v3 is Dictionary:
				data = (v3 as Dictionary).duplicate(true)
		else:
			# generic dug/drift flags — collect without rerolling
			for prop in ["dug", "taken", "collected", "is_dug", "is_taken", "drift_taken", "is_collected", "looted", "flipped", "replaced"]:
				if prop in node:
					data[prop] = node.get(prop)
			# also persist visibility/disabled for dug/drift
			if node is CanvasItem:
				# only store if meaningful for dug/drift
				if data.has("dug") or data.has("taken"):
					data["visible"] = (node as CanvasItem).visible
			if data.is_empty():
				# ensure at least existence is tracked so loader can hide if needed
				data = {"_exists": true}
				if "position" in node:
					var p: Variant = node.get("position")
					if p is Vector2:
						data["position"] = {"x": (p as Vector2).x, "y": (p as Vector2).y}
		out[key] = data
	return out


func _apply_persist(data: Variant) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var dict: Dictionary = {}
	if data is Dictionary:
		dict = data as Dictionary
	elif data is Array:
		# legacy array form: [{path, data}, ...]
		for entry in (data as Array):
			if entry is Dictionary and (entry as Dictionary).has("path"):
				dict[str((entry as Dictionary)["path"])] = (entry as Dictionary).get("data", {})
		if dict.is_empty():
			return
	else:
		return
	if dict.is_empty():
		return
	var nodes: Array[Node] = tree.get_nodes_in_group("persist")
	var by_path: Dictionary = {}
	var by_key: Dictionary = {}
	for node in nodes:
		if not is_instance_valid(node):
			continue
		var pkey: String = ""
		if "persist_key" in node:
			pkey = str(node.get("persist_key"))
			by_key[pkey] = node
		elif "save_key" in node:
			pkey = str(node.get("save_key"))
			by_key[pkey] = node
		if node.is_inside_tree():
			by_path[str(node.get_path())] = node
		by_key[str(node.name)] = node

	for key in dict.keys():
		var node: Node = null
		var kstr: String = str(key)
		if by_path.has(kstr):
			node = by_path[kstr] as Node
		elif by_key.has(kstr):
			node = by_key[kstr] as Node
		else:
			node = tree.root.find_child(kstr.get_file(), true, false)
			if node == null:
				node = get_node_or_null(kstr)
		if node == null or not is_instance_valid(node):
			continue
		var d: Variant = dict[key]
		var payload: Dictionary = {}
		if d is Dictionary:
			payload = d as Dictionary
		else:
			continue
		if node.has_method("from_dict"):
			node.call("from_dict", payload)
			continue
		if node.has_method("set_persist_data"):
			node.call("set_persist_data", payload)
			continue
		if node.has_method("load_data"):
			node.call("load_data", payload)
			continue
		# generic restore — set dug/taken without rerolling loot
		for prop in payload.keys():
			var pkey2: String = str(prop)
			if pkey2 == "position" and payload[prop] is Dictionary and "position" in node:
				var pd: Dictionary = payload[prop] as Dictionary
				node.set("position", Vector2(float(pd.get("x", 0)), float(pd.get("y", 0))))
			elif pkey2 == "visible" and node is CanvasItem:
				(node as CanvasItem).visible = bool(payload[prop])
			elif pkey2 in node:
				node.set(pkey2, payload[prop])
		# if taken/dug implies hidden, enforce
		if payload.get("taken", false) == true or payload.get("is_taken", false) == true or payload.get("drift_taken", false) == true:
			if node is CanvasItem:
				(node as CanvasItem).visible = false
			if "taken" in node:
				node.set("taken", true)
			if node.has_method("set_taken"):
				node.call("set_taken", true)
