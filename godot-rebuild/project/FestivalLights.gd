extends "res://VillageKit.gd"
## One evening a year the village puts its lights on the estuary.
## The winches on the quay and the centre of the bridge stay clear.
const AMBER := Color("ffb754")
const PALE := Color("ffdf8c")
const TORCH := Color("ff7d3d")
const LIGHTS := [AMBER,PALE,TORCH,PALE,AMBER]
const GARLANDS := [Vector2(204.,186.),Vector2(296.,186.),Vector2(369.,186.)]
var _chains := {}
var _boats := {}

func glow_chain(style := 0) -> Texture2D:
	if _chains.has(style): return _chains[style]
	canvas(94,44,71)
	for x: int in [2,87]:
		timber(x,2,5,42,true)
		r(x-1,0,7,4,LINE)
		r(x,0,5,2,HONEY)
		r(x,0,3,1,BUTTER)
		r(x-1,37,7,7,INK)
		r(x,38,5,4,SLATE)
		r(x,38,3,3,SILL)
		r(x-1,6,7,3,LINE)
		r(x,6,5,1,STRAW)
	# Two cords sag towards the middle at different tensions.
	for i: int in range(5,89):
		var dx := (i-46.5)/41.5
		var y := 7+roundi(5.*(1.-dx*dx))
		dot(i, y, LINE)
		dot(i, y-1, STRAW)
		var y2 := 6+roundi(12.*(1.-dx*dx))
		dot(i,y2,WINE)
		if i%15 == 8:
			line(i,y2,i,y2+4,EMBER)
			dot(i-1,y2+3,GOLD)
			dot(i+1,y2+3,GOLD)
	for i: int in 5:
		var x := 15+16*i
		var y := 18+int([0,4,6,4,0][i])
		var gold := (i+style)%2==1
		r(x,9,1,y-8,LINE)
		if style==1 and i in [1,3]:
			# Flat bamboo-framed silk shades, hand-painted with a wave.
			r(x-5,y-7,11,15,WINE)
			r(x-4,y-6,9,13,STRAW)
			r(x-3,y-6,7,12,BUTTER)
			r(x-2,y-5,5,10,LIME)
			for j: int in [-7,6]:
				r(x-6,y+j,13,2,LINE)
				r(x-4,y+j,9,1,HONEY)
			line(x-4,y+2,x,y-2,VERMILION)
			line(x,y-2,x+4,y+2,VERMILION)
			r(x,y+8,1,5,EMBER)
			r(x-1,y+11,3,2,STRAW)
			continue
		if style == 2 and i%2 == 0:
			# Fish lanterns on the seaward side have split tails.
			for j: int in 5:
				r(x+7-j,y-4+j,1,9-2*j,VERMILION)
				r(x+6-j,y-3+j,1,7-2*j,TANGERINE)
			oval(x-2,y,6,5,WINE)
			oval(x-2,y,5,4,EMBER)
			oval(x-3,y,4,3,GOLD)
			oval(x-4,y-1,2,2,LIME)
			dot(x-5,y-1,INK)
			line(x-2,y-4,x+1,y-6,TANGERINE)
			line(x-2,y+4,x+1,y+6,VERMILION)
			r(x,y+5,1,5,EMBER)
			r(x-1,y+9,3,2,STRAW)
			continue
		oval(x,y,6,7,WINE)
		oval(x,y,5,6,TANGERINE if gold else VERMILION)
		oval(x-1,y,4,5,STRAW if gold else EMBER)
		oval(x-1,y-1,3,4,BUTTER if gold else TANGERINE)
		oval(x-1,y-1,2,3,WHITE if gold else GOLD)
		for dx: int in [-4,4]:
			r(x+dx,y-4,1,8,EMBER if gold else RUST)
		r(x-2,y-3,1,4,WHITE)
		for j: int in [y-7,y+5]:
			r(x-4,j,9,3,LINE)
			r(x-3,j,7,1,HONEY)
			r(x-2,j,3,1,BUTTER)
		r(x,y+8,1,5,VERMILION)
		r(x-1,y+11,3,3,EMBER)
		r(x-1,y+10,3,1,GOLD)
		dot(x-1,y+14,STRAW)
	_chains[style] = ImageTexture.create_from_image(img)
	return _chains[style]

