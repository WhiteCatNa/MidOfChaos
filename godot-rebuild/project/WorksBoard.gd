extends "res://VillageKit.gd"
## Two pieces of joinery and the same local landmarks. The town hall has
## three brass pins per donation. The trade office has a lamp per service.
enum Model { CART, KITCHEN, GLASSHOUSE, QUARRY, POND, LIFT, BUS }
const HALL := [Model.CART,Model.KITCHEN,Model.GLASSHOUSE,Model.QUARRY,Model.POND,Model.LIFT]
const TRADE := [Model.CART,Model.GLASSHOUSE,Model.QUARRY,Model.BUS,Model.LIFT,Model.POND]
var _versions: Dictionary={}
var _textures: Dictionary={}

func texture(hall: bool, progress: int) -> Texture2D:
	progress=clampi(progress,0,0x3ffff if hall else 0x3f)
	if _versions.get(hall)!=progress:
		_versions[hall]=progress
		_textures[hall]=ImageTexture.create_from_image(_draw_board(hall,progress))
	return _textures[hall]

func _symbol(which: int, x: int, y: int, live: bool) -> void:
	var deep:=LINE if live else NAVY
	var base:=OAK if live else BLUE
	var hot:=EMBER if live else FOAM
	var light:=BUTTER if live else HAZE
	var glint:=WHITE if live else IVORY
	match which:
		Model.CART:
			r(x-7,y+4,15,1,base)
			for u: int in [-4,4]:
				oval(x+u,y+3,2,2,deep)
				dot(x+u,y+3,light)
			oval(x-3,y-2,3,2,SLATE if live else TEAL)
			oval(x+1,y-3,2,2,STONE if live else BLUE)
			r(x-6,y-2,13,4,deep)
			r(x-4,y-1,9,3,hot)
			r(x-6,y-2,13,1,light)
			r(x-3,y-1,1,3,glint)
			r(x+3,y-1,1,3,base)
		Model.KITCHEN:
			# A steaming teapot stands for the hall's recipes.
			oval(x+4,y,3,3,base)
			oval(x+4,y,2,2,deep)
			oval(x,y+1,5,3,hot)
			line(x-6,y-2,x-4,y+1,light,2)
			r(x-3,y-3,7,2,light)
			dot(x,y-4,glint)
			r(x-4,y,1,2,glint)
			r(x-4,y+4,9,1,base)
		Model.GLASSHOUSE:
			r(x-6,y,13,5,SEA if live else BLUE)
			for side: int in [-1,1]:
				line(x,y-5,x+side*7,y,light)
				r(x+side*4,y,1,5,glint)
				r(x+side*6,y,1,5,base)
			r(x-5,y-1,11,1,light)
			r(x-1,y+1,3,4,deep)
			r(x,y-4,1,4,glint)
		Model.QUARRY:
			for k:int in range(7):
				r(x-7+k,y+4-k,11-k,1,base)
				if k%2==0: r(x-6+k,y+3-k,4,1,light)
			line(x+1,y+4,x+5,y-4,hot,2)
			line(x+1,y-4,x+7,y-1,glint)
			r(x+4,y-3,3,2,light)
		Model.POND:
			oval(x-1,y,5,3,hot)
			for k:int in range(4): r(x+4+k,y-k,1,k*2+1,light)
			r(x-4,y+1,6,1,glint)
			dot(x-4,y,deep)
			for k:int in 3: r(x-7+5*k,y+4,4,1,MINT if live else BLUE)
		Model.LIFT:
			r(x-6,y-5,13,2,base)
			r(x-1,y-4,2,4,glint)
			r(x-5,y-1,11,6,hot)
			r(x-4,y,9,4,deep)
			for dx:int in [-3,0,3]: r(x+dx,y,1,4,light)
			for dx:int in [-5,5]: r(x+dx,y-4,1,8,light)
		Model.BUS:
			r(x-7,y-4,15,8,deep)
			r(x-6,y-4,13,1,glint)
			r(x-7,y,15,3,hot)
			for u:int in [-4,4]:
				oval(x+u,y+3,2,2,deep)
				dot(x+u,y+3,light)
			for dx:int in [-6,-3,0,4]: r(x+dx,y-3,2,3,light)
			r(x+6,y+1,2,1,glint)

func _draw_board(hall: bool, value: int) -> Image:
	canvas(64,54,345)
	for x:int in [6,52]:
		timber(x,38,6,16,true)
		r(x,50,6,3,TEAL)
		r(x,49,6,1,GOLD)
		dot(x+1,50,WHITE)
	timber(8,46,48,4)
	r(2,7,60,37,INK)
	for col:int in [3,57]: timber(col,7,4,36,true)
	if hall:
		timber(1,6,62,5)
		for j:int in range(-12,13):
			var top:=1+absi(j)/2
			r(32+j,top,1,10-top,BARK)
			r(32+j,top,1,2,GOLD)
		oval(32,6,4,4,LINE)
		oval(32,6,3,3,TEAL)
		r(30,6,5,1,BUTTER)
		r(32,4,1,5,WHITE)
	else:
		r(3,5,58,5,NAVY)
		r(4,6,56,3,TEAL)
		r(6,7,52,1,MINT)
		for x:int in [3,57]:
			r(x,9,4,33,TEAL)
			r(x,10,1,31,FOAM)
	for i:int in 6:
		var pins: int=(value>>(i*3))&7 if hall else (7 if value&(1<<i) else 0)
		var lit:=pins==7
		var x:=14+(i%3)*18
		var y:=16+(i/3)*16
		# White chalk drawings fill with colour only on completion.
		r(x-8,y-5,17,15,BARK if lit else DEEP)
		r(x-8,y-5,17,1,STRAW if lit else TEAL)
		_symbol(HALL[i] if hall else TRADE[i],x,y,lit)
		r(x-8,y+6,17,4,WOOD if hall else NAVY)
		if hall:
			for j:int in 3:
				var px:=x-5+j*5
				r(px-1,y+6,3,3,INK)
				if pins&(1<<j):
					r(px-1,y+6,3,3,GOLD)
					dot(px-1,y+6,WHITE)
					dot(px+1,y+8,OAK)
				else: dot(px,y+7,TAN)
		else:
			r(x-4,y+6,9,3,HONEY if lit else STONE)
			r(x-3,y+7,7,1,WHITE if lit else SLATE)
	timber(1,42,62,4)
	r(2,42,60,1,GOLD if hall else FOAM)
	if not hall: r(2,43,60,2,TEAL)
	return img
