extends "res://VillageKit.gd"
## Mature trees use the same half-unit grid as their hit masks. The sap
## bowl and fruit are ink, too. Only the little animated glints are not.
const CLUMPS := [
	[[18,20,12,8],[25,15,9,7],[8,17,7,8],[11,9,8,6],[20,8,9,7],[27,16,6,5],[13,18,9,6],[21,20,6,5]],
	[[19,19,10,8],[9,19,8,7],[27,18,8,7],[23,11,9,7],[12,10,7,7],[17,6,6,5],[15,18,9,8],[26,20,5,4]],
	[[18,19,11,7],[25,16,7,7],[10,18,9,8],[25,10,6,5],[10,10,6,6],[15,8,7,6],[18,14,8,7],[16,21,9,5]],
	[[18,19,9,8],[9,18,7,7],[26,19,8,7],[14,12,7,6],[25,11,8,6],[21,7,6,6],[18,20,9,7],[9,16,6,5]]
]
# Spring candle tips, cool summer needles, deep autumn green. Under snow
# the shared winter ramp already provides the frosty highlights.
const PINE_RAMPS := [
	["193e46","225657","2c7163","4a946a","7eb860","bdd968","f4f19c"],
	["153749","194c50","1f6561","298169","57a270","8fca71","c5e99d"],
	["243b46","2c514e","426b51","62845a","8eaa50","bec35f","efda80"]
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
	_palette(index)
	_boughs(index)
	if index==2:
		_needles(18,1,15,26)
	else:
		var i:=0
		for a: Array in CLUMPS[index]:
			_leaves(a[0],a[1],a[2],a[3],i)
			i+=1
	if fruit:
		if index==2:
			for cluster: Vector2i in [Vector2i(12,15),Vector2i(23,10),Vector2i(21,21)]:
				_cone(cluster.x,cluster.y)
		else:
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

func _cone(x: int, y: int) -> void:
	# Amber clusters hang within the pine. Their position follows
	# the tier below each bough. Core still controls fruit readiness.
	r(x,y-2,1,3,WOOD)
	r(x-2,y,5,4,LINE)
	r(x-1,y+3,3,3,BARK)
	r(x-1,y,3,4,RUST)
	r(x-1,y+3,2,2,EMBER)
	r(x-2,y,3,1,GOLD)
	r(x,y+1,2,1,TANGERINE)
	r(x-1,y+2,2,1,STRAW)
	dot(x-1,y,WHITE)
	dot(x,y+4,STRAW)
	r(x+1,y-2,3,1,_tones[4])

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

# The three young growth stages have different stems, stakes, buds and
# root flares. Paint on the same canvas the crown hit test looks up.
func young(quarter: int, stage: int, tree_index: int) -> Texture2D:
	if stage<0 or stage>2: return null
	var index:=posmod(tree_index,4)
	season=clampi(quarter,0,3)
	var key:=1000+season*16+stage*4+index
	if _cache.has(key): return _cache[key]
	_palette(index)
	canvas([10,16,24][stage],[10,16,26][stage],index*43)
	var x := w/2
	var y := h-1
	var turn := 1 if index%2 else -1
	oval(x,y-1,x-1,1,WOOD)
	r(2,y-1,w-5,1,OAK if season!=3 else HAZE)
	r(x-3,y-2,3,1,TAN if season!=3 else IVORY)
	if stage==0:
		r(x-1,3,2,6,BARK)
		r(x-1,4,1,4,CLAY)
		if index==2:
			_shoot(x,1,2)
		else:
			_bud(x,5,turn,3)
			_bud(x,3,-turn,4)
			dot(x,1,_tones[6])
	elif stage==1:
		var stake := x-4*turn
		r(stake,5,2,10,WOOD)
		r(stake,5,1,9,HONEY)
		line(x-1,y-2,x+turn-1,3,LINE,2)
		line(x-1,y-2,x+turn-1,4,OAK)
		line(stake,9,x,10,STRAW)
		r(x-1,10,3,1,CLAY)
		if index==2:
			_shoot(x+turn,1,3)
		else:
			_bud(x,8,turn,3)
			_bud(x,7,-turn,2)
			_bud(x+turn,4,turn,4)
			_bud(x+turn,3,-turn,5)
	else:
		line(x-2,y-4,x+turn-2,8,LINE,4)
		line(x-1,y-3,x+turn-1,9,WOOD,2)
		r(x-1,17,1,6,TAN)
		for side: int in [-1,1]:
			line(x-1,y-3,x+side*4,y-2,BARK,2)
			line(x,18,x+side*7,10,LINE,2)
			line(x,17,x+side*7,10,CLAY)
		if index==2:
			_needles(x,1,9,16)
		else:
			for tuft: Array in [[6,12,5,4],[16,12,6,4],[8,7,6,5],[17,8,4,4],[12,5,5,4],[12,12,5,4]]:
				var cx: int=tuft[0]+turn
				var cy: int=tuft[1]+index%2
				var v:=clampi(4-cy/4,1,3)
				oval(cx,cy,tuft[2],tuft[3],_tones[0])
				oval(cx-1,cy,tuft[2]-1,tuft[3]-1,_tones[v])
				oval(cx-1,cy-2,3,2,_tones[v+1])
				_bud(cx,cy-1,-1,v+1)
				_bud(cx,cy,1,v)
		r(5,y-2,2,2,_tones[1])
		r(4,y-3,2,1,_tones[4])
		r(17,y-2,4,2,_tones[1])
		dot(19,y-3,_tones[5])
	var tex:=ImageTexture.create_from_image(img)
	_cache[key]=tex
	return tex

func _shoot(x: int, tip: int, whorls: int) -> void:
	r(x-1,tip,2,whorls*2+1,_tones[0])
	for row: int in whorls:
		var y := tip+row*2+1
		for side: int in [-1,1]:
			var end := x+side*(2+row)
			line(x,y,end,y+1,_tones[0],2)
			line(x,y,end,y+1,_tones[4-row])
			dot(end,y,_tones[6] if season==3 else _tones[5-row])
	r(x-1,tip,2,2,_tones[5])
	dot(x-1,tip,_tones[6])

func _bud(x: int, y: int, side: int, level: int) -> void:
	for j: int in 4:
		var xx:=x+(j+1)*side
		var yy:=y-j/2
		r(xx,yy-1,1,2 if j==3 else 3,_tones[0])
		dot(xx,yy-1,_tones[mini(level+1,6)])
		dot(xx,yy,_tones[level])
	dot(x+3*side,y-3,_tones[mini(level+2,6)])

func _palette(index: int) -> void:
	_tones.clear()
	var ramp: Array=C.FOLIAGE[season]
	if season==2 and index==0: ramp=C.MAPLE
	if season==2 and index==1: ramp=C.OCHRE
	if index==2 and season!=3: ramp=PINE_RAMPS[season]
	for i: int in ramp.size():
		var tone := Color(ramp[i])
		if index==1 and season!=2:
			tone=tone.lerp(Color(C.SPRAY[i]),.32 if season!=3 else .08)
		if index==3:
			tone=tone.lerp(Color(C.OCHRE[i]),.17 if season<2 else .09)
		_tones.append(tone)

func _needles(cx: int, top: int, radius: int, height: int) -> void:
	# Three spreading tiers with tips curling back towards the light.
	for j: int in [2,1,0]:
		var half:=radius-radius*(2-j)/5
		var start:=top+j*height/4
		var rise:=height/2
		for dx: int in range(-half,half+1):
			var n:=C._hash(dx,j,salt)
			var u:=absf(float(dx)/half)
			var x:=cx+dx+(j-1)
			var y:=start+roundi(pow(u,1.2)*rise*.73)+n%2
			var b:=start+rise-roundi(2*u)+int(dx%4==0)
			var light:=clampi(4-j+int(dx<0)+int((n/7)%3==0),2,5)
			r(x,y,1,b-y+1,_tones[0])
			r(x,y,1,b-y-1,_tones[light-2])
			r(x,y,1,mini(2+n%3,b-y+1),_tones[light])
			if dx%3: dot(x,y-1,_tones[light+1])
			if season==3 and n%4!=0: r(x,y-1,1,2,_tones[6])
			if j==2 and n%5==1: r(x,b-1,1,2,_tones[2])
			if b-y>4: dot(x,b-2,_tones[light-1])
	r(cx-1,top,1,4,_tones[5])
	r(cx-2,top+2,2,1,_tones[6])
