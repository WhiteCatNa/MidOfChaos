extends RefCounted
## A small native-pixel repertory shared by the pasture, both animal
## houses and the H notebook. No RNG, tween nodes or per-draw image edits.
const Pose = preload("res://HerdSketch.gd").Pose
const Fowl = preload("res://ShoreFowl.gd")
const Milk = preload("res://MilkHerd.gd")
const Small = preload("res://LittleFriends.gd")
var _birds := Fowl.new()
var _milk := Milk.new()
var _small := Small.new()
var _frames := {}
var _masks := {}

static func _key(kind: int, pose: int, mirror: bool) -> int:
	return ((kind*Pose.size()+pose)<<1) + int(mirror)

func painter(kind: int) -> RefCounted:
	match kind:
		0,1,4,5: return _birds
		2,3,7: return _milk
		6,8,9: return _small
	return null

func texture(kind: int, pose: int, mirror: bool=false) -> Texture2D:
	if kind<0 or kind>9 or pose<0 or pose>=Pose.size(): return null
	var key := _key(kind,pose,mirror)
	if not _frames.has(key):
		var model := painter(kind)
		var pixels: Image = model.paint(kind,pose)
		if mirror: pixels.flip_x()
		var mask := BitMap.new()
		mask.create_from_image_alpha(pixels)
		_frames[key] = ImageTexture.create_from_image(pixels)
		_masks[key] = mask
	return _frames[key]

func touches(kind: int, pose: int, mirror: bool, pixel: Vector2i) -> bool:
	if texture(kind,pose,mirror)==null: return false
	var mask: BitMap = _masks[_key(kind,pose,mirror)]
	var size := mask.get_size()
	return pixel.x>=0 and pixel.y>=0 and pixel.x<size.x and pixel.y<size.y and mask.get_bitv(pixel)

static func leans_right(kind: int, slot: int) -> bool:
	# Stable through walking up to it, inspecting another animal and reloading.
	return posmod(slot*7 + kind*5 + 4,11)<5

static func expression(since: float) -> int:
	if since<0. or since>=1.55: return -1
	if since<.16: return Pose.REACH
	if since<1.07: return Pose.HAPPY
	if since<1.21: return Pose.BLINK
	if since<1.4: return Pose.TILT
	return Pose.WATCH

static func resting(kind: int, slot: int, seconds: float, pasture: bool, asleep: bool) -> int:
	if not is_finite(seconds) or seconds<0.: return Pose.WATCH
	# Independent periods and phases avoid a row of animals blinking, pecking
	# and breathing together. A hen pecks twice, a cow chews twice.
	var pulse := seconds*(.92 + posmod(kind*3+slot*11,17)*.01)
	var time := pulse + 3.814*slot + 1.618*kind + .315
	if asleep:
		return Pose.DEEP if fposmod(time,3.67)<1.38 else Pose.NAP
	var cycle := fposmod(time,11.7+posmod(slot+kind*2,5)*.55)
	if cycle<.14 or (cycle>6.34 and cycle<6.49): return Pose.BLINK
	if cycle>1.12 and cycle<1.66: return Pose.TILT
	if cycle>2.53 and cycle<5.33:
		if pasture:
			var peck := kind in [0,1,4,5]
			var t := (cycle-2.53) * (1.5 if peck else 1.)
			if t<.105: return Pose.LEAN
			if t<.220: return Pose.LOWER
			if t<.330: return Pose.NIBBLE
			if t<1.190:
				if peck:
					if t>.52 and t<.88: return Pose.LOWER
					if t>.42 and t<.99: return Pose.NIBBLE
				return Pose.GRAZE
			if t<1.320: return Pose.NIBBLE
			if t<1.445: return Pose.LOWER
			if t<1.585: return Pose.LEAN
			if t<1.825: return Pose.CHEW
			if t<2.015: return Pose.LEAN
			if t<2.230 and not peck: return Pose.CHEW
			if t<2.355 and not peck: return Pose.LEAN
		elif cycle>3.53 and cycle<3.94:
			return Pose.LEAN
	if cycle>8.76 and cycle<9.07: return Pose.TILT
	return Pose.BREATHE if fposmod(time,2.85)<.87 else Pose.WATCH
