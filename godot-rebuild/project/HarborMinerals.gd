extends "res://HarborInk.gd"
## The village calls the geodes by their silhouettes, bands, inclusions,
## hollows and familiar shapes. Keep that same feature in the small sprite.
const AIR_GAP := Color(0,0,0,0)
const JADE := [NAVY,DEEP,TEAL,SEA,MINT,TINT,WHITE]
const BERYL := [DEEP,ROOT,LEAF,GREEN,SPRIG,TIP,LIME]
const IRON := [INK,COAL,STONE,SLATE,FOG,HAZE,IVORY]
const AMBER := [BARK,RUST,CLAY,EMBER,STRAW,GOLD,LIME]
const PLUMS := [INK,COAL,PLUM,IRIS,Color("738fe0"),Color("cbdfea"),WHITE]
const ROSE := [WINE,RUST,VERMILION,PINK,BLUSH,SAND,WHITE]
const RUBY := [INK,WINE,RUST,RED,EMBER,BLUSH,WHITE]
const ICE := [NAVY,TEAL,BLUE,AIR,FOAM,TINT,WHITE]
const SUNSET := [INK,PLUM,WINE,RED,EMBER,GOLD,LIME]
const CHALK := [STONE,GREY,SILL,SHELL,SAND,IVORY,WHITE]

func picture(n: int) -> Texture2D:
	var image:=illustration(n)
	return ImageTexture.create_from_image(image) if image else null

func illustration(n: int) -> Image:
	if n<0 or n>=53: return null
	canvas(24,24,n)
	match n/8:
		0: _facets(n)
		1: _bands(n-8)
		2: _garden(n-16)
		3: _inclusions(n-24)
		4: _hollows(n-32)
		5: _shore(n-40)
		6: _light(n-48)
	return outlined()

# Faceted pebble, with a clipped underside, a shoulder and a mineral face.
func _pebble(x:int,y:int,rx:int,ry:int,c:Array) -> void:
	for j:int in range(-ry,ry+1):
		var left:=x-rx+maxi(0,absi(j)-ry/2)
		var right:=x+rx-maxi(0,absi(j-1)-ry/2)
		if j<1: left+=maxi(0,1-j-ry*2/3)
		if j==ry:left+=2
		r(left,y+j,right-left+1,1,c[1])
		if j==ry: continue
		r(left,y+j,right-left,1,c[2])
		if j>=ry-2: continue
		var limit:=right-maxi(2,j+2)
		r(left,y+j,limit-left+1,1,c[3])
		if j>2: continue
		r(left,y+j,clampi(1-j/2,1,4),1,c[4])
		if j==-ry: r(left,y+j,right-left-1,1,c[5])
		if j==-ry+1: r(left,y+j,4,1,c[5])
	r(x-rx+2,y-ry/2+1,3,1,c[5])
	dot(x-rx+2,y-ry/2+1,c[6])

func _spire(cx:int,base:int,height:int,radius:int,c:Array,lean:=0) -> void:
	var crown:=mini(radius+1,height/2)
	for j:int in height:
		var x:=cx+roundi(lean*(1.-float(j)/height))
		var y:=base-height+j+1
		var u:=mini(radius,j)
		if j==height-1:u=maxi(1,u-1)
		r(x-u,y,2*u+1,1,c[1])
		r(x-u,y,2*u,1,c[2])
		r(x-u,y,u+1,1,c[4 if j<crown else 3])
		if j<height-1 and u>=1:
			dot(x-u,y,c[5 if j<crown else 4])
			if u>1:dot(x-1,y,c[5 if j<height/2 else 4])
			if j<crown: dot(x+1,y,c[3])
		if j<=1:dot(x,y,c[6])
	if radius>2: line(cx+lean-radius+1,base-height+crown+1,cx+lean,base-height+crown+3,c[5])

