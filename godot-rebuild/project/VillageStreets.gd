extends RefCounted
## An orthographic streetscape, computed once per terrain cache entry. All
## lanes are projected from actual road centrelines. Distance fields are
## joined before the stones are laid, so there are no overlapping end caps.
const C := preload("res://CoastPaint.gd")
const PAVE := 1
const EARTH := 2
const SLATE := 3
const TRACK := 4
const PORT := 5
const PLAZA := 6
const PORCH := 7
const MEADOW := 8
const STONE := [
	[Color("8c684d"),Color("b4926b"),Color("caa77a"),Color("d8bb8c"),Color("e7ce9e"),Color("f8e1b6")],
	[Color("806957"),Color("a5906b"),Color("bba57f"),Color("cfb58b"),Color("e1ca9e"),Color("f0dcaf")],
	[Color("80624e"),Color("ae8056"),Color("c99d6d"),Color("d9b27b"),Color("e0bd8b"),Color("f3d4a0")],
	[Color("62677a"),Color("89919d"),Color("a0acb7"),Color("b6c4cd"),Color("c8d6dc"),Color("e3eaf0")]
]
const LOAM := [
	[Color("806749"),Color("ab8250"),Color("c79a60"),Color("dcb578"),Color("edd096")],
	[Color("80684e"),Color("a78253"),Color("c2975f"),Color("d9b575"),Color("edca8d")],
	[Color("8b5837"),Color("ae7546"),Color("c79058"),Color("daaa69"),Color("eec887")],
	[Color("777789"),Color("969691"),Color("aca69f"),Color("c2bfb4"),Color("dad7c8")]
]
const SHINGLE := [Color("665d5d"),Color("83766d"),Color("9f9080"),Color("b7a78e"),Color("cebea2")]
var paved_pixels := PackedByteArray()
var _size: Vector2i
var _field := PackedFloat32Array()
var _code := PackedByteArray()
var _cells := PackedInt32Array()
var _start: int
var _season: int
var _seed: int
var _stone: Array
var _loam: Array
var _noise := FastNoiseLite.new()
var _greenhouse: bool
var _projection := PackedByteArray()
var _paver_seed: int
var _tones := PackedByteArray()

# World-space centres, half extents and corner radii are shared with
# the hand chart. The dock and the boatyard delimit the cargo landing.
static func squares(points: Dictionary) -> Array[Dictionary]:
	var courts: Array[Dictionary] = []
	if points.get("boatyard") is Vector2 and points.get("dock") is Vector2:
		var port := Vector2(points.dock.x,points.boatyard.y)
		var width: float = points.boatyard.x-port.x
		if width>16.:
			courts.append({"center":port+Vector2(width*.5,18.),"extent":Vector2(width*.5+6.,21.),"radius":19.5,"kind":PORT})
	if points.get("saloon") is Vector2:
		var p := Vector2(points.saloon)
		courts.append({"center":p+Vector2(3,5.5),"extent":Vector2(32,9.5),"radius":9.5,"kind":PLAZA})
		courts.append({"center":p+Vector2(27,-4),"extent":Vector2(13,18),"radius":11.5,"kind":PLAZA})
	if points.get("board") is Vector2:
		courts.append({"center":points.board+Vector2(6,0),"extent":Vector2(16,12),"radius":11.,"kind":PAVE})
	return courts