func paper_light(form: int) -> Texture2D:
	if _boats.has(form): return _boats[form]
	canvas(20,18,form)
	# A paper boat with a square, waxed shade and folded corners.
	oval(10,14,9,2,TEAL)
	r(4,13,12,2,LINE)
	r(6,14,8,1,HONEY)
	for k: int in 4:
		r(2+k,10+k,16-k*2,1,STRAW if k<2 else VERMILION)
	line(2,9,6,12,LIME)
	line(17,9,13,12,BUTTER)
	line(4,9,9,5,EMBER)
	line(10,5,15,9,TANGERINE)
	if form == 1:
		oval(10,8,4,4,WINE)
		oval(10,8,3,4,VERMILION)
		oval(10,8,2,3,TANGERINE)
		oval(10,8,1,3,LIME)
		r(7,3,7,2,BARK)
		r(8,3,5,1,GOLD)
	else:
		r(6,3,8,9,BARK)
		r(7,4,6,7,BLUSH if form==2 else STRAW)
		r(8,5,4,6,BUTTER)
		r(9,6,2,4,WHITE)
		r(6,3,8,1,EMBER if form==2 else GOLD)
		r(8,2,4,1,BUTTER)
	r(7,12,6,1,LIME)
	r(3,15,5,1,MINT)
	r(12,16,6,1,AIR)
	var tex := ImageTexture.create_from_image(img)
	_boats[form]=tex
	return tex

func evening(view: Node, minute: float) -> void:
	var light := smoothstep(1010.,1140.,minute)
	for k: int in GARLANDS.size():
		var base: Vector2 = GARLANDS[k]
		view._add_object(glow_chain(k),base,47.,22.)
		for i: int in 5:
			var p := base+Vector2(-16.+8.*i,-13.+[0,2,3,2,0][i])
			view._push_emissive(p,8.,LIGHTS[i],.13+.38*light)
	if light <= 0.: return
	var time: float = view._time
	# Along the river from the culvert to the open sea. Use the narrowest
	# channel width. The ends fade under the arch and out at the mouth.
	for i: int in 5:
		var phase := fposmod(float([0,16,48,74,90][i])+time*1.8,110.)
		var y := 180.-phase
		var x := 244.-1.75*clampf((y-96.)/84.,0.,1.)+sin(i*4.+time*.43)*.65
		var alpha := smoothstep(0.,8.,phase)*(1.-smoothstep(99.,110.,phase))*light
		var p: Vector2 = view._snap_point(Vector2(x,y))
		if not view._frame_vis_rect.has_point(p): continue
		var tex := paper_light(i%3)
		view.draw_texture_rect(tex,Rect2(p-Vector2(5.,7.5),Vector2(10.,9.)),false,Color(1.,1.,1.,alpha))
		view._push_emissive(p+Vector2(0.,-3.),10.,LIGHTS[i],.66*alpha)
		for lane: int in 6:
			var sway := sin(time*1.1+lane*.8+i*2.)
			var pos: Vector2 = view._snap_point(p+Vector2(-1.8+sway*.75,1.5+lane*1.5))
			view.draw_rect(Rect2(pos,Vector2(3.5-lane*.5,.5)),Color(PALE,alpha*(.74-lane*.10)))

const BELLS := [[TEAL,AIR,FOAM,MINT,WHITE],[NAVY,Color("52377c"),Color("805ac2"),BLUSH,IVORY],[DEEP,BLUE,SEA,FOAM,LIME]]
const GLEAM := [Color("73fbd6"),Color("ed91dc"),Color("81bfff")]
var _bells := {}

