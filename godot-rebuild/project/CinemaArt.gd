extends "res://VillageKit.gd"
## Shared cel sizes and hand-drawn motifs for the four local films. Layers
## stay at their native pixel size. All moments loop, with no deadline to read.
const FRAMES:=144
const FPS:=12
const WIDE:=240
const HIGH:=96
const BERRY:=Color("a54254")
const PINK:=Color("e48289")
const PETAL:=Color("ffb294")
const PALE:=Color("ffe1c2")
const INDIGO:=Color("363452")
const AZURE:=Color("47638d")
const DUSK:=Color("80526c")
const LILAC:=Color("a38891")
const SEAFOG:=Color("9cc6be")
const VIRIDIAN:=Color("34877b")
const DEEP_LEAF:=Color("23464a")
const CHALK:=Color("eddbad")
const FROST:=Color("c6e3de")
const WATER_SET:=[
	[AIR,SEA,MINT,FOAM,TEAL,WHITE,BUTTER,LIGHT],
	[BLUE,TEAL,AIR,FOAM,DEEP,LIME,GOLD,TAN],
	[DEEP,NAVY,TEAL,BLUE,INDIGO,LIME,STRAW,EMBER],
	[TEAL,DEEP,BLUE,AIR,NAVY,WHITE,FROST,FOAM]
]
var beat:=0.
var cycle:=0.
var frame_no:=0
var still:Image
var _key:=-1
var stage:=0
var track:=0

func exposure(which:int,choice:int,frame:int)->Image:
	stage=clampi(which,0,2)
	track=clampi(choice,0,1)
	frame_no=posmod(frame,FRAMES)
	cycle=frame_no/float(FRAMES)
	beat=cycle*TAU
	var next:=stage*2+(track if stage else 0)
	if still==null or _key!=next:
		canvas(WIDE,HIGH,301+next)
		paint_set()
		still=img
		_key=next
	img=still.duplicate()
	paint_moving()
	return img

func paint_set()->void:
	pass
func paint_moving()->void:
	pass

func speck(x:int,y:int,bright:Color,edge:Color,size:=1)->void:
	r(x-size,y,2*size+1,1,edge)
	r(x,y-size,1,2*size+1,edge)
	dot(x,y,bright)

func glow(x:int,y:int,radius:int,shades:Array)->void:
	for i:int in shades.size():
		var rr:=roundi(float(radius)*(shades.size()-i)/shades.size())
		oval(x,y,rr,rr,shades[i])

func horizon(scheme:int,cx:int,cy:int,water_y:int)->void:
	var sky:Array=[
		[BLUE,AIR,FOAM,SEAFOG,SAND,PALE,LIME,WHITE],
		[INDIGO,AZURE,LILAC,PINK,PETAL,LIGHT,BUTTER,WHITE],
		[INK,INDIGO,NAVY,DEEP,TEAL,BLUE,FOAM,LIME],
		[NAVY,DEEP,TEAL,BLUE,FOAM,SEAFOG,FROST,WHITE]
	][scheme]
	r(0,0,WIDE,HIGH,sky[0])
	for i:int in range(1,7):
		var top:=roundi((water_y+10)*i/7.)-10
		r(0,top,WIDE,HIGH,sky[i])
		for j:int in range(17):
			var n:=C._hash(i,j,912)
			r(n%240,top-1-n%3,4+n%24,1,sky[i])
	if scheme==2 or scheme==1:
		for i:int in 57:
			var k:=C._hash(i,19,15)
			var x:=k%240
			var y:=int(k/31)%maxi(1,cy)
			if i%14==0:speck(x,y,WHITE,FOAM)
			else:dot(x,y,LIME if i%3==0 else FOG)
	for i:int in range(7):
		var n:=C._hash(i,31,11)
		var px:=n%253-12
		var py:=n%maxi(1,water_y-10)
		var color:Color=sky[clampi(int(float(py+9)/(water_y+10)*7)+1,0,6)]
		for j:int in 4:
			r(px+j*7,py-j%2,12+int(n/(j+3))%15,2+j%2,color)
		r(px+13,py-2,15,2,color)
	if cx<0:return
	if scheme==2:
		glow(cx,cy,14,[TEAL,BLUE,FOAM,LIME])
		oval(cx,cy,9,9,WHITE)
		oval(cx+3,cy-4,8,8,DEEP)
	else:
		var halo:Array=[PETAL,BUTTER,LIME,WHITE] if scheme==1 else [LIGHT,BUTTER,LIME,WHITE] if scheme==0 else [SEAFOG,FROST,WHITE]
		glow(cx,cy,16,halo)
		oval(cx,cy,10,10,WHITE)
		r(cx+5,cy+4,19,1,halo[1])
		r(cx+12,cy+2,21,1,halo[1])

func headland(y:int,high:int,seed_value:int,color:Color,edge:Color,opening:=130)->void:
	var last:=y
	for x:int in WIDE:
		var t:=float(x+seed_value*13)
		var ridge:=.46+.22*sin(t*.069)+.12*cos(t*.18)+.15*sin(t*.019)+.04*sin(t*.6)
		var distance:=clampf(absf(x-opening)/53.,0.,1.)
		var top:=y-roundi(ridge*high*distance)
		r(x,top,1,y-top+1,color)
		if top<=last and top<y-1:dot(x,top,edge)
		last=top

