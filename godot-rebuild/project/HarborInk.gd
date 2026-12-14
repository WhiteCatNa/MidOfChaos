extends "res://VillageKit.gd"
## Common drawing surface for pocket-sized sprites. One-pixel dark keylines
## keep light goods legible against both cream paper and the blue slot focus.
const PLUM := Color("52377c")
const IRIS := Color("805ac2")
const PINK := Color("da9c9d")
const TINT := Color("b2d9da")
const RED := Color("c84539")

func cutout() -> ImageTexture:
	return ImageTexture.create_from_image(outlined())

func outlined() -> Image:
	var plate := img.duplicate() as Image
	var bounds := img.get_used_rect()
	for y: int in range(bounds.position.y, bounds.end.y):
		for x: int in range(bounds.position.x, bounds.end.x):
			if plate.get_pixel(x, y).a8 == 0: continue
			for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var p := Vector2i(x, y) + offset
				if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h: continue
				if plate.get_pixelv(p).a8 == 0: img.set_pixelv(p, INK)
	return img

func spark(x: int, y: int, rim: Color = GOLD) -> void:
	r(x-1,y,3,1,rim)
	r(x,y-1,1,3,rim)
	dot(x,y,WHITE)

func pip(x: int, y: int, hue: Color,lit: Color) -> void:
	r(x-1,y-1,3,3,INK)
	r(x-1,y-1,2,2,hue)
	dot(x-1,y-1,lit)

func leaves(x: int, y: int) -> void:
	line(x,y,x+4,y-5,BARK,2)
	line(x,y-2,x-3,y-5,ROOT,3)
	r(x-5,y-6,4,3,LEAF)
	r(x-4,y-6,3,2,SPRIG)
	r(x-1,y-5,2,2,GREEN)
	dot(x-4,y-6,TIP)
