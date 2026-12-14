extends "res://HarborInk.gd"
## Recipe order is the saved order. The first twelve are the family pages,
## then the ten ingredients recur once per row in Dishbook.hpp. The pickle
## crock and warmed wine keep their established icon keys.

func picture(index: int) -> Texture2D:
	if index < 0 or index >= 92: return null
	canvas(24,24,index)
	if index < 12:
		_album(index)
	else:
		var row := (index-12)/10
		match (index-12)%10:
			0: _clams(row)
			1: _eggs(row)
			2: _fish(row)
			3: _leaves(row)
			4: _crabs(row)
			5: _milk(row)
			6: _fruit(row)
			7: _kelp(row)
			8: _roe(row)
			9: _taro(row)
	return cutout()

# The near edge stays visible below the food even at the ten-pixel hand scale.
func _plate(rim: Color = BLUE, middle: Color = IVORY) -> void:
	oval(12,15,10,5,NAVY)
	oval(12,14,10,5,rim)
	oval(12,13,10,5,WHITE)
	oval(12,13,8,4,rim)
	oval(12,13,7,3,middle)
	r(8,18,6,1,TINT)

func _cup(soup: Color, body: Color = BLUE, trim: Color = TINT) -> void:
	r(8,18,9,3,NAVY)
	r(9,19,6,1,trim)
	oval(12,13,8,6,body)
	oval(12,12,8,6,trim)
	r(5,12,15,3,body)
	r(6,14,2,2,WHITE)
	r(15,16,3,1,body)
	oval(12,11,9,4,NAVY)
	oval(12,10,9,4,WHITE)
	oval(12,10,7,3,soup)
	r(7,9,4,1,WHITE)
	dot(16,11,WHITE)

func _pot(soup: Color, clay: Color = CLAY) -> void:
	oval(12,14,8,7,LINE)
	oval(12,13,8,6,clay)
	r(2,12,20,3,BARK)
	r(2,12,4,1,LIGHT)
	r(18,12,4,1,LIGHT)
	r(6,15,2,2,STRAW)
	oval(12,10,8,4,BARK)
	oval(12,9,8,4,HONEY)
	oval(12,9,7,3,soup)

func _steam(x: int = 9, y: int = 2) -> void:
	r(x,y+2,1,2,TINT)
	r(x+1,y,1,3,WHITE)
	r(x+5,y+3,1,2,WHITE)
	dot(x+4,y+2,FOAM)

func _sprout(x: int, y: int) -> void:
	line(x-3,y-3,x,y,ROOT,2)
	line(x+3,y-3,x,y,LEAF,2)
	r(x-3,y-3,3,2,SPRIG)
	r(x+2,y-4,3,2,GREEN)
	dot(x+2,y-4,TIP)

func _egg(x: int, y: int, soft: bool = false) -> void:
	oval(x,y,4,4,BARK)
	oval(x,y-1,4,4,LIGHT if soft else IVORY)
	oval(x-1,y-2,3,3,BUTTER if soft else WHITE)
	oval(x,y,2,2,EMBER)
	oval(x,y-1,2,2,STRAW if soft else GOLD)
	dot(x-1,y-2,WHITE)

func _shell(x: int, y: int, fleck: bool = false) -> void:
	oval(x,y-2,4,4,PLUM if fleck else BARK)
	oval(x,y-2,3,3,PINK if fleck else LIGHT)
	line(x-1,y-5,x,y-2,WHITE)
	line(x+2,y-4,x+1,y-2,IRIS if fleck else CLAY)
	oval(x,y+1,4,2,COAL)
	oval(x,y,4,2,WHITE)
	oval(x,y,2,1,EMBER if fleck else HONEY)
	r(x-1,y-1,2,1,BUTTER)
	line(x-3,y-3,x-2,y-1,PLUM if fleck else BARK)
	dot(x+2,y-1,PLUM if fleck else BARK)

func _cluster(x: int, y: int, base: Color, light: Color, edge: Color = LINE) -> void:
	for d: Vector2i in [Vector2i(0,-2),Vector2i(-3,0),Vector2i(3,0),Vector2i(0,1)]:
		oval(x+d.x,y+d.y,2,2,edge)
		oval(x+d.x,y+d.y-1,2,2,base)
		r(x+d.x-1,y+d.y-2,2,1,light)