func _gem(x:int,y:int,rad:int,c:Array) -> void:
	oval(x,y,rad,rad,c[1])
	oval(x,y-1,rad,rad-1,c[2])
	oval(x-1,y-1,rad-1,rad-1,c[3])
	oval(x-1,y-2,maxi(0,rad-2),maxi(0,rad-2),c[4])
	r(x-rad+maxi(1,rad/3),y-rad+maxi(1,rad/3),mini(rad,2),1,c[6])
	dot(x+rad-1,y,c[4])

func _facets(n:int) -> void:
	match n:
		0: # mint point with young crystals
			_spire(12,19,18,5,JADE,1)
			_spire(8,20,10,3,JADE,-3)
			_spire(16,20,7,3,JADE,2)
			spark(11,7)
		1:
			_spire(10,19,16,5,AMBER,-3)
			_spire(14,20,16,4,AMBER,2)
			line(12,9,11,17,LIME)
			r(8,15,3,1,STRAW)
		2:
			_spire(10,19,14,2,ICE,-5)
			_spire(12,21,19,3,OCEAN)
			_spire(16,19,12,2,ICE,3)
			line(15,16,18,10,TINT)
			dot(10,9,WHITE)
		3: # sunset cube
			for k:int in 16:
				var y:=3+absi(7-k)/2
				r(4+k,y,1,20-y-absi(7-k)/2,RED if k<=7 else WINE)
				r(4+k,y,1,7-absi(7-k),TANGERINE if k<11 else EMBER)
				dot(4+k,y,STRAW)
			r(4,7,1,9,BLUSH)
			line(4,6,11,10,LIME)
			r(11,10,1,10,EMBER)
			r(6,10,1,5,EMBER)
			spark(6,7,STRAW)
		4:
			_spire(14,20,14,3,PLUMS,5)
			_spire(9,19,18,4,PLUMS,5)
			_spire(6,18,11,2,PLUMS,1)
			_spire(10,20,6,3,PLUMS,1)
			dot(13,6,WHITE)
		5: # overlapping silver flakes
			for y:int in [16,12,8]:
				for x:int in [8,15]:
					var p:=x+int(y==12)
					oval(p,y,5,4,STONE)
					oval(p,y-1,5,3,FOG)
					oval(p,y-2,4,2,HAZE)
					line(p-3,y-1,p,y-4,IVORY)
					r(p,y,4,1,SLATE)
			spark(12,6,WHITE)
		6:
			for k:int in 17:
				var a:=k/2
				r(11-a,3+k,2*a+2,1,LEAF)
				r(11-a,3+k,a+1,1,SPRIG)
				line(11-a,3+k,12-a,3+k,TIP)
			line(12,4,14,16,GREEN)
			line(11,4,11,16,LIME)
			line(3,19,11,16,STRAW)
			line(11,16,20,19,ROOT)
			r(16,13,2,1,DEEP)
		7:
			for y:int in [17,13,9,5]:
				var radius:=y/3+2
				r(12-radius,y-1,radius*2+1,5,BARK)
				r(12-radius,y-2,radius*2,5,OAK)
				r(12-radius,y-2,radius+1,4,HONEY)
				r(12-radius,y-2,radius*2,1,GOLD)
				r(13-radius,y-1,2,1,LIME)
			spark(15,4,GOLD)

