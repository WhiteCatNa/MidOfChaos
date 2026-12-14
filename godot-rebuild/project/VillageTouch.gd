extends RefCounted
## Click in the same half-unit world grid used by the village painter. Pointer
## targeting, unlike a nearby E prompt, begins at the pixel under the cursor.
const NO_FRAME := -2
const MISS := -1
var _masks := {}

func _is_ink(o: Dictionary, pt: Vector2) -> bool:
	var rect: Rect2 = o.rect
	if not rect.has_point(pt): return false
	var tex: Texture2D = o.texture
	if tex == null: return false
	var mask: BitMap = _masks.get(tex)
	if mask == null:
		var image := tex.get_image()
		if image == null or image.is_empty(): return false
		mask = BitMap.new()
		mask.create_from_image_alpha(image,0.5)
		# Only read an actual candidate on a click. Do not read back every
		# villager's animation frames or retain an unbounded set of poses.
		if _masks.size() >= 96: _masks.clear()
		_masks[tex] = mask
	var size := mask.get_size()
	var uv := (pt-rect.position)/rect.size
	var pixel := Vector2i((uv*Vector2(size)).floor()).clamp(Vector2i.ZERO,size-Vector2i.ONE)
	if o.get("mirror",false): pixel.x = size.x-1-pixel.x
	return mask.get_bitv(pixel)

# Do not let a distant face behind a solid awning steal a door click.
# The renderer reveals close neighbours under the eaves and blends actors
# crossing a depth plane. Keep that nearby conversation accessible.
func _covered(objects: Array[Dictionary], index: int, pt: Vector2, player: Vector2) -> bool:
	var feet: Vector2 = objects[index].feet
	for j: int in range(index+1,objects.size()):
		var top: Dictionary = objects[j]
		if top.has("villager") or top.has("rim") or not top.rect.has_point(pt): continue
		var plane: float = top.feet.y - (3.0 if top.has("facade") else 0.0)
		var depth := plane-feet.y
		if depth < 2.75 or top.get("opacity",1.0) < 0.5: continue
		if (top.has("facade") or top.has("cutaway") or top.get("occludes",false)) and feet.distance_to(player) <= 17.0:
			continue
		if _is_ink(top,pt): return true
	return false

func front(objects: Array[Dictionary], pt: Vector2, player: Vector2) -> int:
	if objects.is_empty(): return NO_FRAME
	for i: int in range(objects.size()-1,-1,-1):
		var o := objects[i]
		if not o.has("villager") and not o.has("rim"): continue
		if not _is_ink(o,pt): continue
		if o.has("rim") or _covered(objects,i,pt,player): return MISS
		return int(o.villager)
	return MISS

func staff_at(objects: Array[Dictionary], pt: Vector2) -> bool:
	for i: int in range(objects.size()-1,-1,-1):
		var row: Dictionary=objects[i]
		if not row.rect.has_point(pt) or not _is_ink(row,pt): continue
		return row.has("counter_staff")
	return false

# Inspect the frontmost opaque pixel, including the glass and raised
# cookware well above the native query circles. The destination returned
# is still the Core's original interactable point.
func fixture_at(objects: Array[Dictionary], pt: Vector2) -> Vector2:
	for i: int in range(objects.size()-1,-1,-1):
		var row: Dictionary=objects[i]
		if not row.rect.has_point(pt) or not _is_ink(row,pt): continue
		return row.get("fixture",Vector2.INF)
	return Vector2.INF

# A second click can collect the bowl even if the player's own hat
# overlaps it. Other foreground objects still block the tree behind.
func tree_visible_at(objects: Array[Dictionary], point: Vector2, foot: Vector2) -> Vector2:
	for i: int in range(objects.size()-1,-1,-1):
		var row := objects[i]
		if row.has("rim") or not row.rect.has_point(point): continue
		if row.has("orchard") and row.feet==foot: return row.orchard
		if row.get("opacity",1.)>=.5 and _is_ink(row,point): return Vector2.INF
	return Vector2.INF
