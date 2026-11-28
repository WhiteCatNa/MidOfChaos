extends SceneTree
var checks := 0
var failures := 0
var draws := 0
func check(ok: bool, name: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("TIDAL_ART_FAIL ",name)
class Probe extends Node2D:
	var tree: SceneTree
	var art = preload("res://Art.gd").new()
	func _draw() -> void:
		var exclusion := Rect2(0,0,640,200)
		var fixture: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://actual-tides.json"))
		tree.check(fixture is Array and fixture.size()==2,"actual Main tide fixture")
		if fixture is Array and fixture.size()==2:
			var previous_y := -1.0
			for sample_set: Dictionary in fixture:
				var actual: Array = sample_set.samples
				var dynamic_mask := [Rect2(100,0,10,200)]
				var actual_bands: Array = art.coastal_flats_bands(actual,float(sample_set.waterline),7,184.0,640.0,dynamic_mask,true)
				var safe := actual.size()==641 and not actual_bands.is_empty() and actual_bands.size() <= 320
				var first_y := -1.0
				for band: Dictionary in actual_bands:
					var rect: Rect2 = band.rect
					if rect.intersects(dynamic_mask[0]): safe = false
					if band.kind=="wet" and first_y < 0: first_y = rect.position.y
				tree.check(safe and first_y >= 0,"actual 641 tide and exclusion")
				if previous_y >= 0: tree.check(first_y != previous_y,"distinct live waterlines")
				previous_y = first_y
				art.draw_coastal_flats(self,actual,float(sample_set.waterline),7,184.0,640.0,dynamic_mask,true)
		var patches: Array = art.coastal_flats_patches([120.0,130.0],125.0,7,184.0,640.0,[exclusion])
		tree.check(patches.is_empty(),"fully excluded patches")
		tree.check(art.coastal_flats_bands([120.0,130.0],125.0,7,184.0,640.0,[],false).is_empty(),"uncertified mask suppressed")
		tree.check(art.coastal_flats_bands([120.0,130.0],125.0,7,184.0,640.0,[exclusion],true).is_empty(),"full mask suppresses bands")
		var bands: Array = art.coastal_flats_bands([120.0,130.0],125.0,7,184.0,640.0,[],true)
		tree.check(bands.size() > 0 and bands.size() <= 320,"band segment limit")
		tree.check(art.coastal_flats_bands([120.0,NAN],125.0,7,184.0,640.0,[],true).is_empty(),"invalid sample suppressed")
		var max_samples := []
		max_samples.resize(1025)
		max_samples.fill(120.0)
		tree.check(not art.coastal_flats_bands(max_samples,125.0,7,184.0,640.0,[],true).is_empty(),"1025 samples accepted")
		max_samples.append(120.0)
		tree.check(art.coastal_flats_bands(max_samples,125.0,7,184.0,640.0,[],true).is_empty(),"1026 samples rejected")
		var target := Rect2(100,120,12,64)
		var safe := true
		for row: Dictionary in art.coastal_flats_bands([120.0,130.0],125.0,7,184.0,640.0,[target],true):
			if (row.rect as Rect2).intersects(target): safe = false
		tree.check(safe,"dynamic target excluded")
		tree.check(art.coastal_flats_patches([120.0,130.0],125.0,7,184.0,640.0,[]).size() <= 24,"patch limit")
		art.draw_coastal_flats(self,[120.0,130.0],125.0,7,184.0,640.0,[exclusion])
		art.draw_coastal_flats(self,[120.0,130.0],125.0,7,184.0,640.0,[],true)
		art.draw_coastal_flats(self,[],125.0,7,184.0,640.0,[])
		art.draw_coastal_flats(self,[120.0,NAN],125.0,7,184.0,640.0,[])
		art.draw_coastal_flats(self,[120.0,"invalid"],125.0,7,184.0,640.0,[])
		art.draw_coastal_flats(self,[120.0,130.0],125.0,7,184.0,640.0,["invalid"])
		var oversized := []
		oversized.resize(1026)
		oversized.fill(120.0)
		art.draw_coastal_flats(self,oversized,125.0,7,184.0,640.0,[])
		tree.draws += 1
func _initialize() -> void:
	var node := Probe.new()
	node.tree = self
	root.add_child.call_deferred(node)
	call_deferred("finish")
func finish() -> void:
	await process_frame
	await process_frame
	print("TIDAL_ART checks=",checks," failures=",failures," draws=",draws)
	quit(1 if failures or draws != 1 else 0)
