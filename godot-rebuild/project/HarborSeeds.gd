extends "res://HarborInk.gd"
## The crop dominates the packet. Shape, seal and crimp colours stay distinct
## even when the player is looking down at their toolbar while planting.
func packet(crop_id: int) -> Texture2D:
	if crop_id < 1 or crop_id > 4: return null
	canvas(24,24,crop_id)
	var dark: Color = [ROOT, TEAL, PLUM, RUST][crop_id-1]
	var bright: Color = [SPRIG, MINT, IRIS, EMBER][crop_id-1]
	r(4,2,16,20,OAK)
	r(4,2,15,19,STUCCO)
	r(5,3,12,17,WHITE)
	for y: int in [2,18]:
		r(4,y,16,3,dark)
		r(4,y,14,2,bright)
		for x: int in range(5,20,3): dot(x,y,BUTTER)
	r(4,5,16,1,LIGHT)
	r(5,6,1,11,LIME)
	match crop_id:
		1:
			oval(12,9,3,4,ROOT)
			oval(12,9,2,3,GREEN)
			oval(8,11,3,3,LEAF)
			oval(8,10,2,2,SPRIG)
			oval(15,11,3,3,LEAF)
			oval(15,10,2,2,GREEN)
			line(8,11,12,16,ROOT,2)
			line(15,12,12,16,ROOT,2)
			line(9,12,12,16,TIP)
			line(15,12,12,16,STUCCO)
			r(11,9,1,7,WHITE)
			dot(7,9,TIP)
		2:
			oval(12,12,6,5,ROOT)
			oval(12,12,5,4,GREEN)
			oval(12,11,4,3,SPRIG)
			for x: int in [10,14]:
				var t := 1 if x>12 else -1
				line(x,9,x+t,11,LEAF)
				line(x+t,12,x,15,LEAF)
			r(11,8,2,8,TIP)
			r(10,6,3,2,BARK)
			r(13,5,3,2,LEAF)
			dot(9,10,WHITE)
		3:
			oval(10,11,5,5,LINE)
			oval(10,11,4,4,WOOD)
			for y: int in [8,11,14]:
				r(7,y,5,1,TAN)
				dot(8,y,STUCCO)
			oval(14,13,5,4,PLUM)
			oval(14,13,4,3,IRIS)
			oval(14,13,3,2,BLUSH)
			dot(14,12,PLUM)
			dot(13,14,IRIS)
			dot(16,13,IRIS)
		4:
			line(14,10,15,5,LEAF,2)
			line(14,9,18,7,ROOT,2)
			line(13,9,11,5,GREEN,2)
			line(14,9,16,6,SPRIG)
			line(13,11,6,17,BARK)
			oval(11,12,4,4,RUST)
			r(6,14,6,2,RUST)
			oval(11,12,3,3,BLUSH)
			oval(12,11,3,2,RED)
			line(9,12,7,14,WHITE)
			r(10,10,2,1,LIME)
			dot(11,14,WHITE)
	return cutout()
