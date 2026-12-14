extends SceneTree
const Paint := preload("res://OrchardInk.gd")
const Hit := preload("res://VillageTouch.gd")
var checks := 0
var failures := 0

func check(ok: bool, msg: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		if failures<8: printerr("ORCHARD_INK_FAIL ",msg)

func _initialize() -> void:
	var paint:=Paint.new()
	var touch:=Hit.new()
	var drawings:={}
	for quarter: int in 4:
		for type: int in 4:
			for fruit: bool in [false,true]:
				for cup: int in 3:
					var state:={"index":type,"tapped":cup>0,"sap_ready":cup==2,"fruit_ready":fruit}
					var tex:=paint.picture(quarter,state)
					check(tex.get_size()==Vector2(36,40),"same pixel grid")
					check(tex==paint.picture(quarter,state),"cached")
					var image:=tex.get_image()
					var sha:=image.get_data().hex_encode().sha256_text()
					check(not drawings.has(sha),"duplicate "+str(state))
					drawings[sha]=true
					var near:={"rect":Rect2(0,0,18,20),"texture":tex,"feet":Vector2(9,20),"orchard":Vector2(9,20)}
					check(touch._is_ink(near,Vector2(9,9)),"canopy centre")
					check(not touch._is_ink(near,Vector2(0,0)),"transparent corner")
					check(touch._is_ink(near,Vector2(13,17))==(cup!=0),"bowl in mask")
					var body:=near.duplicate()
					body.erase("orchard")
					body.rim=null
					var stack:Array[Dictionary]=[near,body]
					check(touch.tree_visible_at(stack,Vector2(9,9),near.feet).is_finite(),"own hat")
					body.erase("rim")
					check(not touch.tree_visible_at(stack,Vector2(9,9),near.feet).is_finite(),"front object wins")
	print("ORCHARD_INK states=",drawings.size()," checks=",checks," failures=",failures)
	quit(1 if failures else 0)