func hamlet(x:int,y:int,roof_tint:Color,count:int,night:=false)->void:
	for i:int in range(count):
		var n:=C._hash(i,x,146)
		var height:=4+n%4
		var a:=x+i*10
		r(a,y-height,10,height,INDIGO if night else SHELL)
		r(a+1,y-height+2,7,height-2,DEEP if night else IVORY)
		for j:int in 3:r(a-1+j,y-height-j,12-j*2,1,roof_tint)
		r(a+2,y-height-2,6,1,CLAY if night else TANGERINE)
		r(a+2,y-2,2,2,GOLD if night else TEAL)
		r(a+6,y-3,2,3,INK if night else BARK)

func water(y:int,scheme:int,sun:int)->void:
	var dye:Array=WATER_SET[scheme]
	r(0,y,WIDE,HIGH-y,dye[1])
	for i:int in range(y,HIGH):
		var d:=float(i-y)/(HIGH-y)
		if d<.38:r(0,i,WIDE,1,dye[0])
		elif d>.88:r(0,i,WIDE,1,dye[4])
		for j:int in range(5):
			var n:=C._hash(i,j,508)
			r(n%240,i,2+n%21,1,dye[[2,3,1,0,4][j]])
		if i%2==0 and sun>=0:
			var width:=roundi(16.-9*d)+C._hash(i,0,99)%8
			r(sun-width/2-7+i*5%13,i,width,1,dye[6 if i%4 else 7])
	r(0,y,WIDE,1,dye[2])

func ripples(y:int,scheme:int,sun:int)->void:
	var dye:Array=WATER_SET[scheme]
	for i:int in 89:
		var n:=C._hash(i,89,613)
		var ry:=y+1+int(n/27)%(HIGH-y-1)
		var rx:=n%240+roundi((.8+(ry-y)*.08)*sin(beat*(1+i%4)+i*15.))
		var extent:=roundi((2.+n%12)*(.53+.47*cos(beat*3.+i*4.)))
		r(rx,ry,extent,1,dye[[0,2,3,4][i%4]])
	if sun<0:return
	for i:int in 32:
		var n:=C._hash(i,47,513)
		var t:=sin(beat*(3.+i%3)+float(i))
		var yy:=y+1+(n/47)%(HIGH-y-1)
		var xx:=sun+(n%29-14)+roundi(t*4)
		r(xx,yy,roundi((1.+t)*(1+n%7)),1,dye[5+i%2])
		if t>.94 and i%2==0:speck(xx,yy,dye[5],dye[6])

func birds(x:int,y:int,shade:Color)->void:
	for i:int in 3:
		var xx:=roundi(280*cycle)-20-i*10+x
		xx=posmod(xx+20,280)-20
		var yy:=y+roundi(2*sin(beat*2+i))+i*2
		var f:=roundi(sin(beat*9.+i)*2.)
		line(xx-3,yy+f,xx,yy,shade)
		line(xx,yy,xx+3,yy+f,shade)

func quay(end:int,y:int,lit:=true)->void:
	for x:int in range(6,end,18):
		r(x-3,y-9,7,25,INK)
		r(x-2,y-8,5,24,LINE)
		r(x-2,y-5,2,21,BARK)
		r(x-3,y-9,6,1,TAN)
		r(x-4,y-6,9,3,WOOD)
		r(x-4,y-6,8,1,STRAW if lit else SLATE)
		r(x-3,y+8,5,1,FOAM if lit else TEAL)
		r(x-5,y+16,9,1,FOAM if lit else BLUE)
		r(x-3,y+17,6,2,TEAL if lit else INDIGO)
		r(x-5,y+20,6,1,DEEP)
		r(x-4,y+22,7,1,TEAL)
	r(0,y-3,end,7,INK)
	r(0,y+1,end-1,2,BARK)
	r(0,y-3,end,3,OAK if lit else WOOD)
	for x:int in range(1,end-4,8):
		r(x,y-3,7,1,GOLD if lit else TAN)
		dot(x+1,y,LINE)
		dot(x+6,y+1,WOOD)
	line(0,y+4,end-2,y+2,LINE)

func sapling(x:int,y:int,extent:int,crown:Array)->void:
	line(x,y,x-1,y-extent,LINE,2)
	for i:int in 9:
		var n:=C._hash(i,x,341)
		var px:=x+n%(extent+2)-extent/2
		var py:=y-extent/2-n%(extent/2+2)
		line(x,y-extent/3,px,py,LINE)
		oval(px,py,extent/4+1,extent/5+1,crown[0])
		oval(px-1,py-2,extent/4,extent/5,crown[1+i%2])
		dot(px-2,py-4,crown[3])

func paper_light(x:int,y:int,candle:=false)->void:
	r(x-4,y-5,9,10,INK)
	r(x-5,y-3,11,6,RUST)
	r(x-4,y-4,9,8,VERMILION)
	r(x-3,y-4,6,7,EMBER)
	r(x-2,y-3,4,6,BRASS_COLOR)
	r(x-1,y-2,2,4,LIME if candle else GOLD)
	r(x-2,y+4,5,2,LINE)
	r(x,y+6,1,3,STRAW)
	r(x-1,y+8,3,2,RUST)

const BRASS_COLOR:=Color("f7a84c")