func _slice(x: int, y: int, top: Color, side: Color, shine: Color) -> void:
	r(x-4,y-3,9,6,LINE)
	r(x-3,y-4,7,8,LINE)
	r(x-3,y-2,7,5,side)
	r(x-3,y-3,7,4,top)
	r(x-2,y-3,3,1,shine)
	r(x-2,y+1,1,2,top)

func _roll(x: int, y: int, filling: Color, edge: Color = ROOT) -> void:
	oval(x,y+1,4,4,INK)
	r(x-4,y-2,9,4,edge)
	r(x-3,y,1,3,SEA if edge == ROOT else GOLD)
	oval(x,y-2,4,3,edge)
	oval(x,y-2,3,2,IVORY)
	oval(x,y-2,2,1,filling)
	dot(x-1,y-3,WHITE)

func _roe_heap(x: int, y: int) -> void:
	for v: Vector2i in [Vector2i(-4,-1),Vector2i(-1,-3),Vector2i(2,-3),Vector2i(4,0),
			Vector2i(1,0),Vector2i(-2,0),Vector2i(-3,2),Vector2i(0,2),Vector2i(3,2)]:
		pip(x+v.x,y+v.y,EMBER if v.y>=0 else TANGERINE,GOLD)

func _basket() -> void:
	oval(12,17,9,4,BARK)
	r(3,10,19,7,OAK)
	for x: int in range(4,21,4): r(x,13,2,5,STRAW)
	r(4,17,16,1,GOLD)
	oval(12,11,9,5,HONEY)
	oval(12,10,9,5,GOLD)
	oval(12,10,8,4,WOOD)

func _jar(pickles: bool) -> void:
	oval(12,13,9,8,ROOT if pickles else LINE)
	oval(12,12,8,8,LEAF if pickles else BARK)
	oval(11,11,7,7,SEA if pickles else CLAY)
	if pickles:
		for p: Vector2i in [Vector2i(14,11),Vector2i(8,12),Vector2i(12,16),Vector2i(17,14)]:
			oval(p.x,p.y,3,3,LEAF)
			oval(p.x,p.y-1,2,2,SPRIG)
			r(p.x-1,p.y-2,2,1,TIP)
		r(6,10,1,6,MINT)
		r(14,18,3,1,SEA)
	else:
		for i: int in range(-4,5):
			var half := 4-absi(i)
			r(12-half,13+i,2*half+1,1,BUTTER)
			if half>0: r(13-half,13+i,2*half-1,1,VERMILION)
		r(11,12,3,3,RUST)
		dot(12,13,GOLD)
		r(7,17,3,1,OAK)
	r(5,11,1,3,WHITE if pickles else GOLD)
	r(6,10,1,2,TINT if pickles else LIGHT)
	r(6,4,13,4,BARK)
	oval(12,4,6,2,IVORY)
	r(5,5,15,2,BUTTER if pickles else EMBER)
	r(5,7,15,1,WOOD)
	r(6,6,12,1,HONEY if pickles else RUST)
	r(8,3,6,1,WHITE)
	r(16,6,3,2,RED if pickles else GOLD)
	dot(17,7,LIME)

func _crab() -> void:
	for d: int in [-1,1]:
		var x := 11+d*7
		line(x,6,11+d*4,11,RUST,2)
		oval(x,6,2,2,RED)
		r(x-2,4,2,3,EMBER)
		r(x+1,3,2,3,TANGERINE)
		dot(x-1,4,GOLD)
		for i: int in range(3):
			line(11+d*5,10+i*2,x+d,9+i*3,RUST,2)
			line(11+d*5,10+i*2,x+d,9+i*3,TANGERINE)
	oval(11,12,6,4,RUST)
	oval(11,11,6,3,RED)
	oval(10,10,4,2,EMBER)
	r(7,10,3,1,GOLD)
	r(8,13,7,1,TANGERINE)
	for x: int in [8,14]:
		dot(x,8,WHITE)
		dot(x,7,INK)

func _fish_back(x: int, y: int, base: Color, light: Color) -> void:
	line(x+4,y,x+8,y-3,base,2)
	line(x+4,y,x+8,y+2,base,2)
	oval(x-1,y,7,3,LINE)
	oval(x-1,y-1,7,3,base)
	r(x-5,y-2,8,2,light)
	r(x-6,y-1,2,2,INK)
	dot(x-6,y-1,WHITE)
	for k: int in range(3): line(x-2+3*k,y-3,x-3+3*k,y-1,LINE)
	r(x-4,y+1,6,1,LIME)

