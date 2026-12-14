extends "res://HarborInk.gd"
## The strip is a cross-section of the water, 410 × 72 native pixels.
## Everything about a possible catch stays behind the fishing session.
const SEA_LIGHT := [Color("84ded3"),Color("54bfc6"),Color("319fb6"),Color("287e9d"),Color("226081"),Color("204967"),Color("183653")]
const STREAM := [Color("b5e5c1"),Color("83cba8"),Color("4eaba0"),Color("358a8c"),Color("256977"),Color("185361"),Color("163a4e")]
const POND := [Color("c7ddbe"),Color("a3ccb6"),Color("65aba5"),Color("418aa1"),Color("326e8a"),Color("2d5479"),Color("283959")]
const GROTTO := [Color("83afc6"),Color("5b91b4"),Color("496e9f"),Color("40587f"),Color("33416d"),Color("292f50"),Color("211f3f")]
const NIGHT := [Color("639aa6"),Color("367c8f"),Color("255d7a"),Color("214668"),Color("193755"),Color("172943"),Color("141e38")]

func _stone(x: int, y: int, rx: int, ry: int, a: Color, b: Color, c: Color) -> void:
	oval(x, y, rx, ry, a)
	oval(x-1, y-2, maxi(1, rx-2), maxi(1, ry-2), b)
	r(x-rx+2, y-1, rx+1, 1, c)
	r(x-2, y-ry+1, 3, 1, c)
	r(x+3, y-2, 2, 1, a)

func _grass(x: int, y: int, high: int, lean: int, a: Color, b: Color, c: Color) -> void:
	for k: int in 3:
		var stem := x + 2*(k-1)
		var end := maxi(5, high - 5*absi(k-1))
		for j: int in end:
			var dx := stem + roundi(1.33*sin(j*0.47 + k) + float((k-1)*4 + lean)*j/end)
			r(dx, y-j, 2, 2, a)
			if j > 2: dot(dx, y-j, b)
			if j > end-4: dot(dx, y-j, c)
			if j%6 == 3 and j < end-3:
				var d := -1 if ((k+j)%4)<2 else 1
				r(dx+d, y-j-1, 2, 2, b)
				dot(dx+d*2, y-j-2, c)

func _crystal(x: int, y: int, height: int, facing: int) -> void:
	for j: int in height:
		var x0 := x + roundi(0.35*j*facing)
		var tip := mini(height-j, 4)
		r(x0-tip, y-j, tip*2, 1, Color("362c61"))
		r(x0-tip+1, y-j, tip, 1, IRIS)
		if j>2: dot(x0-tip+1, y-j, Color("c3b4f1"))
		if j>6: dot(x0, y-j, Color("916fcd"))
	spark(x + roundi(height*0.35*facing)-1, y-height+1, Color("8bc2ee"))

func _anemone(x: int, y: int, high: int) -> void:
	for n: int in 5:
		var dx := x + n*3-6
		var top := y-high+(n*7+high)%6
		line(x, y, dx, top, WINE, 3)
		line(x, y-1, dx, top-1, RED, 2)
		r(dx, top-2, 2, 3, EMBER)
		r(dx, top-3, 2, 1, BLUSH)

func _lily(x: int, d: int) -> void:
	oval(x, 3, d, 2, ROOT)
	r(x-d+2, 1, d*2-3, 2, GREEN)
	r(x-d+4, 1, d-5, 1, SPRIG)
	line(x+1, 4, x-3, 14, ROOT)
	line(x-3, 14, x-2, 19, TEAL)
	r(x-3, 0, 7, 2, PINK)
	r(x-1, 0, 3, 1, WHITE)

