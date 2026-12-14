extends "res://VillageKit.gd"
## Small velvet proscenium. All screen corners sit on the native film grid.
const HALL:=Color("211f31")
const SHADE_RED:=Color("502342")
const PLUSH:=Color("8c3453")
const PEONY:=Color("b64552")
const PORT:=Color("322032")
const LEAD:=Color("504151")
const CUFF:=Color("d98445")
const BLACK:=Color("120f20")

func surround()->Texture2D:
	canvas(288,160,333)
	r(0,0,288,160,BLACK)
	r(1,1,286,158,HALL)
	for x:int in [2,285]:
		r(x,2,1,156,OAK)
		r(x,2,1,88,TAN)
	for y:int in [2,157]:
		r(2,y,284,1,HONEY)
		r(31,y,226,1,STRAW)
	for side:int in [0,1]:
		for high:int in [0,1]:
			var x:=6+side*275
			var y:=6+high*147
			var sign_x:=1-side*2
			var sign_y:=1-high*2
			for i:int in 6:
				r(x-2*sign_x,y+i*sign_y,1,1,STRAW)
				r(x+i*sign_x,y-2*sign_y,1,1,STRAW)
				dot(x+(4-i)*sign_x,y+i*sign_y,GOLD)
			oval(x,y,1,1,STRAW)
			dot(x,y,LIME)
	r(17,14,254,100,BLACK)
	r(22,15,244,98,HONEY)
	r(23,16,242,96,BLACK)
	for side:int in [0,1]:
		_drape(side)
	for x:int in range(33,261,5):
		r(x,14,2,1,CUFF)
		r(x,113,2,1,WOOD)
	for x:int in [12,273]:
		for j:int in 6:
			r(x,117+j*6,3,3,BLACK)
			r(x,117+j*6,3,1,LEAD)
	r(26,135,236,1,PORT)
	r(49,135,190,1,LEAD)
	oval(144,135,5,1,HALL)
	oval(144,135,1,1,STRAW)
	dot(141,135,OAK)
	dot(147,135,OAK)
	return ImageTexture.create_from_image(img)

func _drape(side:int)->void:
	var x:=4 if side==0 else 264
	r(x,14,20,100,PORT)
	for y:int in range(16,109):
		var span:=10.+10.*pow(absf(float(y-76)/60.),1.21)
		if y>=77:span+=float(y-77)*.15
		for i:int in mini(19,roundi(span)):
			var xx:=x+i if side==0 else x+19-i
			var k:=int(i*20/span)%7
			dot(xx,y,[SHADE_RED,PLUSH,PEONY,PLUSH,SHADE_RED,PORT,SHADE_RED][k])
		var edge:=x+int(span) if side==0 else x+19-int(span)
		dot(edge,y,CUFF)
		if y%4==2:dot(edge,y,GOLD)
	var band:=x+2 if side==0 else x+6
	r(band-1,75,14,5,BLACK)
	r(band,75,12,4,CUFF)
	r(band,76,12,1,BUTTER)
	var cord:=band+10 if side==0 else band+1
	oval(cord,77,3,3,HONEY)
	oval(cord,76,2,2,GOLD)
	dot(cord,75,LIME)
	r(cord,79,1,7,STRAW)
	r(cord-1,85,3,8,TAN)
	r(cord-1,86,1,6,BUTTER)
	for i:int in range(5):
		oval(x+2+i*4,17,2,2,STRAW)
		oval(x+2+i*4,16,2,2,PEONY)
		r(x+i*4+1,107+i%2,4,1,HONEY)
	r(x-1,14,22,2,LACQUER)
	r(x-1,14,22,1,CUFF)
	r(x-1,110,22,4,PORT)
	r(x,110,20,1,PEONY)
	r(x,112,20,1,CUFF)

const LACQUER:=Color("68283f")