func _album(index: int) -> void:
	match index:
		0,1:
			_plate(PLUM if index else TEAL)
			_shell(9,10,index==1)
			_shell(15,13,index==1)
			if index==1: _sprout(16,7)
		2:
			_plate()
			_crab()
		3:
			oval(12,18,9,3,TEAL)
			oval(12,17,9,2,IVORY)
			oval(17,12,4,4,TEAL)
			oval(17,12,3,3,WHITE)
			oval(17,12,2,2,TEAL)
			oval(11,13,6,5,BLUE)
			r(5,8,13,6,SEA)
			r(7,10,2,5,MINT)
			oval(11,8,6,3,IVORY)
			oval(11,8,5,2,LEAF)
			r(8,7,5,1,TIP)
			_steam()
		4:
			_pot(GOLD,RUST)
			_shell(10,10)
			_sprout(15,9)
			r(14,11,4,1,LIME)
			_steam(7,1)
		5:
			_pot(EMBER)
			_slice(14,7,WHITE,LIGHT,IVORY)
			_slice(9,10,IVORY,TAN,WHITE)
			pip(13,10,VERMILION,GOLD)
			_sprout(16,10)
		6,9:
			_jar(index==9)
		7:
			_plate()
			oval(12,12,7,4,HONEY)
			oval(11,11,7,4,IVORY)
			oval(14,9,4,4,WHITE)
			_egg(11,11)
		8:
			_cup(IVORY)
			_fish_back(11,9,BLUE,FOAM)
			_sprout(14,12)
		10:
			_plate(LEAF)
			_cluster(14,9,LEAF,SPRIG,ROOT)
			_cluster(9,12,STRAW,LIME,HONEY)
			_sprout(14,15)
		11:
			_cup(IVORY,RUST,EMBER)
			_roe_heap(11,9)
			_sprout(15,8)

func _clams(row: int) -> void:
	match row:
		0:
			_pot(LEAF)
			_shell(8,8)
			_shell(15,10)
		1:
			_plate(RUST,STRAW)
			_shell(14,9)
			_shell(9,13)
			r(7,12,5,1,GOLD)
		2:
			_cup(BUTTER,WOOD,GOLD)
			_shell(12,10)
			line(16,10,21,4,OAK,2)
			_steam(6)
		3:
			_cup(SEA,ROOT,SPRIG)
			_shell(9,10)
			_shell(15,9)
		4:
			_basket()
			_shell(9,9)
			_shell(15,11)
			_steam(9,1)
		5:
			for x: int in [6,13]:
				line(x-4,20,x+6,4,BARK,2)
				line(x-4,20,x+6,4,LIGHT)
				for y: int in [7,13]:
					var cx := x+3 if y == 7 else x
					oval(cx,y,3,3,RUST)
					oval(cx,y-1,3,2,HONEY)
					r(cx-2,y-2,3,2,BUTTER)
			_sprout(15,16)
		6:
			_plate(NAVY)
			_shell(10,10)
			_shell(15,14)
			_sprout(10,11)
			r(12,13,6,2,LEAF)
			dot(14,13,TIP)
		7:
			r(2,12,20,6,COAL)
			r(3,10,18,6,STONE)
			r(5,9,14,5,SLATE)
			_shell(8,11)
			_shell(16,10)
			_steam(9,1)

func _eggs(row: int) -> void:
	match row:
		0,1:
			_plate(RUST if row else BLUE,LIGHT)
			_egg(9,10,row==1)
			_egg(15,12,row==1)
			if row==1: _sprout(16,7)
		2:
			_plate(LEAF)
			_slice(14,9,GOLD,HONEY,LIME)
			_slice(9,13,BUTTER,HONEY,WHITE)
			r(6,13,6,1,ROOT)
			r(12,9,5,1,LEAF)
		3:
			_cup(GOLD,EMBER,BUTTER)
			oval(12,10,4,2,STRAW)
			r(9,9,4,1,LIME)
			_sprout(15,9)
			_steam(7,1)
		4:
			_plate(TEAL)
			_cluster(13,9,BUTTER,WHITE,HONEY)
			_cluster(9,12,GOLD,LIME,HONEY)
			_cluster(15,13,STRAW,BUTTER,HONEY)
		5:
			_cup(STRAW,TEAL,FOAM)
			_cluster(10,10,BUTTER,LIME,HONEY)
			_sprout(16,11)
			_steam()
		6:
			line(5,16,16,6,CLAY,6)
			line(5,15,16,5,GOLD,5)
			line(6,14,16,4,LIME,2)
			_roll(8,14,STRAW,HONEY)
			r(7,11,2,2,RUST)
			_sprout(15,14)
		7:
			_cup(BUTTER,TEAL,IVORY)
			oval(9,9,2,2,EMBER)
			oval(15,10,2,2,TANGERINE)
			dot(8,8,BUTTER)
			dot(14,9,LIME)
			_steam(8)