static func outline(court: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in range(4):
		var corner := Vector2(1 if i in [0,3] else -1,1 if i in [0,1] else -1)
		var center: Vector2 = court.center+corner*(court.extent-Vector2.ONE*court.radius)
		for j: int in range(6):
			var a := TAU*(i+j*.2)*.25
			var p: Vector2 = center+Vector2(cos(a),sin(a))*court.radius
			if pts.is_empty() or not pts[-1].is_equal_approx(p): pts.append(p)
	if pts.size()>1 and pts[0].is_equal_approx(pts[-1]): pts.remove_at(pts.size()-1)
	return pts


func _join(idx: int, distance: float, kind: int, rounding: float) -> void:
	if distance > 4.0: return
	var previous := _field[idx]
	if previous > 100.: _cells.append(idx)
	# A short smooth union makes a single worn corner at T junctions.
	var overlap := maxf(0.,rounding-absf(previous-distance))
	_field[idx] = minf(previous,distance)-overlap*overlap/(rounding*4.)
	if previous > distance or (kind>=PORT and distance<-.2): _code[idx] = kind

func _lane(a: Vector2, b: Vector2, radius: float, kind: int, order: int) -> void:
	var vector := b-a
	var length := vector.length()
	if length < .01 or not is_finite(length): return
	var normal := vector/length
	var low := Vector2i((a.min(b)-Vector2.ONE*(radius+10.)).floor()).max(Vector2i(1,_start))
	var high := Vector2i((a.max(b)+Vector2.ONE*(radius+10.)).ceil()).min(_size-Vector2i.ONE)
	var bend := minf(radius*.64,length*.053) * (1. if order%2==0 else -1.)
	if kind == PAVE: bend *= .72
	var rounding := clampf(radius*.8,2.,6.)
	if high.x<=low.x or high.y<=low.y: return
	if vector.x==0. or vector.y==0.:
		_axis_lane(a,normal,length,radius,bend,rounding,kind,order,low,high)
		return
	for y: int in range(low.y,high.y):
		for x: int in range(low.x,high.x):
			var v := Vector2(x+.5,y+.5)-a
			var u := v.dot(normal)
			var t := clampf(u/length,0.,1.)
			var bow := t*(1.-t)*4.
			var sweep := (.43+.69*cos(t*4.4+order*.83)) if length>82. else 1.
			var lateral := v.cross(normal) - bow*bend*sweep
			var extension := u-t*length
			var partial := radius+bow*sin(t*9.4+order*4.5)*(.42 if kind==PAVE else .65)
			var d := sqrt(lateral*lateral+extension*extension)-partial
			_join(y*_size.x+x,d,kind,rounding)

# For orthogonal runs, every pixel across one section has the same
# curve and shoulder. Keep row-major visitation for overlapping tufts.
func _axis_lane(a: Vector2,normal: Vector2,length: float,radius: float,bend: float,rounding: float,kind: int,order: int,low: Vector2i,high: Vector2i) -> void:
	var horizontal := normal.y==0.
	var direction := normal.x if horizontal else normal.y
	var start := a.x if horizontal else a.y
	var lo := low.x if horizontal else low.y
	var hi := high.x if horizontal else high.y
	var sections := PackedVector3Array()
	sections.resize(hi-lo)
	for i: int in range(lo,hi):
		var u := (i+.5-start)*direction
		var t := clampf(u/length,0.,1.)
		var bow := t*(1.-t)*4.
		var sweep := (.43+.69*cos(t*4.4+order*.83)) if length>82. else 1.
		var shift := bow*bend*sweep
		var extension := u-t*length
		var partial := radius+bow*sin(t*9.4+order*4.5)*(.42 if kind==PAVE else .65)
		sections[i-lo] = Vector3(shift,extension*extension,partial)
	for y: int in range(low.y,high.y):
		var base := _size.x*y
		var lateral_y := -(y+.5-a.y)*direction
		for x: int in range(low.x,high.x):
			var section := sections[x-lo if horizontal else y-lo]
			var lateral := (lateral_y if horizontal else (x+.5-a.x)*direction)-section.x
			if absf(lateral)>section.z+4.: continue
			var d := sqrt(lateral*lateral+section.y)-section.z
			if d<=4.: _join(base+x,d,kind,rounding)

func _yard(center: Vector2, half_size: Vector2, cut: float, kind: int) -> void:
	var low := Vector2i(center-half_size-Vector2(6,6)).max(Vector2i(1,_start))
	var high := Vector2i(center+half_size+Vector2(6,6)).min(_size-Vector2i.ONE)
	for y: int in range(low.y,high.y):
		for x: int in range(low.x,high.x):
			var m := (Vector2(x+.5,y+.5)-center).abs()-half_size+Vector2.ONE*cut
			var d := m.max(Vector2.ZERO).length()+minf(maxf(m.x,m.y),0.)-cut
			_join(y*_size.x+x,d,kind,5.)

func _network(segments: Array[Dictionary], points: Dictionary) -> void:
	var n := 0
	for seg: Dictionary in segments:
		var a := Vector2(seg.a)*2.
		var b := Vector2(seg.b)*2.
		var width := clampf(float(seg.width),1.,18.)
		var kind := PAVE
		match str(seg.style):
			"farm": kind = EARTH
			"mine": kind = SLATE
			"footpath": kind = TRACK
		if seg.id=="greenhouse_link" and not _greenhouse:
			kind = MEADOW
			width *= .87
		if seg.id in ["harbor_work_yard","boatyard_street_link"]: width *= .83
		if maxf(a.y,b.y)<_start-width: continue
		_lane(a,b,width+(.15 if width>=6. else .25),kind,n)
		n += 1
	for court: Dictionary in squares(points):
		_yard(court.center*2.,court.extent*2.,court.radius*2.,court.kind)
	# Low, irregular aprons under the mine hoist and the stockpile.
	for item: Array in [
		["minecart",Vector2(3,1),Vector2(19,10)],
		["mine",Vector2(-2,-3),Vector2(30,13)],
		["quarry",Vector2(0,1),Vector2(23,11)],
		["barn",Vector2(3,8),Vector2(20,10)],
		["coop",Vector2(3,6),Vector2(18,9)]
	]:
		if not points.get(item[0]) is Vector2: continue
		var kind := EARTH if item[0] in ["barn","coop"] else SLATE
		_yard(points[item[0]]*2.+item[1],item[2],item[2].y,kind)
	if _greenhouse and points.get("greenhouse") is Vector2:
		_yard(Vector2(points.greenhouse)*2.+Vector2(0,4),Vector2(18,8),7.,EARTH)
	if points.get("board") is Vector2:
		_yard(Vector2(points.board)*2.,Vector2(18,16),14.,PAVE)
	if points.get("bus") is Vector2:
		var stop := Vector2(points.bus)*2.
		_yard(stop,Vector2(30,13),11.,PAVE)
		_lane(stop,Vector2(_size.x+4,stop.y),6.5,PAVE,0)
	for id: String in ["home","shop","saloon","hall","smith","museum","barn","coop","movie","joja"]:
		if not points.get(id) is Vector2: continue
		var organic := id in ["barn","coop"]
		_yard(Vector2(points[id])*2.+Vector2(0,4),Vector2(15 if organic else 14,8),7.,EARTH if organic else PORCH)

func _paving() -> Image:
	# Unequal slabs, chamfered ends, a narrow joint and one bright edge.
	# Work in a small seamless swatch, then add local wear to break up repeats.
	const W := 160
	const H := 120
	if _paver_seed==_seed and not _tones.is_empty(): return _color_paving(W,H)
	_paver_seed = _seed
	_tones.resize(W*H)
	var costs := PackedFloat64Array()
	for y: int in range(-9,10):
		for x: int in range(-12,13):
			var dx := absf(float(x))
			var dy := absf(float(y))*1.46
			costs.append(maxf(dx,dy)*.5+(dx+dy+sqrt(dx*dx+dy*dy))*.23)
	var first := PackedFloat32Array()
	var second := PackedFloat32Array()
	var tile := PackedInt32Array()
	first.resize(W*H)
	first.fill(999.)
	second.resize(W*H)
	second.fill(999.)
	tile.resize(W*H)
	for j: int in range(20):
		for i: int in range(16):
			var k := C._hash(i,j,_seed)
			var px := i*10+4*(j%2)+k%5
			var py := j*6+2+(k/97)%3
			var n := 0
			for y: int in range(py-9,py+10):
				var start := posmod(y,H)*W
				for x: int in range(px-12,px+13):
					var d := costs[n]
					n+=1
					var idx := start+posmod(x,W)
					if d < first[idx]:
						second[idx] = first[idx]
						first[idx] = d
						tile[idx] = k
					elif d < second[idx]:
						second[idx] = d
	for y: int in range(H):
		for x: int in range(W):
			var idx := y*W+x
			var seed_value := tile[idx]
			var side := (second[idx]-first[idx])
			var tone := 3
			if seed_value%6==0: tone = 4
			elif seed_value%6==1: tone = 2
			if side < 1.1:
				tone = 1 if seed_value%7 else 0
			elif tile[posmod(y-1,H)*W+x] != seed_value or tile[y*W+posmod(x-1,W)]!=seed_value:
				tone = mini(5,tone+1)
			elif tile[posmod(y+1,H)*W+x] != seed_value:
				tone -= 1
			elif seed_value%4==1 and (x+3*y)%14==2:
				tone += 6
			_tones[idx] = tone
	return _color_paving(W,H)

func _color_paving(width: int,height: int) -> Image:
	var sheet := Image.create(width,height,false,Image.FORMAT_RGB8)
	var tones: Array = _stone.duplicate()
	for c: Color in _stone: tones.append(c.lerp(_stone[5],.45))
	for y: int in range(height):
		for x: int in range(width):
			sheet.set_pixel(x,y,tones[_tones[y*width+x]])
	return sheet

func _paint(img: Image, pavers: Image) -> void:
	var winter := _season == 3
	var margin: Color = [Color("7a963f"),Color("709643"),Color("c68742"),Color("dceaf0")][_season]
	var shale: Array = _stone if winter else SHINGLE
	for idx: int in _cells:
		var y := idx/_size.x
		var x := idx%_size.x
		var kind := _code[idx]
		var rough := kind in [EARTH,SLATE,TRACK,MEADOW]
		var k := C._hash(x,y,_seed)
		var local := _noise.get_noise_2d(x,y)
		var noise := _noise.get_noise_2d(x*.32+128.,y*.32)
		var d := _field[idx]+(1.85 if rough else 1.)*local+noise
		var bg := img.get_pixel(x,y)
		if d>2.3:
			if k%13==1:
				img.set_pixel(x,y,bg.lerp(margin,.68))
			continue
		if d>.5:
			var edge := _loam[1] as Color if k%4 else margin
			img.set_pixel(x,y,bg.lerp(edge,clampf(.65-d*.26+local*.34,0.,.7)))
			continue
		var color: Color
		if rough:
			var dye: Array = shale if kind == SLATE else _loam
			var track := .5+.5*sin(x*.19+y*.13+local)
			var level := clampi(roundi(2.15+1.45*local+noise+track*.36),1,3)
			if d>-1.2: level = 1 if k%3 else 2
			if k%35==1: level = 4
			color = dye[level]
			if kind in [TRACK,SLATE]:
				var rock := pavers.get_pixel(x%160,y%120)
				color = color.lerp(rock, .38 if kind==TRACK else .24)
			if kind == MEADOW:
				color = bg.lerp(color,clampf(.28+local*.42+noise*.24,.02,.58))
			elif d>-.8: color = color.lerp(bg,.39 if k%4 else .8)
			elif kind == SLATE:
				color = color.lerp(_loam[2],.16)
				if k%64==2: color = _stone[1]
		else:
			paved_pixels[idx>>3] |= 1<<(idx&7)
			color = pavers.get_pixel(x%160,y%120)
			var wear := clampf(.13+noise*.36+local*.26,.04,.64)
			color = color.lerp(_stone[3],wear)
			if d>-.44:
				color = _stone[0] if k%4 else _stone[1]
			elif d>-2.25:
				# Block edging follows the outer contour even on a curve.
				var vx := _field[idx+1]-_field[idx-1]
				var vy := _field[idx+_size.x]-_field[idx-_size.x]
				var along := y if absf(vx)>absf(vy) else x
				color = _stone[5] if vx+vy <= .1 else _stone[3]
				if along%8==0: color = _stone[1]
			elif d>-3.05: color = _stone[1]
			elif kind==PORT:
				color = color.lerp(Color("779c9e") if not winter else _stone[2],.20)
			elif kind==PLAZA: color = color.lerp(_loam[3],.17)
		img.set_pixel(x,y,color)

func _stepping_stones(img: Image, segments: Array[Dictionary]) -> void:
	for seg: Dictionary in segments:
		if seg.style not in ["farm","footpath","mine"]: continue
		var a := Vector2(seg.a)*2.
		var b := Vector2(seg.b)*2.
		var lane := b-a
		var length := lane.length()
		if length<1. or not is_finite(length): continue
		var dir := lane/length
		var count := mini(384,roundi(length/9.))
		for j: int in range(count):
			var k := C._hash(j,int(a.x)-int(b.y),_seed)
			if k%6==1 and seg.style!="footpath": continue
			var pos := a.lerp(b,(j+.5)/count)+dir.orthogonal()*(float(k%5)-2.)*.73
			var x := roundi(pos.x)
			var y := roundi(pos.y)
			if x<6 or x>=_size.x-7 or y<_start+3 or y>_size.y-7: continue
			var idx := x+y*_size.x
			if _field[idx]>-2. or _code[idx] not in [EARTH,TRACK,SLATE,MEADOW]: continue
			if _code[idx]==MEADOW and k%5!=2: continue
			var rx := (2+k%3) if absf(dir.x)>.6 else 2+k%2
			var ry := 1+(k/47)%2
			var wet := img.get_pixel(x,y)
			C._oval(img,x,y+1,rx,ry,wet.lerp(_stone[0],.78))
			C._oval(img,x,y,rx,ry,wet.lerp(_stone[3+(k/12)%2],.81))
			C._r(img,x-rx+1,y-ry+1,rx,1,_stone[4])
			C._r(img,x+rx-1,y,1,1,_stone[2])
			if k%3: img.set_pixel(x-rx,y+1,wet)

func _inlay(img: Image, center: Vector2) -> void:
	# Compass rose in cut stone, with a muted brass pointer to sea.
	if center.x<18 or center.x>_size.x-18 or center.y<_start+18 or center.y>_size.y-18: return
	var ink := Color("667e7b") if _season!=3 else Color("8194a1")
	for j: int in range(-13,14):
		for i: int in range(-15,16):
			var x := int(center.x)+i
			var y := int(center.y)+j
			var d := Vector2(i,j*1.25)
			var rad := d.length()
			if rad>15. or _field[y*_size.x+x]>-1.0: continue
			var c := img.get_pixel(x,y)
			var a := d.abs()
			var star := maxf(a.x,a.y)+minf(a.x,a.y)*3.6
			if rad>14.2: c=_stone[1]
			elif rad>13.: c=_stone[4]
			elif rad>11.8: c=ink
			elif rad<2.5: c=_stone[4]
			elif star<12.: c=Color("ba704d") if j<0 and a.y>a.x else ink
			elif absf(a.x-a.y)<1. and rad<8.: c=_stone[1]
			else: c=c.lerp(_stone[4],.48)
			img.set_pixel(x,y,c)

func paint(img: Image, clearance: Image, segments: Array[Dictionary], points: Dictionary, season: int, seed_value: int, shoreline: float, greenhouse := false) -> void:
	_size = img.get_size()
	_greenhouse = greenhouse
	paved_pixels.resize((_size.x*_size.y+7)/8)
	paved_pixels.fill(0)
	if _size.x<3 or _size.y<3 or segments.is_empty(): return
	_start = clampi(roundi(2.*shoreline),1,_size.y-1)
	_season = clampi(season,0,3)
	_seed = seed_value
	_stone = STONE[_season]
	_loam = LOAM[_season]
	_noise.seed = seed_value
	_noise.frequency = .145
	_noise.fractal_octaves = 2
	# The shape depends on the complete projection, including the gate
	# and the greenhouse. Reuse it for a palette change only.
	var signature := var_to_bytes([segments,points,_size,_start,_greenhouse])
	if signature!=_projection:
		_projection = signature
		_field.resize(_size.x*_size.y)
		_field.fill(9999.)
		_code.resize(_field.size())
		_code.fill(0)
		_cells.clear()
		_network(segments,points)
	# The planting pass and the pavement share a footprint. Keep a clear
	# lip around the entire joined court, not just its original edges.
	for idx: int in _cells:
		if _field[idx] <= 1.:
			clearance.set_pixel(idx%_size.x,idx/_size.x,Color.WHITE)
	_paint(img,_paving())
	# The normal calculation reserves a one-pixel border. At the coach
	# exit carry each paving course and its footstep material right through.
	if points.get("bus") is Vector2:
		var stop_y := roundi(points.bus.y*2.)
		for y: int in range(maxi(_start,stop_y-16),mini(_size.y,stop_y+16)):
			var last := (y+1)*_size.x-1
			var prev := last-1
			if not (paved_pixels[prev>>3] & (1<<(prev&7))): continue
			img.set_pixel(_size.x-1,y,img.get_pixel(_size.x-2,y))
			clearance.set_pixel(_size.x-1,y,Color.WHITE)
			paved_pixels[last>>3] |= 1<<(last&7)
	_stepping_stones(img,segments)
	_verges(img)
	if points.get("boatyard") is Vector2 and points.get("dock") is Vector2:
		_inlay(img,Vector2(points.dock.x+points.boatyard.x,points.boatyard.y*2.+21))

func _verges(img: Image) -> void:
	# Set the last stones into soil. A few chips and wisps can cross a
	# single pixel of the curb, leaving centre lines clear when walking.
	var olive: Color = [Color("689140"), Color("4d883e"), Color("99773c"), Color("91a6ab")][_season]
	var blade: Color = [Color("a9c948"), Color("95bd39"), Color("dc9c38"), Color("d0e2e9")][_season]
	var bud: Color = [Color("fff2c5"),Color("ffe48e"),Color("ffd68b"),Color("eef9ff")][_season]
	for idx: int in _cells:
		var dist := _field[idx]
		if dist < 1.15 or dist > 3.85: continue
		var x := idx%_size.x
		var y := idx/_size.x
		if y<=_start+3 or x<4 or x>=_size.x-4 or y>=_size.y-4: continue
		var seed_value := C._hash(x,y,_seed+31)
		if seed_value%11: continue
		var tile := img.get_pixel(x,y)
		var gray := _code[idx]==SLATE
		if gray or seed_value%3==1:
			var pebble: Color = SHINGLE[3] if gray and _season!=3 else _stone[3]
			img.set_pixel(x,y+1,tile.lerp(_stone[0],.62))
			C._r(img,x,y,2,1,tile.lerp(pebble,.8))
			if seed_value%3==1: img.set_pixel(x,y,_stone[4])
		else:
			C._r(img,x-1,y,3,1,tile.lerp(olive,.9))
			if seed_value%2:
				img.set_pixel(x,y-1,blade)
				img.set_pixel(x-1,y-2,blade)
				img.set_pixel(x+1,y-1,olive)
				if seed_value%7==0:
					img.set_pixel(x+1,y-2,bud)
			else:
				img.set_pixel(x-1,y-1,blade)
				img.set_pixel(x+1,y,blade)
