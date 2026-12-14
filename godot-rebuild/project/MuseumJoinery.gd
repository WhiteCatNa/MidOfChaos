extends "res://VillageKit.gd"
## The east gallery keeps tide finds in warm cedar and the mineral
## collection in a blue enamel cabinet with brass feet. Empty mounts stay
## empty until a matching accession number arrives from the museum.
const SEA_GLASS := Color("b2d9da")
const PORPHYRY := Color("95526b")
const CASE_SIZE := Vector2i(44,46)
const SHELVES := [21,34]
const MOUNTS := [10,22,34]

func cabinet(mineral: bool) -> Image:
	canvas(CASE_SIZE.x,CASE_SIZE.y,431)
	var rail: Array=OCEAN if mineral else WHEAT
	for x: int in [4,34]:
		r(x,40,6,6,INK)
		r(x+1,42,4,3,rail[2])
		r(x,42,6,1,STRAW)
	# Recessed velvet under two panes. Keep reflections short and on
	# the outside edges so the small exhibits remain easy to identify.
	r(2,8,40,34,INK)
	r(3,9,38,32,rail[2])
	for y: int in SHELVES:
		r(5,y-10,34,11,NAVY if mineral else WINE)
		r(5,y-10,34,3,INK if mineral else LINE)
		r(5,y-7,34,2,DEEP if mineral else Color("52377c"))
		r(5,y-1,34,2,TEAL if mineral else PORPHYRY)
		r(4,y+1,36,2,rail[1])
		r(4,y+1,36,1,rail[4])
		for x: int in MOUNTS:
			r(x-4,y,9,2,INK)
			r(x-3,y,7,1,SILL)
			r(x-1,y+2,3,1,BUTTER)
		for x: int in [6,17,29,38]:
			line(x+2 if x!=38 else x,y-8,x if x!=38 else x-2,y-6,TEAL if mineral else PORPHYRY)
		r(6,y-8,1,6,AIR if mineral else TAN)
		r(7,y-9,1,2,FOAM if mineral else LIGHT)
		r(37,y-5,1,4,BLUE if mineral else PORPHYRY)
	for x: int in [1,39]:
		r(x,8,4,33,LINE)
		r(x+1,9,2,31,rail[3])
		r(x+1,9,1,30,rail[5])
		for y: int in [10,23,35]:
			r(x,y,4,2,rail[1])
			r(x,y,3,1,STRAW)
	r(0,37,44,6,INK)
	r(1,38,42,4,rail[3])
	r(1,37,42,1,rail[5])
	r(7,39,30,3,INK)
	for x: int in [4,39]: dot(x,40,GOLD)
	# The frontals echo the round portal and pointed workshop roofs.
	for i: int in 6:
		var d:=2+i*3
		r(22-d,i,d*2,2,LINE)
		r(23-d,i+1,d*2-2,1,rail[4])
	r(0,7,44,4,INK)
	r(1,7,42,2,rail[3])
	r(1,7,42,1,rail[5])
	r(4,10,36,1,STRAW)
	oval(22,6,7,6,LINE)
	oval(22,6,6,5,STRAW)
	oval(22,6,5,4,NAVY if mineral else BARK)
	# A faceted gem and a footed vessel also read in greyscale.
	if mineral:
		for i: int in 4:
			r(18+i,5+i,9-i*2,1,FOAM)
			r(22,5+i,5-i,1,SEA)
		r(19,4,7,1,MINT)
		r(20,3,5,1,SEA_GLASS)
		r(20,4,2,2,WHITE)
	else:
		r(20,3,5,1,WHITE)
		r(21,4,3,2,STRAW)
		oval(22,6,3,2,GOLD)
		r(19,6,7,1,VERMILION)
		r(20,8,5,1,LIME)
		r(20,5,1,2,WHITE)
	return img

# A small, stable silhouette and glaze for each numbered accession.
# No catalogue names or inventory icons are repurposed.
const CLAYS := [
	[WOOD,HONEY,BUTTER],[BLUE,FOAM,WHITE],[RUST,EMBER,STRAW],
	[TEAL,SEA,MINT],[PORPHYRY,BLUSH,IVORY],[STONE,FOG,SHELL],
	[GREY,SHELL,WHITE],[BARK,TAN,IVORY],[WINE,VERMILION,GOLD]
]
const CRYSTALS := [
	[TEAL,SEA,MINT],[Color("52377c"),PORPHYRY,BLUSH],[OAK,STRAW,LIME],
	[Color("316288"),AIR,SEA_GLASS],[RUST,EMBER,GOLD],[LEAF,SPRIG,TIP],
	[SLATE,HAZE,WHITE],[WINE,Color("ba7686"),Color("fcdfc6")],[NAVY,BLUE,FOAM]
]
func specimen(mineral: bool, number: int) -> Image:
	if number<1 or number>53: return null
	canvas(10,9,number)
	var index: int=number-1
	var shape:=index%6
	var tones: Array=(CRYSTALS if mineral else CLAYS)[index/6]
	if mineral:
		match shape:
			0,1,2:
				_crystal(3+shape,0,7,tones)
				_crystal(7-shape*2,3,5,tones)
				r(1,8,8,1,SLATE)
			3:
				oval(5,5,4,3,tones[0])
				oval(5,5,3,3,tones[1])
				oval(5,5,2,2,tones[2])
				oval(5,5,1,1,tones[0])
			4:
				for i:int in 5:
					r(1+i,3+i,9-i*2,1,tones[1])
					r(5,3+i,5-i,1,tones[0])
				r(2,2,7,1,tones[2])
				r(3,1,5,1,tones[1])
				r(3,2,1,3,WHITE)
			5:
				_crystal(2,3,5,tones)
				_crystal(7,1,7,tones)
				_crystal(5,4,4,tones)
	else:
		match shape:
			0,1:
				var radius:=3+shape
				oval(5,5,radius,3,tones[0])
				oval(4,5,radius-1,3,tones[1])
				r(4,2,3,2,tones[1])
				r(3,1,5,1,tones[2])
				r(5-radius,5,radius*2,1,tones[0])
				r(3,8,5,1,tones[2])
				dot(3,4,WHITE)
			2:
				oval(5,5,4,3,tones[0])
				oval(4,5,3,3,tones[1])
				oval(4,5,2,2,tones[2])
				r(4,4,2,2,tones[0])
				r(3,1,4,1,tones[1])
			3:
				r(2,1,6,8,tones[0])
				r(2,1,5,7,tones[1])
				r(3,1,3,6,tones[2])
				r(4,2,1,4,tones[0])
				r(3,3,3,1,tones[0])
			4:
				oval(5,5,4,3,tones[0])
				oval(5,4,4,2,tones[2])
				oval(5,4,3,1,tones[1])
				r(4,8,3,1,tones[1])
			5:
				r(1,7,8,2,tones[0])
				r(2,6,6,2,tones[1])
				r(4,2,2,5,tones[2])
				oval(5,2,2,2,tones[0])
				r(4,1,2,2,tones[1])
				dot(4,1,tones[2])
	return img

func _crystal(x: int,y: int,span: int,tones: Array) -> void:
	r(x-2,y+2,5,span-1,tones[0])
	r(x-1,y+1,3,span,tones[1])
	r(x-1,y+2,1,span-2,tones[2])
	dot(x,y,tones[2])
	dot(x-1,y+2,WHITE)