func _fish(row: int) -> void:
	match row:
		0:
			line(2,20,17,4,BARK,2)
			line(2,20,17,4,LIGHT)
			_fish_back(11,11,CLAY,STRAW)
			_steam()
		1:
			_basket()
			for x: int in [7,11,15]:
				line(x,6,x-1,10,ROOT,5)
				line(x,6,x-1,10,BLUSH,4)
				line(x+1,6,x,9,WHITE)
		2,3:
			if row==2:
				_plate(RUST)
				_fish_back(11,12,EMBER,GOLD)
				_sprout(8,9)
			else:
				_fish_back(11,15,SLATE,HAZE)
				_fish_back(10,8,TEAL,IVORY)
		4:
			_pot(GOLD)
			_fish_back(11,9,STONE,HAZE)
			_sprout(13,11)
		5:
			_cup(LIME,TEAL,BLUE)
			_cluster(12,9,IVORY,WHITE,TAN)
			_sprout(16,9)
		6:
			_plate(EMBER)
			_cluster(13,9,TAN,STRAW,CLAY)
			_cluster(9,12,STRAW,BUTTER,HONEY)
			for x: int in [7,11,15]: line(x,11,x+2,13,OAK)
		7:
			_plate()
			for x: int in [6,12]:
				line(x,8,x-2,11,TAN,6)
				line(x,7,x-2,10,IVORY,5)
				line(x-1,9,x+3,10,ROOT,3)
				dot(x,10,SEA)
			_sprout(14,7)

func _leaves(row: int) -> void:
	match row:
		0,1:
			if row == 0: _cup(LEAF,TEAL,MINT)
			else: _plate()
			_cluster(11,9,LEAF,GREEN,ROOT)
			_sprout(14,8)
			_sprout(9,12)
			if row==0: r(11,10,6,2,ROOT)
			else: _steam(7)
		2,6:
			if row==2: _basket()
			else: _plate(LEAF)
			_roll(9,10,TIP,LEAF)
			_roll(15,12,GREEN)
			if row==2: _sprout(13,7)
			else: _roll(10,14,LEAF,GREEN)
		3:
			_cup(MINT)
			_sprout(10,10)
			r(13,10,5,2,LEAF)
			_steam()
		4:
			_plate(TEAL)
			_cluster(12,12,GREEN,SPRIG,LEAF)
			oval(12,8,4,3,STONE)
			oval(12,7,4,2,SLATE)
			r(10,6,3,1,HAZE)
		5,7:
			_plate(EMBER if row==5 else TEAL)
			for x: int in range(6,16,3):
				line(x,12,x+2,8,LEAF,3)
				line(x,12,x+2,8,TIP if row==5 else SPRIG,2)
				if row==7 or x==9: _sprout(x+2,9)
			if row==5: pip(14,12,VERMILION,GOLD)

func _crabs(row: int) -> void:
	match row:
		0:
			_pot(TANGERINE)
			_crab()
			_steam(8,1)
		1,6,7:
			if row==1: _plate(TEAL)
			else: _cup(EMBER,RUST,TANGERINE)
			_cluster(12,10,GOLD if row==6 else BLUSH,LIME,RUST)
			if row==6: line(16,10,20,3,OAK,2)
			else:
				for x: int in [7,13]:
					line(x,12,x+3,8,RED,3)
					line(x,12,x+3,8,WHITE)
			if row==7: r(6,13,12,2,RED)
			_sprout(11,8)
		2:
			_cup(SEA,TEAL,MINT)
			_cluster(13,10,BLUSH,WHITE,VERMILION)
			_steam()
		3,5:
			if row==5: _basket()
			else:
				r(4,14,16,4,COAL)
				for x: int in [6,11,16]:
					pip(x,18,VERMILION,GOLD)
			_crab()
			if row==5:
				r(5,12,14,2,ROOT)
				r(10,7,2,9,LEAF)
				_sprout(11,11)
		4:
			_plate()
			for x: int in [6,14]:
				line(x,14,x+2,8,RUST,3)
				oval(x+2,8,3,4,RED)
				r(x-1,4,3,5,EMBER)
				r(x+1,3,1,4,GOLD)
				r(x+4,4,1,4,TANGERINE)
				r(x,10,4,1,BLUSH)