func seabed(water: int, night: bool) -> Texture2D:
	canvas(410, 72, 0)
	var c: Array = STREAM if water==1 else POND if water==2 else GROTTO if water==3 else SEA_LIGHT
	if night and water!=3: c = NIGHT
	img.fill(c[0])
	var heights := [0,5,12,23,40,52,61]
	for level: int in range(1,7):
		for x: int in range(0,w,3):
			var depth: int = heights[level] + roundi(1.6*sin(float(x)*.103+level*2)+sin(float(x)*.047-level))
			r(x,depth,3,h-depth,c[level])
	# Soft diagonal sun shafts fall behind the moving silhouette. The
	# central band stays quiet enough to read both edges of the net.
	for ray: int in [21,64,78,163,226,287,306,382]:
		for j: int in range(2,55,2):
			var xx := ray - floori(float(j)*.64)
			var width := ray%17+4+floori(j*.14)
			var light := img.get_pixel(maxi(0,xx),j).lerp(c[0], .17 if j<28 else .08)
			r(xx,j,width,2,light)
			r(xx+width+4,j,3,2,light)
	for i: int in 51:
		var x := (i*41+i*i*7)%408
		var y := 1+(i*3+i%7)%10
		r(x,y,2+i%9,1,c[0] if i%3 else c[1])
		if i%4==0: r(x+4,y-1,3,1,FOAM if night else IVORY)
	for i: int in 32:
		var x := (11+i*101)%411
		var y := 13+(i*83)%40
		dot(x,y,c[1] if y<30 else c[3])
	for i: int in 29:
		var x := i*15-3
		var rx := 8 + i*19%9
		var ry := 3 + i*7%10
		oval(x,62,rx,ry,c[5])
		if water!=3 and i%3==0:
			_grass(x+2,63,ry+8,2,c[5],c[5],c[4])
	for i: int in 21:
		var x := i*21
		var rx := 11+i%5
		var ry := 4+(3*i+i*i)%7
		_stone(x,68,rx,ry,c[6],c[5],c[4])
	for x: int in [0,32,58,118,248,321,365,398]:
		if water==3:
			for side: int in [-1,0,1]:
				_crystal(x+side*5,67,(11+x%10 if side==0 else 7+x%6),side)
		else:
			var tall := 24 if x<50 or x>350 else 14
			_grass(x,68,tall + x%5, -6 if water==1 else (3 if x<200 else -3),c[6],Color("1f6b63"),Color("71b694") if not night else TEAL)
	for x: int in [0,44,84,148,201,278,342,386,407]:
		var height := (18 if x<20 or x>385 else 6)+x%5
		_stone(x,71,12+x%6,height,c[6],c[5],c[3] if water==1 else c[4])
	for i: int in 60:
		r(i*71%411,65+i%7,i%4+1,1,c[6] if i%3 else c[4])
	if water==3:
		for x: int in [0,8,19,43,121,230,322,381,388,399,408]:
			for j: int in 7:
				r(x-8+j,0,16-j*2,1+j*(1+x%3),c[5] if j<3 else c[6])
	elif water==2:
		for x: int in [12,35,126,284,382]: _lily(x,10+x%6)
	elif water==1:
		for x: int in [18,26,48,152,262,305,396]:
			line(x+1,69,x-10,59,TEAL,2)
			line(x,67,x-8,59,AIR,1)
	else:
		for x: int in [19,79,285,376]:
			if not night: _anemone(x,68,9+x%5)
			else: _grass(x,68,10,5,TEAL,AIR,MINT)
	return ImageTexture.create_from_image(img)

