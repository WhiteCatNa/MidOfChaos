extends "res://HarborInk.gd"
## The journal has a schooner, book leaves retain their sewing holes and
## a broken sealing-wax stamp marks a private note. Individual marginalia
## and map routes use stable page numbers, independent of time or RNG.
func picture(code: int) -> Texture2D:
	canvas(24,24,code)
	if code == 49:
		_log()
	elif code <= 287:
		_leaf(code-267)
	else:
		_note(code-288)
	return cutout()

func _log() -> void:
	r(4,2,16,18,OAK)
	r(4,2,15,17,TAN)
	r(5,2,13,16,LIGHT)
	for x: int in [4,8,14,18]: r(x,19,2,2,TAN)
	for x: int in [6,11,15]: r(x,2,1,1,WOOD)
	r(9,4,6,1,WOOD)
	r(11,6,1,9,BARK)
	for i: int in range(5):
		r(10-i,8+i,i+1,1,IVORY)
		r(12,8+i,i+1,1,STUCCO)
	r(6,13,12,1,BARK)
	r(7,14,10,1,WOOD)
	for x: int in range(5,17,3): r(x,15+x%2,3,1,BLUE)
	dot(15,6,RUST)

func _leaf(n: int) -> void:
	var vol := n/7
	var mark := n%7
	r(4,3,16,19,CLAY)
	r(4,2,15,19,STRAW)
	r(5,2,13,18,STUCCO)
	r(6,2,11,17,LIME)
	r(6,2,1,18,TAN)
	for y: int in [5,9,13,17]:
		r(3,y,3,1,BARK)
		dot(3,y,TAN)
	r(8,5,4,5,[TEAL,ROOT,WINE][vol])
	r(9,6,2,2,BUTTER)
	r(13,6,4,1,OAK)
	r(13,8,3,1,CLAY)
	for j: int in range(3):
		r(8,11+j*2,6+((mark+2*j)%4),1,WOOD)
		dot(16-j,11+j*2,TAN)
	for i: int in range(mark+1): dot(8+i,17,RUST)
	var x := 9+3*vol
	r(x,2,3,3,[AIR,GREEN,VERMILION][vol])
	dot(x+1,4,LIME)

func _note(n: int) -> void:
	var group := n/5
	var pos := n%5
	r(3,5,18,14,TAN)
	r(3,4,17,14,IVORY)
	r(3,4,14,13,WHITE)
	for i: int in range(5):
		r(17+i-1,4+i,4-i,1,Color.TRANSPARENT)
		r(15,4+i,i+1,1,SHELL)
	r(15,4,1,5,GREY)
	r(15,8,5,1,GREY)
	var dest := Vector2i(6+pos*2,6+group*2)
	for j: int in range(5):
		dot(5+j*2,14-(group+j+pos)%4,TEAL)
	r(4,15,9,1,SHELL)
	line(dest.x-1,dest.y-1,dest.x+1,dest.y+1,RUST)
	line(dest.x+1,dest.y-1,dest.x-1,dest.y+1,RUST)
	oval(17,16,4,4,WINE)
	oval(17,15,3,3,RED)
	oval(17,15,2,2,RUST)
	r(16,14,2,2,EMBER)
	dot(17,14,GOLD)