func _bands(n:int) -> void:
	match n:
		0:
			_pebble(12,12,9,7,OCEAN)
			for x:int in 16:
				var y:=roundi(2.*cos(float(x)*.55))
				r(4+x,10+y,1,2,TINT)
				dot(4+x,12+y,AIR)
				if x<12: r(4+x,14+y,1,2,FOAM)
			dot(10,7,WHITE)
		1:
			_pebble(11,12,9,7,ROSE)
			for y:int in [9,12,15]:
				r(3,y,15,1,BLUSH)
				r(5,y+1,15,1,IVORY)
			oval(20,10,2,2,AIR_GAP)
			dot(17,10,WINE)
		2:
			_pebble(12,12,8,8,IRON)
			for x:int in [9,13,17,20]:
				line(x,7+int(x==20),x-5,15,SEA,2)
				line(x,7+int(x==20),x-5,15,MINT)
		3:
			_gem(12,12,9,CHALK)
			oval(12,12,9,3,COAL)
			oval(12,11,9,2,STONE)
			oval(11,10,8,2,SHELL)
			r(15,12,5,1,NAVY)
			line(14,13,18,16,STONE)
			r(7,9,2,1,WHITE)
		4:
			for i:int in 5:
				var k:=i*3
				var x:=3+i%2*2
				r(x,5+k,16,4,BARK)
				r(x,5+k,14,3,CLAY)
				r(x,5+k,12,1,GOLD)
				r(x+1,6+k,2,1,STRAW)
				dot(x+1,5+k,LIME)
		5:
			_pebble(11,12,9,7,ICE)
			for x:int in [5,9,13]:
				line(x,7,x,11,DEEP,2)
				line(x,11,x+3,15,NAVY,2)
				dot(x,11,TINT)
			r(16,8,2,1,WHITE)
		6:
			for k:int in 19:
				var a:=mini(k,18-k)*2/3
				r(3+k,12-a,1,2*a+1,STONE)
				r(3+k,12-a,1,a+1,FOG)
				dot(3+k,12-a,HAZE)
				r(3+k,11,1,2,WHITE)
				if a>=3:dot(3+k,14,TINT)
			spark(7,10,TINT)
		7:
			_pebble(12,12,9,8,IRON)
			for x:int in range(-8,9):
				var arc:=roundi(4.*(1.-(x*x)/64.))
				r(x+12,8+arc,1,2,FOAM)
				r(x+12,10+arc,1,2,GOLD)
				r(x+12,12+arc,1,2,VERMILION)
				dot(x+12,14+arc,WINE)

func _garden(n:int) -> void:
	match n:
		0: # fern-like fir
			r(11,4,2,16,ROOT)
			for j:int in 5:
				var y:=8+3*j
				for dir:int in [-1,1]:
					var x:=12+dir*(j+3)
					line(11,y,x,y-5,ROOT,2)
					line(11,y-1,x,y-5,LEAF,2)
					line(11,y-1,x,y-6,SPRIG)
					dot(x,y-5,TIP)
			_pebble(12,19,6,2,JADE)
		1:
			for xy:Vector2i in [Vector2i(12,6),Vector2i(6,10),Vector2i(17,10),Vector2i(8,16),Vector2i(15,16)]:
				_gem(xy.x,xy.y,4,ROSE)
			_gem(12,12,5,ROSE)
			oval(12,11,2,2,WINE)
			oval(11,10,2,1,RED)
			dot(11,10,BUTTER)
		2: # lotus
			_spire(12,16,13,4,JADE)
			for dir:int in [-1,1]:
				_spire(12+dir,18,12,3,JADE,dir*6)
				_spire(12+dir*3,20,9,3,JADE,dir*3)
			_gem(12,14,3,ICE)
			r(10,12,3,2,WHITE)
		3:
			line(11,19,9,6,WINE,3)
			line(11,19,9,6,VERMILION,2)
			for pt:Vector2i in [Vector2i(4,9),Vector2i(14,4),Vector2i(18,10),Vector2i(5,14)]:
				var y:=mini(18,pt.y+7)
				line(11,y,pt.x,pt.y+3,RED,3)
				line(pt.x,pt.y+3,pt.x,pt.y,EMBER,2)
				r(pt.x,pt.y,2,2,WHITE)
			r(9,4,2,4,BLUSH)
			r(8,19,8,2,WINE)
		4:
			_gem(11,18,3,PLUMS)
			for x:int in [8,15]:_gem(x,13,4,PLUMS)
			for x:int in [6,17]:_gem(x,8,4,PLUMS)
			_gem(11,6,4,PLUMS)
			_gem(12,11,3,PLUMS)
			spark(7,9,BLUSH)
		5:
			line(16,19,12,6,OAK,2)
			line(13,7,7,7,STRAW,2)
			line(8,7,3,13,HONEY)
			for i:int in 4:
				var x:=6+3*i
				var y:=5+absi(2-i)*2
				line(x,y+1,x-2,y+5,OAK,2)
				line(x,y+1,x-2,y+4,GOLD,1)
				line(x,y,x+1,y-3,HONEY,2)
				dot(x+1,y-3,LIME)
			line(16,18,19,10,STRAW,2)
			line(16,18,20,11,BUTTER)
		6:
			_pebble(12,11,8,9,IRON)
			oval(12,12,7,7,COAL)
			line(13,16,9,9,SEA,2)
			oval(12,9,4,3,MINT)
			oval(13,9,3,2,DEEP)
			pip(13,9,SEA,TIP)
			line(12,14,8,13,SPRIG)
			line(13,15,16,13,TIP)
			dot(14,16,MINT)
		7:
			for i:int in 20:
				var dir:=Vector2.from_angle(TAU*i/20.)
				var tip:=Vector2i((dir*(8.+i%2)).round())
				line(12,12,12+tip.x,12+tip.y,SHELL if i%2 else WHITE,1)
			_gem(12,12,4,AMBER)
			spark(10,11,GOLD)