func _milk(row: int) -> void:
	match row:
		0:
			_cup(IVORY,PLUM,PINK)
			oval(11,9,5,2,BUTTER)
			r(8,11,8,1,WHITE)
			r(8,8,5,1,WHITE)
			_steam()
		1,2,7:
			_plate(LEAF if row!=2 else PLUM)
			_slice(14,9,WHITE,SHELL,IVORY)
			_slice(9,12,IVORY,HAZE,WHITE)
			if row==1:
				line(6,10,11,12,LEAF)
				line(12,9,16,8,ROOT)
			elif row==2: _sprout(11,8)
			else:
				_slice(15,14,WHITE,SHELL,IVORY)
				for x: int in [8,13,16]:
					r(x,7 if x==13 else 11,2,2,LEAF)
		3,5:
			_pot(WHITE if row==3 else GOLD,RUST)
			if row==3:
				_steam(8)
				oval(14,8,3,1,IVORY)
				dot(10,10,SHELL)
			else:
				line(10,7,16,3,HONEY,4)
				line(9,7,16,3,LIME,3)
				line(16,3,19,5,OAK,2)
				r(6,10,10,1,STRAW)
		4:
			_cup(IVORY,ROOT,SPRIG)
			for x: int in [7,10,14]: line(x,10,x+2,8,LEAF,2)
			_steam()
		6:
			oval(17,12,4,5,TEAL)
			oval(17,12,3,4,TINT)
			oval(17,12,2,3,TEAL)
			r(5,8,12,12,BLUE)
			r(6,9,9,10,FOAM)
			r(7,11,2,6,WHITE)
			_cluster(11,8,IVORY,WHITE,SILL)
			oval(11,5,3,2,WHITE)

func _fruit(row: int) -> void:
	match row:
		0:
			_plate(SEA)
			oval(12,13,7,3,TEAL)
			oval(12,10,6,5,SEA)
			oval(12,8,5,4,MINT)
			r(8,7,2,3,WHITE)
			pip(14,8,RED,GOLD)
			pip(11,12,EMBER,LIME)
			_sprout(12,6)
		1:
			_basket()
			for x: int in [7,10,13,16]:
				line(x,7,x-2,10,RUST,4)
				line(x,7,x-2,10,EMBER,3)
				line(x,7,x-2,10,GOLD)
		2:
			_plate()
			_slice(8,12,TINT,BLUE,WHITE)
			_cluster(14,10,RED,BLUSH,WINE)
			_sprout(14,7)
			pip(15,13,STRAW,WHITE)
		3:
			_plate(TEAL)
			_roll(9,11,RED)
			_roll(15,13,TANGERINE)
			_sprout(15,8)
		4:
			line(3,20,19,4,BARK,2)
			line(3,20,19,4,GOLD)
			for x: int in [7,12,17]:
				oval(x,22-x,3,3,RUST)
				oval(x,21-x,3,3,EMBER if x!=12 else STRAW)
				line(x-1,19-x,x+1,21-x,CLAY)
				dot(x-2,20-x,LIME)
		5,6,7:
			if row==7:
				_pot(TANGERINE)
				_steam()
			elif row==6:
				_cup(SEA)
			else:
				_cup(PINK,WINE,PINK)
				oval(11,9,5,2,VERMILION)
			if row!=5:
				pip(9,8,RED,BLUSH)
				pip(13,10,EMBER,LIME)
				pip(15,8,RED,WHITE)
			_sprout(11,9)

