extends "res://HerdSketch.gd"
## One incubator in the coop serves both houses. The copper dome lights
## while occupied. The small nest marks where its occupant will wake up.
const HONEY := ["6e3532","995037","bc763e","de9950","f7bb68","ffdf8e"]
const BRASS := ["66383e","874e36","b47640","d99f4a","f2c86e","fff6bb"]
const AQUA := ["242539","203449","365465","507780","90bdaf","deebcd"]
const COLD := ["704848","a07a6a","d4b3a2","e0d0b5","fff0ce","fff7e9"]
const SHELL := ["415451","617866","86a683","b0c6a0","cddfc0","eef1df"]
const ASH := ["291f32","493454","643960","8e5071","bb6079","ec9070"]
const GLASS := ["715443","997b5e","c1b683","ddd7ac","f7e2b7","fff6df"]
const INCUBATOR_OFFSET := Vector2(-6., .5)
const FEEDER_OFFSET := Vector2(4.5, .5)
const NEST_OFFSET := Vector2(6., 2.)
const BULB := Vector2(-5., -10.5)
var _objects := {}

func _keep(key: int) -> Texture2D:
	var texture := ImageTexture.create_from_image(image)
	_objects[key] = texture
	return texture

func incubator(occupied: bool) -> Texture2D:
	var key := 100+int(occupied)
	if _objects.has(key): return _objects[key]
	begin(0,Pose.WATCH,Vector2i(28,28))
	coat(HONEY)
	# Feet, dovetails, thick rim and a slatted vent.
	for x: int in [4,19]:
		stamp(x,24,["#5441#","#3211#","#211#","####"])
	stamp(1,16,[
		".########################",
		"#655555555555555555555543#",
		"#433333333333333333333321#",
		".#2#22222222222222222#21#",
		".#5#45554665444554543#41#",
		".#4#44444444444444443#31#",
		".#3#33333333333333332#21#",
		".#2#22222222222222221#11#",
		"..######################"])
	stamp(9,20,[".11111111.","1kk1kk1kk1",".21121121."])
	# A curved, sea-green enamel lid with a gold handle.
	coat(AQUA)
	stamp(4,0,[
		".......######",
		"......#ygggo#",
		".......#oo##",
		".....##########",
		"...##6555544443##",
		"..#65554444444332#",
		".#6554444444433321#",
		".#5544444443333321#",
		"#654444433333332211#",
		"#533333333333332211#",
		"####################"])
	coat(BRASS)
	stamp(4,9,["#655555555555555543#","#433333333333333321#"])
	rect(5,11,18,5,PEN)
	rect(6,11,16,5,"d78035" if occupied else "334452")
	rect(7,12,14,4,"f5ae44" if occupied else "52727b")
	if occupied: stamp(10,11,["..###..",".#ffy#.","#fwygg#","#fyggg#","#ygooo#"])
	stamp(6,14,["w6w..g..g.....6",".5goggggggggggo."])
	for x: int in [5,20]:
		stamp(x,11,["#5#","#5#","#4#","#3#","#2#"])
	# The glass signal bulb is mounted on the side away from the operator.
	stamp(1,4,[".###.","#643#","#434#","#432#",".#2#.",".#1#.",".#2#.",".#321#","..###"])
	stamp(2,6,["fyg","ygg","goo"] if occupied else ["aak","vvk","kkk"])
	return _keep(key)

func feeder(on: bool, pickup: bool) -> Texture2D:
	var key := 110+int(on)+2*int(pickup)
	if _objects.has(key): return _objects[key]
	begin(0,Pose.WATCH,Vector2i(26,22))
	coat(AQUA)
	stamp(4,0,[
		"..##############",
		".#65555555555443#",
		"#5444444444444332#",
		"#3333333333333221#",
		".#22222222222221#",
		".#65555555555432#",
		".#55554444444332#",
		".#44444444443332#",
		".#44333333333321#",
		"..#433333333321#",
		"...#3222222221#",
		"....#32222211#",
		".....########",
		".....#211111#",
		".....#1#..11#",
		".....###..###"])
	# Grain emblem, visible level marks and the second pickup light.
	stamp(10,4,["..g..",".ygy.","o.gog",".gyg.","ogggy",".ogy.","..g.."])
	stamp(7,5,["#t#","#t#","#u#"] if on else ["#k#","#a#","#k#"])
	stamp(16,5,["#y#","#g#","#o#"] if pickup else ["#k#","#v#","#k#"])
	coat(HONEY)
	stamp(1,14,[
		".######################",
		"#5322222222222222222331#",
		"#4221111111111111111221#",
		"#3222222222222222222221#",
		"#6555555555555555555542#",
		".#44444444444444444431#",
		".#22222222222222222211#",
		"..####################"])
	if on: stamp(3,14,["........66",".....gyg56ggo","..gog5gygyogogggy",".5yggygygo5ggoo5go5o"])
	else: stamp(5,16,["..g...gg....g","...o.......oo."])
	return _keep(key)

func nest(kind_id: int, last_night: bool, seconds: float) -> Texture2D:
	if kind_id not in [0,1,4,5,9]: return null
	var tick := fposmod(seconds,4.6)
	var tilt := 0
	if last_night:
		if tick<.14 or (tick>.34 and tick<.47): tilt=-1
		elif tick>.18 and tick<.28: tilt=1
	var key := kind_id*3+tilt+1
	if _objects.has(key): return _objects[key]
	begin(kind_id,Pose.WATCH,Vector2i(24,20))
	coat(HONEY)
	stamp(0,10,[
		"...5..4.......6..54",
		".#.3#654######44#3.64",
		".#53222221111122222445#",
		"#5411111111111111111321#",
		".#32#11111111111111221#"])
	if kind_id==9: coat(GLASS)
	elif kind_id==4: coat(TOAST)
	elif kind_id==1: coat(SHELL)
	elif kind_id==5: coat(ASH)
	else: coat(COLD)
	stamp(6+tilt,0,[
		".....###",
		"....#654#",
		"...#65554#",
		"..#6655543#",
		".#665555443#",
		".#665555443#",
		"#66555554432#",
		"#65555554432#",
		"#55555544432#"])
	stamp(6,9,[
		"#55555544432#",
		"#55554444332#",
		"#44444433321#",
		".#443333322#",
		".#333322221#",
		"..##222111#",
		"....######"])
	if kind_id==9:
		stamp(9+tilt,3,["......1.",".21...2","..2","...",".....11","....111","....221"])
		stamp(8,10,[".11.....",".21.....",".....21."])
	if kind_id==5: stamp(10+tilt,5,["...2","..5R5","..2R","r.2"])
	stamp(8+tilt,4,[".6","w.","6"])
	coat(HONEY)
	stamp(0,12,[
		".5..4...............4.5",
		"#6564..6.4....5.65.445#",
		"#34#655546654456654534#",
		".#3444544443444553442#",
		"..#23434343434434432#",
		"...##23333333232221#",
		".....#21122221111##",
		"......###########"])
	return _keep(key)