func _inclusions(n:int) -> void:
	match n:
		0:
			_gem(12,12,9,AMBER)
			for i:int in 8:
				var a:=mini(i/2,3)
				r(12-a,7+i,a*2+1,1,OAK)
			oval(12,14,3,3,CLAY)
			oval(12,13,2,3,GOLD)
			r(11,11,1,3,WHITE)
		1:
			_pebble(12,12,9,8,OCEAN)
			oval(12,12,7,6,DEEP)
			for v:Vector2i in [Vector2i(5,11),Vector2i(9,8),Vector2i(11,15),Vector2i(17,9),Vector2i(18,14)]:dot(v.x,v.y,IVORY)
			spark(8,13,TINT)
			spark(14,10,GOLD)
		2:
			_spire(12,19,17,7,ICE,-1)
			line(11,17,13,13,EMBER,2)
			line(13,13,11,9,STRAW,2)
			oval(11,9,2,3,TANGERINE)
			r(10,8,2,3,WHITE)
		3:
			_pebble(12,13,9,7,ICE)
			r(5,14,14,1,TINT)
			r(10,16,6,1,FOAM)
			r(7,11,10,2,WOOD)
			r(8,12,8,2,BARK)
			r(6,10,2,2,OAK)
			r(16,10,2,2,OAK)
			r(11,8,1,3,BARK)
			for k:int in 4:r(11,7+k,k+1,1,WHITE)
		4:
			_pebble(12,12,7,9,ICE)
			for dir:int in [-1,1]:
				for y:int in [7,10,13,16]:
					var x:=12+dir*5
					line(x,y,12+2*dir,y+1,WHITE)
					line(x,y,x,y+3,TINT)
					dot(x-dir,y-1,TINT)
		5:
			_pebble(12,12,9,7,IRON)
			oval(11,11,4,3,HAZE)
			oval(13,12,3,3,IVORY)
			r(7,11,10,3,TINT)
			r(10,10,4,2,WHITE)
			spark(15,13,WHITE)
		6:
			_gem(12,12,9,JADE)
			oval(12,12,7,7,ROOT)
			for x:int in [7,11,15]:
				line(x,7,x+2,11,GOLD)
				line(x+2,11,x,16,BUTTER)
				dot(x+1,10,WHITE)
		7:
			for y:int in 15:
				var a:=mini(8,4+mini(y,14-y))
				r(12-a,5+y,2*a+1,1,SUNSET[6-y*6/15])
			line(5,8,5,13,BLUSH)
			line(6,7,9,5,WHITE)
			r(10,9,8,1,STRAW)
			r(8,14,6,1,PINK)
			dot(19,13,WHITE)