func _kelp(row: int) -> void:
	match row:
		0:
			line(4,13,14,5,ROOT,6)
			line(5,12,15,4,LEAF,4)
			line(6,12,16,4,SEA)
			_roll(9,14,EMBER)
			_shell(16,13)
		1,5:
			if row==5: _plate(EMBER)
			for i: int in range(3):
				var x := 4+i*3
				var y := 12-i*3
				r(x-1,y-1,10,9,INK)
				r(x,y,9,7,ROOT)
				r(x,y,8,3,LEAF)
				r(x,y,5,1,SEA)
				for j: int in [1,4,7]: dot(x+j,y+4+(j%2),GOLD)
				if row==5: r(x,y+6,9,1,STRAW)
			if row==1: _shell(8,15)
		2,3:
			_cup(TEAL if row==2 else LIGHT)
			if row==3:
				line(7,5,19,1,OAK,2)
				line(9,6,20,4,OAK,2)
				for x: int in [10,13,15]: r(x,5,2,5,LEAF)
			else: _sprout(12,7)
			for i: int in range(3):
				line(6+i,9+i,14+i,7+i,ROOT,2)
				line(6+i,9+i,14+i,7+i,GREEN if i%2 else SEA)
		4:
			_plate(TEAL)
			oval(12,12,8,4,CLAY)
			oval(12,11,8,4,LEAF)
			oval(12,10,7,3,GREEN)
			for x: int in [8,12,16]: pip(x,9+x%3,TAN,LIME)
		6:
			_plate()
			_shell(8,11)
			_shell(15,12)
			_cluster(11,11,LEAF,SEA,ROOT)
		7:
			_pot(STRAW,WOOD)
			for x: int in [8,13]:
				line(x-2,7,x+3,11,ROOT,3)
				line(x-1,11,x+3,6,LEAF,3)
				r(x,8,3,2,GREEN)
			_steam()

func _roe(row: int) -> void:
	match row:
		0:
			_cup(GOLD,PLUM,PINK)
			_roe_heap(12,9)
			spark(18,5)
		1,7:
			_plate(BLUE)
			if row==1: _roll(9,12,EMBER)
			else: _sprout(8,12)
			_roll(14,12,RED)
			_roe_heap(14,8)
			if row==7: _sprout(15,6)
		2,6:
			_plate(RUST if row==2 else TEAL)
			if row==2:
				_slice(14,10,TANGERINE,VERMILION,GOLD)
				_slice(9,13,EMBER,RUST,STRAW)
				_roe_heap(12,9)
			else:
				oval(12,12,8,4,CLAY)
				oval(12,11,8,4,GOLD)
				_roe_heap(11,10)
				_sprout(15,10)
		3,4:
			_plate(PLUM)
			for p: Vector2i in [Vector2i(12,8),Vector2i(8,12),Vector2i(16,12)]:
				oval(p.x,p.y,4,4,ROOT if row==4 else RUST)
				oval(p.x,p.y-1,3,3,LEAF if row==4 else EMBER)
				pip(p.x,p.y-2,TANGERINE,LIME)
		5:
			_pot(RED)
			_roe_heap(12,9)
			_steam()

func _taro(row: int) -> void:
	match row:
		0:
			_pot(LEAF)
			_slice(14,8,BLUSH,IRIS,LIME)
			_slice(9,10,PINK,PLUM,WHITE)
			_sprout(14,9)
		1,5:
			if row==1: _plate(NAVY,STONE)
			else: _basket()
			for x: int in [8,15]:
				oval(x,11,4,5,BARK)
				oval(x,10,4,5,WOOD)
				oval(x,8,4,4,IRIS if row==1 else OAK)
				r(x-2,7,3,2,BLUSH if row==1 else TAN)
				if row==1: r(x,5,1,6,LIME)
			_steam()
		2:
			_cup(PINK,PLUM,BLUSH)
			oval(12,8,5,3,IRIS)
			for x: int in [8,11,14]: line(x,9,x+2,7,BLUSH)
			line(15,8,20,3,HONEY,2)
		3:
			_plate(TEAL)
			_roll(9,10,IRIS)
			_roll(15,13,IRIS)
			_roll(9,14,PINK)
		4,7:
			_plate(PLUM if row==4 else BLUE)
			for x: int in [15,11,7]:
				var y := 16-x/2
				oval(x,y,4,3,CLAY)
				oval(x,y-1,4,3,STRAW)
				oval(x,y-2,3,2,PINK if row==4 else BUTTER)
				if row==7: line(x-1,y-1,x,y-3,TAN)
			if row==4: _sprout(12,7)
		6:
			_basket()
			_cluster(11,9,IRIS,BLUSH,PLUM)
			for x: int in [7,11,14]: r(x,8+x%3,2,2,LEAF)
