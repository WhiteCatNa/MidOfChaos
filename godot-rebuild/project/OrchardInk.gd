extends "res://VillageKit.gd"
## Mature trees use the same half-unit grid as their hit masks. The sap
## bowl and fruit are ink, too. Only the little animated glints are not.
const CLUMPS := [
	[[18,20,12,8],[25,15,9,7],[8,17,7,8],[11,9,8,6],[20,8,9,7],[27,16,6,5],[13,18,9,6],[21,20,6,5]],
	[[19,19,10,8],[9,19,8,7],[27,18,8,7],[23,11,9,7],[12,10,7,7],[17,6,6,5],[15,18,9,8],[26,20,5,4]],
	[[18,19,11,7],[25,16,7,7],[10,18,9,8],[25,10,6,5],[10,10,6,6],[15,8,7,6],[18,14,8,7],[16,21,9,5]],
	[[18,19,9,8],[9,18,7,7],[26,19,8,7],[14,12,7,6],[25,11,8,6],[21,7,6,6],[18,20,9,7],[9,16,6,5]]
]
const BUNCHES := [[8,16],[24,11],[18,22]]
var _cache := {}
var _tones: Array[Color] = []

func picture(quarter: int, tree: Dictionary) -> Texture2D:
	season=clampi(quarter,0,3)
	var index:=posmod(int(tree.get("index",0)),4)
	var fruit: bool=tree.get("fruit_ready")==true
	var tapped: bool=tree.get("tapped")==true
	var sap: bool=tapped and tree.get("sap_ready")==true
	var key: int=(((season*4+index)*2+int(fruit))*2+int(tapped))*2+int(sap)
	if _cache.has(key): return _cache[key]
	canvas(36,40,341+index*31)
	_tones.clear()
	var ramp: Array=C.FOLIAGE[season]
	if season==2 and index==0: ramp=C.MAPLE
	if season==2 and index==1: ramp=C.OCHRE
	if season==0 and index==2: ramp=C.SPRAY
	for ink: String in ramp: _tones.append(Color(ink))
	_boughs(index)
	var i:=0
	for a: Array in CLUMPS[index]:
		_leaves(a[0],a[1],a[2],a[3],i)
		i+=1
	if fruit:
		for pair: Array in BUNCHES: _fruit(pair[0],pair[1])
	if tapped: _vessel(sap)
	var tex:=ImageTexture.create_from_image(img)
	_cache[key]=tex
	return tex

func _boughs(index: int) -> void:
	# The stem opens into a fork under the crown. Stubs and roots follow
	# the same tilt as the load-bearing limb, even on bare winter bark.
	var tilt: int=[-1,1,-2,2][index]
	for side: int in [-1,1]:
		var ex:=17+8*side+tilt
		line(16,31,ex,21,LINE,3)
		line(17,30,ex+1,21,CLAY if side<0 else WOOD)
		line(16,35,16+5*side,37,LINE,3)
		line(17,35,17+5*side,37,OAK if side<0 else WOOD)
	line(15,33,15+tilt,22,LINE,6)
	line(16,33,16+tilt,23,WOOD,4)
	r(16,31,1,6,OAK)
	r(17,34,1,4,CLAY)
	r(18,30,1,5,BARK)
	r(19,33,1,3,CLAY)
	r(15,37,6,3,LINE)
	r(16,37,2,2,WOOD)
	r(15,38,2,1,OAK)
	line(10,38,8,36,_tones[1])
	r(9,38,5,1,_tones[1])
	r(11,37,2,1,_tones[4])
	r(21,39,5,1,_tones[0])
	r(23,38,3,1,_tones[3])

func _leaves(x: int, y: int, rx: int, ry: int, i: int) -> void:
	var n:=salt+13*i
	var level:=clampi(4-y/7+int(i>=5),1,4)
	oval(x,y,rx,ry,_tones[0])
	oval(x-1,y-1,rx-1,ry-1,_tones[level])
	oval(x-1,y-ry/3,rx-2,ry/2,_tones[level+1])
	for j: int in 24:
		var noise:=C._hash(i,j,n)
		var dx:=noise%(rx*2-2)-rx+1
		var dy:=(noise/113)%(ry*2-2)-ry+1
		if dx*dx*ry*ry+dy*dy*rx*rx>rx*rx*ry*ry: continue
		var k:=clampi(level+(noise/47)%3-1-dy/2-dx/4,1,5)
		var xx:=x+dx
		var yy:=y+dy
		r(xx-1,yy,3,1,_tones[k])
		r(xx-1,yy-1,2,1,_tones[k+1])
		if j%3==0: dot(xx+1,yy+1,_tones[k-1])
	# A few distinct leaf tips break the circular silhouette.
	for j: int in 3:
		var xx:=x-rx/2+3*j
		var yy:=y-ry+(j+i)%2
		r(xx,yy,3,1,_tones[5] if season!=3 else _tones[6])
		dot(xx+1,yy-1,_tones[6])
		dot(xx-1,yy+1,_tones[4])

func _fruit(x: int, y: int) -> void:
	r(x-2,y-2,5,6,WINE)
	r(x-3,y-1,7,4,LINE)
	r(x-2,y-1,5,4,VERMILION)
	r(x-1,y+2,3,1,RUST)
	r(x-2,y-1,3,3,EMBER)
	r(x-1,y-1,3,1,TANGERINE)
	dot(x-1,y,WHITE)
	r(x,y-4,1,3,LINE)
	r(x+1,y-4,3,1,LEAF)
	r(x+2,y-5,2,1,TIP)
	dot(x+1,y-3,SPRIG)

func _vessel(full: bool) -> void:
	# A copper rim, angled tap and a visible level give three different
	# silhouettes and values: removed, collecting overnight, ready.
	r(19,29,6,3,LINE)
	r(19,29,5,1,SHELL)
	r(20,30,4,1,SLATE)
	r(24,30,2,3,LINE)
	dot(24,30,FOG)
	r(22,32,8,6,LINE)
	r(23,37,6,2,LINE)
	r(21,32,10,2,LINE)
	r(23,34,6,3,WOOD)
	r(24,37,4,1,CLAY)
	r(23,34,2,3,HONEY)
	r(26,35,2,2,CLAY)
	r(22,33,8,1,STRAW)
	r(24,34,1,2,LIME)
	if full:
		r(23,32,6,1,EMBER)
		r(23,31,5,2,STRAW)
		r(23,31,4,1,LIME)
		dot(22,32,GOLD)
		dot(27,32,TANGERINE)
		dot(27,33,BUTTER)
		r(27,34,1,2,GOLD)
	else:
		r(23,32,6,1,INK)
		dot(24,32,FOG)