func _hollows(n:int) -> void:
	match n:
		0:
			_pebble(12,12,9,8,IRON)
			oval(12,12,7,5,BLUE)
			oval(12,12,5,4,AIR)
			oval(12,12,3,4,DEEP)
			oval(12,12,2,3,NAVY)
			for x:int in [8,11,14,17]:r(x,14+x%2,1,2,TINT)
			spark(9,9,MINT)
		1:
			_pebble(11,12,9,8,IRON)
			oval(11,12,7,6,PLUMS[1])
			for i:int in 4:
				var len_y:=6+i%3*2
				var x:=5+i*3
				r(x,7,3,len_y-2,IRIS)
				r(x,7,1,len_y-3,PLUMS[4])
				r(x+1,7,1,len_y,PLUMS[5])
				dot(x+1,6+len_y,WHITE)
		2:
			_pebble(12,15,9,5,IRON)
			oval(12,14,7,3,WOOD)
			_gem(9,14,3,AMBER)
			_gem(15,13,2,AMBER)
			_gem(13,8,3,AMBER)
			_gem(8,5,2,AMBER)
			spark(18,6,LIME)
		3:
			_gem(12,12,9,IRON)
			oval(12,12,7,7,COAL)
			oval(11,12,6,7,SHELL)
			oval(14,10,6,6,NAVY)
			oval(17,8,5,5,AIR_GAP)
			for i:int in [0,1,2,3]:
				line(6+i*2,13+i,7+i*2,15+i,WHITE)
		4:
			oval(12,14,9,6,DEEP)
			r(5,14,14,5,TEAL)
			oval(12,11,9,5,SHELL)
			oval(12,11,8,4,WHITE)
			oval(12,11,7,3,ROOT)
			oval(12,12,6,2,SEA)
			r(8,11,5,1,MINT)
			r(9,13,4,1,FOAM)
			dot(15,12,LIME)
		5:
			_gem(12,12,9,CHALK)
			oval(12,12,7,7,WINE)
			for xy:Vector2i in [Vector2i(9,9),Vector2i(15,9),Vector2i(8,14),Vector2i(15,15),Vector2i(12,12),Vector2i(11,17)]:
				_gem(xy.x,xy.y,2,RUBY)
		6:
			_pebble(12,12,9,7,IRON)
			oval(8,11,5,5,COAL)
			oval(8,11,4,4,ICE[3])
			oval(8,10,3,3,TEAL)
			oval(16,13,4,5,DEEP)
			oval(16,13,3,4,SEA)
			oval(16,12,2,3,ROOT)
			r(6,13,3,1,TINT)
			r(15,15,3,1,MINT)
		7:
			_pebble(12,15,9,5,IRON)
			oval(12,15,8,3,NAVY)
			_spire(9,16,13,5,ICE,1)
			_spire(15,17,10,4,ICE,1)
			for i:int in 4:
				r(10-i,4+i,1+2*i,1,WHITE)
				r(16-i,8+i,1+2*i,1,IVORY)
			r(7,16,9,1,TEAL)