func catch_shadow(phase: int) -> Texture2D:
	canvas(36,20,0)
	# A common silhouette for every species. Tail flexes around the narrow
	# peduncle, while the body and the centre line keep their true position.
	for i: int in 10:
		var x := i+1+absi(phase)
		var half := 7-floori(i*.53)
		var offset := 10 + roundi(float(phase)*(1.0-float(i)*.12))
		r(x,offset-half,1,half*2,INK)
		r(x,offset-half+1,1,half*2-2,TANGERINE)
		if i<4: r(x,offset-2+i,1,5-i,INK)
		if i>1: dot(x,offset-half+1,BUTTER)
	for i: int in 12:
		r(11+i,5-mini(4,i),1,5,BARK)
		r(11+i,6-mini(4,i),1,3,TANGERINE)
	for i: int in 6:
		r(14+i,13,1,6-i,INK)
		r(14+i,14,1,4-i,EMBER)
	oval(20,10,13,6,INK)
	oval(20,10,12,5,STRAW)
	oval(21,11,11,4,GOLD)
	oval(22,12,10,3,BUTTER)
	r(14,13,16,2,LIME)
	r(18,14,9,1,WHITE)
	r(15,6,10,1,LIME)
	r(23,7,4,1,WHITE)
	r(22,9,1,4,HONEY)
	dot(23,13,HONEY)
	for x: int in [11,15,19]:
		r(x,8,2,1,WHITE)
		r(x+2,10,2,1,LIME)
	oval(27,9,2,2,INK)
	r(26,8,2,1,WHITE)
	r(31,11,3,1,INK)
	line(20,12,16,14,CLAY,2)
	r(17,13,3,1,TANGERINE)
	return cutout()

func medallion(quality: int, landed: bool) -> Texture2D:
	canvas(110, 110, 0)
	var trim := Color("c4d9eb") if quality==1 else GOLD if quality==2 else Color("dbbeff") if quality >= 3 else SAND
	oval(55,56,52,52,INK)
	oval(55,54,51,51,HONEY if landed else OAK)
	oval(55,53,50,50,BUTTER if landed else SAND)
	oval(55,53,48,48,BARK)
	oval(55,53,47,47,TEAL)
	oval(55,53,41,41,DEEP)
	oval(55,53,40,40,AIR if landed else NAVY)
	if landed:
		# Pale enamel separates even a very dark species from the rim.
		oval(55,53,39,39,FOAM)
		oval(55,49,35,33,Color("b2d9da"))
		line(25,42,32,32,FOAM)
		line(79,30,85,40,FOAM)
		r(38,25,5,1,WHITE)
		r(44,23,3,1,WHITE)
		r(66,30,9,1,FOAM)
	for j: int in 24:
		var at := Vector2(55,53) + Vector2.from_angle(TAU*j/24.0)*44
		r(roundi(at.x)-1,roundi(at.y)-1,2,2,trim if j%3==0 else AIR)
	for i: int in 10:
		var xx := 19 + i*7
		var y := 71 - i%3
		if i>0 and i<9: r(xx,y,5,1,AIR if landed else TEAL)
		if i>1 and i<8: r(xx+2,y+4,6,1,TEAL if landed else BLUE)
	if landed:
		for i: int in clampi(quality,0,3):
			var x := 55 + i*11 - (quality-1)*5
			oval(x,83,4,4,DEEP)
			r(x-3,82,7,2,trim)
			r(x-2,84,5,1,trim)
			r(x-2,85,1,1,trim)
			r(x+2,85,1,1,trim)
			r(x-1,81,3,1,trim)
			dot(x,80,WHITE)
			dot(x,82,WHITE)
		spark(28,32,WHITE)
		spark(81,65,WHITE)
		spark(76,27,WHITE)
	else:
		# An empty float tells the truth even when the reason was capacity.
		line(24,30,42,38,FOAM)
		line(42,38,55,40,FOAM)
		line(55,40,61,21,DEEP,4)
		line(55,40,61,21,STRAW,2)
		oval(61,22,3,3,RUST)
		r(60,20,3,2,BLUSH)
		oval(54,47,10,15,INK)
		oval(54,47,9,14,VERMILION)
		r(46,45,17,6,WHITE)
		r(48,38,2,6,BLUSH)
		oval(54,59,20,3,BLUE)
		r(34,58,16,1,MINT)
		r(56,58,18,1,FOAM)
		r(45,61,7,1,FOAM)
		r(30,63,8,1,AIR)
		r(60,63,22,1,TEAL)
	return ImageTexture.create_from_image(img)
