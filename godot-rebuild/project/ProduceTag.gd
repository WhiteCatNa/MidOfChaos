extends "res://HerdSketch.gd"
## 18-pixel notice the same size as the interactive area. The empty
## circle in the centre is always reserved for the actual product.
const PAPER := ["263046","925136","c48441","f0b760","ffedb6","fff8d9"]
const SILVER := ["25344b","3d566c","6997a5","a4d5d5","e1f0dc","ffffed"]
const SUN := ["532c33","8a4825","d78325","ffbf37","ffe58a","ffffcc"]
const RING := [PAPER,SILVER,SUN]
var _shells: Dictionary={}
var _seals: Dictionary={}

func paper(rank:int)->Texture2D:
	var key:=clampi(rank,0,2)
	if _shells.has(key):return _shells[key]
	begin(0,Pose.WATCH,Vector2i(18,18))
	coat(RING[key])
	stamp(0,0,[
		"...111111111111...",
		".1166666666655511.",
		".1655555555555541.",
		"165555555555555541",
		"165555555555555541",
		"165555555555555541",
		"165555555555555541",
		"165555555555555541",
		"165555555555555541",
		"165555555555555541",
		"165555555555555541",
		"165555555555555541",
		"145555555555555531",
		"145555555555555531",
		".1455555555555531.",
		".1134444444444311.",
		"...111143341111...",
		".......1221......."])
	# Give pale whites of milk and eggs a warm ground.
	rect(3,3,12,12,"ffebbb")
	var t:=ImageTexture.create_from_image(image)
	_shells[key]=t
	return t

func seal(rank:int)->Texture2D:
	if rank<1 or rank>2:return null
	if _seals.has(rank):return _seals[rank]
	begin(0,Pose.WATCH,Vector2i(7,7))
	coat(RING[rank])
	stamp(0,0,[
		"...1...",
		"..161..",
		"1126511",
		"1666651",
		".12421.",
		"..131..",
		"...1..."] if rank==1 else [
		"...1...",
		"..151..",
		"1166511",
		"1655441",
		".14431.",
		".14131.",
		".11.11."])
	var t:=ImageTexture.create_from_image(image)
	_seals[rank]=t
	return t