# Eight phases. The bell narrows while its skirt lifts and the tentacles
# trail a few beats later. Soft light is applied in the atmosphere pass.
func jelly(form: int, phase: int) -> Texture2D:
	var code := form*8+phase
	if _bells.has(code): return _bells[code]
	canvas(22,28,code)
	var dye: Array = BELLS[form]
	var width := 8-int([0,1,2,2,1,1,0,0][phase])-int(form==2)
	var bottom := 11+int([0,1,1,0,-1,-1,0,0][phase])
	for strand: int in 5:
		var side := strand-2
		var start := 11+roundi(width*side*.39)
		var length := 11+((strand*5+form*3)%4)-2*absi(side)
		for step: int in length:
			var u := float(step)/float(length)
			var dx := roundi(sin(phase*.7854+side*1.4-u*4.)*(.8+u*1.4)+side*u)
			var x := start+dx
			var y := bottom+step
			dot(x,y,dye[2 if step%4 else 3])
			if absi(side)==1 and step<8: dot(x+1,y,dye[1])
	oval(11,bottom,width,2,dye[0])
	for step: int in range(bottom-2,-1,-1):
		var w2 := roundi(width*sqrt(maxf(0.,1.-pow(float(step)/float(bottom-1),2.))))
		var y := bottom-step
		r(11-w2,y,w2*2+1,1,dye[1])
		dot(11-w2,y,dye[3])
		dot(11+w2,y,dye[2])
		if step > 4: r(12-w2,y,maxi(1,2*w2-1),1,dye[2])
		if step > bottom-5: r(11-w2,y,w2+1,1,dye[3])
	oval(10,bottom-3,3,2,dye[3])
	oval(10,bottom-4,2,1,dye[4])
	r(9,3,4,1,dye[4])
	r(7,4,2,1,dye[4])
	for k: int in range(-width,width+1):
		var y := bottom+int(absi(k)%4 in [1,2])
		dot(11+k,y,dye[3])
		if k%3==0: dot(11+k,y-1,dye[4])
		if k%4==0: dot(11+k,bottom-4,dye[3])
	var tex := ImageTexture.create_from_image(img)
	_bells[code]=tex
	return tex

func moon_tide(view: Node, minute: float) -> void:
	var dark := smoothstep(1065.,1125.,minute)
	if dark <= 0.: return
	var time: float = view._time
	var visible: Rect2 = view._frame_vis_rect.grow(12.)
	# Stay in the sea. The raw shore folds several times across a single
	# bell. Use the driest sample and keep a band of water below its skirt.
	for i: int in 23:
		var a := time*(1.6+float(i%3)*.2)+float(i)*2.17
		var x := 58.+i*23.+sin(a*.19)*4.+sin(i*.9)*8.
		if x<visible.position.x or x>visible.end.x or absf(x-104.)<12.: continue
		var edge := INF
		for j: int in range(-6,7):
			edge = minf(edge,view._waterline(x+j))
		var y := edge-14.-float((i*17+(i/3)*5)%29)-sin(a)*1.4
		if y<14. or y<visible.position.y or y>visible.end.y: continue
		var p: Vector2 = view._snap_point(Vector2(x,y))
		var form := (i+i/5)%3
		var phase := posmod(floori(a*(8./TAU)),8)
		var pulse := .5+.5*sin(a-.48)
		var opacity := dark*(.64+pulse*.22)
		view.draw_texture_rect(jelly(form,phase),Rect2(p-Vector2(5.5,6.),Vector2(11.,14.)),false,Color(1.,1.,1.,opacity))
		view._push_emissive(p,11.+pulse*3.,GLEAM[form],(.3+pulse*.3)*dark)
		for j: int in 3:
			var side := -1. if (j+i)%2 else 1.
			var drift := Vector2(side*(5.+j+sin(a*.37+j)),cos(a*.29+i*.89+j*1.8)*6.)
			view.draw_rect(Rect2(view._snap_point(p+drift),Vector2(.5,.5)),Color(GLEAM[form],opacity))
