extends "res://VillageKit.gd"
## A harbour tabby. Paws, haunches and tail root stay on the same pixels
## across every pose. The eyes can follow a passer-by without flipping the cat.
const GINGER := Color("cc7a38")
const PEACH := Color("f5b878")
const CINNAMON := Color("a95d2d")
const CORAL := Color("ba7686")

func _tail(tip: int) -> void:
	# Wind the tip over the far haunch. The root stays tucked under it.
	var points: Array[Vector2i]=[]
	for i: int in 13:
		var u:=float(i)/12.
		points.append(Vector2i(18+roundi(8.*sin(u*2.1)+tip*u*u),21-roundi(u*u*10.)))
	for i: int in 13:
		var p:=points[i]
		oval(p.x,p.y,2,2,LINE)
	for i: int in 13:
		var p:=points[i]
		oval(p.x,p.y,1,1,PEACH if i==12 else CINNAMON if i in [3,7,10] else GINGER)
	dot(points[12].x-1,points[12].y-1,LIME)

func _body() -> void:
	oval(15,16,7,7,LINE)
	oval(15,17,6,6,GINGER)
	oval(18,18,5,5,LINE)
	oval(18,18,4,4,CINNAMON)
	oval(18,17,4,3,GINGER)
	r(19,15,3,1,CINNAMON)
	r(20,17,3,1,CLAY)
	oval(18,20,3,2,STRAW)
	oval(12,15,5,6,BARK)
	oval(12,15,4,6,IVORY)
	oval(11,16,3,4,WHITE)
	for x: int in [8,13]:
		r(x,16,4,7,BARK)
		r(x,16,3,6,PEACH if x==8 else GINGER)
		r(x,18,2,1,CINNAMON)
		r(x-1,21,5,3,LINE)
		r(x,20,3,3,IVORY)
		r(x,21,2,2,WHITE)
		dot(x+1,22,SHELL)

func _face(look: int, lid: int, ear: int) -> void:
	for side: int in [-1,1]:
		var x:=12+6*side
		var y:=1+int(ear*side>0)
		for j: int in 7:
			var xx:=x+(side*j/-4)
			# The inside of the ear is flecked with pale fur.
			var radius:=1+j/2
			r(xx-radius,y+j,radius*2+1,1,LINE)
			if j>0: r(xx-radius+1,y+j,radius*2-1,1,PEACH)
			if j>=2 and j<=5: r(xx-radius+2,y+j,maxi(1,radius*2-3),1,CORAL)
	oval(12,9,8,6,LINE)
	oval(12,9,7,5,GINGER)
	oval(11,8,6,4,PEACH)
	for i: int in [-1,0,1]:
		var x:=12+3*i
		r(x,4+absi(i),1,3-absi(i),CINNAMON)
		dot(x+1,4+absi(i),STRAW)
	# Pale blaze separates the eyes and drops into the white bib.
	var mid:=12+look
	r(mid,7,1,4,LIME)
	oval(mid,12,4,2,IVORY)
	oval(mid-1,11,2,2,WHITE)
	oval(mid+1,11,2,2,WHITE)
	for side: int in [-1,1]:
		var x:=mid+3*side
		if lid==2:
			r(x-1,9,3,1,LINE)
			dot(x-side,8,LINE)
		else:
			r(x-1,7+lid,3,3-lid,BARK)
			r(x-1,8+lid,3,2-lid,TEAL)
			r(x,8+lid,1,2-lid,INK)
			if lid==0: dot(x-1,7,WHITE)
		dot(12+side*6,10,CINNAMON)
		r(11+side*7,11,3,1,BUTTER)
		dot(12+side*7,13,SHELL)
	dot(mid,10,CORAL)
	dot(mid,11,WOOD)
	dot(mid-1,12,BARK)
	dot(mid+1,12,BARK)
	r(9,14,8,2,RUST)
	r(10,14,6,1,VERMILION)
	oval(mid,16,1,1,OAK)
	dot(mid,15,BUTTER)

func frame(tip: int, look: int, lid: int, ear: int) -> Image:
	canvas(32,24,690)
	_tail(tip)
	_body()
	_face(look,lid,ear)
	return img