func _shore(n:int) -> void:
	match n:
		0:
			_gem(12,12,9,AMBER)
			for i:int in range(106):
				var t:=float(i)*.115
				var xy:=Vector2i((Vector2.from_angle(t)*(.45+.065*i)).round())
				dot(12+xy.x,12+xy.y+1,BARK)
				dot(12+xy.x,12+xy.y,LIME)
		1:
			oval(11,14,9,4,NAVY)
			oval(11,12,9,5,DEEP)
			oval(10,11,7,4,TEAL)
			r(6,8,6,1,BLUE)
			r(10,7,3,2,WHITE)
			r(4,15,9,1,AIR)
			r(7,17,8,1,FOAM)
			dot(18,12,AIR)
		2:
			oval(12,10,9,6,HONEY)
			for k:int in range(10):
				r(3+k,10+k,19-k*2,1,BUTTER)
			r(8,17,9,3,OAK)
			for x:int in [4,7,10,14,17,20]:
				var y:=4+absi(12-x)/3
				line(12,18,x,y,STRAW)
				line(12,17,x,y,IVORY)
				dot(x,y,WHITE)
			r(10,18,5,1,GOLD)
		3:
			_spire(12,18,16,4,PLUMS,-5)
			_spire(12,18,16,4,PLUMS,5)
			r(10,16,5,4,PLUMS[2])
			r(10,16,2,4,IRIS)
			dot(11,16,IVORY)
		4:
			_pebble(12,12,8,9,AMBER)
			oval(11,12,6,7,WOOD)
			r(8,7,6,3,STRAW)
			r(11,6,4,7,GOLD)
			dot(12,8,BARK)
			line(12,11,9,14,STRAW,2)
			oval(12,15,3,2,BUTTER)
			oval(13,15,2,1,BARK)
			dot(13,15,GOLD)
		5:
			_spire(12,16,13,5,RUBY)
			oval(12,15,7,5,TEAL)
			oval(11,15,6,4,BLUE)
			r(6,11,12,3,SHELL)
			r(6,11,8,2,WHITE)
			r(9,15,3,1,FOAM)
			spark(11,6,GOLD)
		6:
			_pebble(12,13,9,7,IRON)
			oval(12,15,6,6,COAL)
			oval(12,15,4,5,AIR_GAP)
			r(8,15,9,8,AIR_GAP)
			r(7,15,1,4,NAVY)
			line(15,8,19,14,HAZE)
			r(4,16,2,2,SEA)
			dot(20,17,SEA)
		7:
			_pebble(12,18,8,3,IRON)
			for k:int in 12:
				var wide:=2+k/4
				r(12-wide,7+k,2*wide+1,1,SILL)
				r(12-wide,7+k,wide+1,1,IVORY)
			r(9,7,7,1,RED)
			r(11,11,2,3,STONE)
			_gem(12,5,3,AMBER)

func _light(n:int) -> void:
	match n:
		0:
			_spire(11,20,17,6,OCEAN,1)
			_spire(17,20,8,3,ICE,1)
			spark(13,5,FOAM)
			r(13,2,1,7,LIME)
			r(10,5,7,1,WHITE)
			dot(16,9,TINT)
		1:
			_gem(12,12,9,AMBER)
			oval(12,11,7,7,STRAW)
			oval(11,10,6,6,GOLD)
			r(7,7,3,2,LIME)
			r(9,6,3,2,WHITE)
			r(13,17,3,1,BUTTER)
		2:
			_pebble(12,12,9,8,PLUMS)
			line(5,16,16,8,WINE,2)
			line(6,16,9,9,PLUM)
			r(13,11,5,1,BLUSH)
			for pt:Vector2i in [Vector2i(8,9),Vector2i(15,8),Vector2i(17,12),Vector2i(10,14)]:
				oval(pt.x,pt.y,2,1,PINK)
				oval(pt.x,pt.y,1,2,BLUSH)
				dot(pt.x,pt.y,WHITE)
		3:
			_pebble(11,12,9,8,JADE)
			oval(12,12,7,7,DEEP)
			for y:int in [12,15,17]:
				r(6+(y%2),y,12-y%4,1,TEAL)
				r(10+y%2,y,3,1,HONEY if y==17 else GOLD)
			r(8,8,8,4,RUST)
			r(9,7,6,4,EMBER)
			r(10,6,4,4,GOLD)
			r(11,7,2,3,LIME)
			r(6,12,2,1,MINT)
		4:
			_pebble(12,12,9,8,IRON)
			r(5,5,14,14,COAL)
			r(6,6,12,12,HONEY)
			r(7,6,9,11,GOLD)
			r(7,7,3,8,BUTTER)
			r(11,5,2,14,WOOD)
			r(5,11,14,2,WOOD)
			spark(8,8,LIME)
			dot(14,15,WHITE)
