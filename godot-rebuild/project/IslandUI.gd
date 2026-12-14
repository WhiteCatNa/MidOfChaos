extends RefCounted
## Pixel-cut enamel and carved-wood frames, shared by HUD and menus. The
## generated nine-slices are cached per UI, independent of viewport scale.
const DEEP := Color("172738")
const SKY := Color("a7e6db")
const CREAM := Color("fff0cc")
const HONEY := Color("ffd57a")
const PEACH := Color("ffa274")
const MINT := Color("b0e486")
const BRONZE := Color("cd8852")
const PAPER := Color("f3daab")
const STROKE := Color("4e3030")
var _frames: Dictionary = {}
var _pictures: Dictionary = {}

func clear() -> void:
	_frames.clear()
	_pictures.clear()

static func _cut(img: Image, inset: int, cut: int, color: Color) -> void:
	# Two-screen-pixel steps with a crisp corner. Avoid antialiasing even at 1x.
	var w := img.get_width() - 2 * inset
	for y: int in range(w):
		var r := maxi(0, cut - mini(y, w - 1 - y))
		var off := (r + 1) / 2 * 2
		img.fill_rect(Rect2i(inset + off, inset + y, w - off * 2, 1), color)

func frame(kind: String, px := 12, py := 8) -> StyleBoxTexture:
	var key := "%s|%d|%d" % [kind, px, py]
	if _frames.has(key): return _frames[key]
	var img := Image.create(32,32,false,Image.FORMAT_RGBA8)
	var dark := Color("192434")
	var fill := Color("193643f6")
	var line := Color("c78c50")
	var gold := Color("ffda87")
	var edge := Color("315062")
	var depth := 12
	match kind:
		"modal":
			dark = Color("182536")
			line = Color("8d523d")
			gold = Color("ffd68d")
			edge = Color("a76a4e")
			fill = Color("f8e2b7")
		"book":
			dark = Color("472d30")
			line = Color("91603f")
			gold = Color("ffe49a")
			edge = Color("cf985e")
			fill = Color("ffefcb")
		"focus":
			line = Color("1e6372")
			edge = Color("df802e")
			fill = Color("fff0ad")
		"press","key","key_glow","primary","primary_glow","off":
			# face, upper bevel, lower bevel, border
			var dyes: Array = {
				"key":["edc385","ffe8ad","c58850","6b3e36"],
				"key_glow":["ffe599","fff4ca","f2a74b","864021"],
				"press":["1b424e","132836","6c9992","132433"],
				"primary":["225165","6ea4a1","162f40","122334"],
				"primary_glow":["306f72","8edcc4","183e4c","142f3b"],
				"off":["d9c5a3","e6d5b6","c0a382","987c62"]
			}[kind]
			fill = Color(dyes[0])
			gold = Color(dyes[1])
			edge = Color(dyes[2])
			dark = Color(dyes[3])
			line = Color("fbc970") if kind.begins_with("primary") else fill
			depth = 10
		"seal":
			dark = Color("603537")
			fill = Color("263f50")
			gold = Color("ffcf77")
			line = Color("a85c3c")
			edge = Color("2a6571")
		"tile","slot":
			line = Color("688079") if kind == "slot" else Color("be8553")
			edge = Color("284655") if kind == "slot" else Color("e9b97b")
			fill = Color("eac58d") if kind == "slot" else Color("f6d59f")
		"nav":
			line = Color("cf8c52")
			fill = Color("254657")
		"hover":
			line = Color("fff0a4")
			fill = Color("31676c")
			edge = Color("488488")
		"dock":
			line = Color("ba7845")
			edge = Color("643f39")
			fill = Color("3c343a")
		"quiet","message":
			fill = Color("132e3bd9") if kind == "quiet" else Color("183442f5")
			line = Color("41636ad9") if kind == "quiet" else Color("d29b60")
			gold = Color("91b1a6") if kind == "quiet" else gold
			edge = fill
			depth = 8
	var small := kind in ["tile","slot","focus","quiet","message"]
	var c := 4 if small else 8
	_cut(img,0,c,dark)
	_cut(img,2,maxi(2,c-2),line)
	if kind in ["press","key","key_glow","primary","primary_glow","off"]:
		_cut(img,3,4,edge)
		img.fill_rect(Rect2i(5,4,22,22),fill)
		img.fill_rect(Rect2i(4,7,24,17),fill)
		img.fill_rect(Rect2i(6,4,20,2),gold)
		img.fill_rect(Rect2i(5,6,2,19),gold.lerp(fill,.3))
		img.fill_rect(Rect2i(6,25,20,1),fill.lerp(edge,.4))
		if kind == "press":
			img.fill_rect(Rect2i(6,5,20,3),gold)
			img.fill_rect(Rect2i(6,26,20,2),fill)
		if kind.begins_with("primary"):
			for x: int in [5,25]:
				img.fill_rect(Rect2i(x,7,2,2),line)
				img.fill_rect(Rect2i(x,23,2,2),line)
	elif small:
		_cut(img,3,2,edge)
		_cut(img,4,1,fill)
		if kind in ["slot","tile","focus"]:
			img.fill_rect(Rect2i(6,4,20,2), Color("ffefb9") if kind == "focus" else Color("f4d39e"))
			img.fill_rect(Rect2i(6,26,20,2), Color("e5a958") if kind == "focus" else Color("d7a473"))
		if kind == "focus":
			for x: int in [3,25]:
				for y: int in [3,25]:
					img.fill_rect(Rect2i(x,y,4,4),Color("17616c"))
					img.fill_rect(Rect2i(x+1,y+1,2,2),Color("fff5ad"))
	else:
		_cut(img,3,4,gold)
		_cut(img,4,4,edge)
		_cut(img,6,2,fill)
		if kind in ["modal","book"]:
			img.fill_rect(Rect2i(8,6,16,2),Color("fff1c7"))
			img.fill_rect(Rect2i(8,24,16,2),Color("e6b77e"))
			if kind == "modal":
				# Bound paper between two indigo end strips.
				for x: int in [5,23]:
					img.fill_rect(Rect2i(x,6,4,20),Color("255165"))
					img.fill_rect(Rect2i(x+1,6,1,20),Color("54847f"))
				for x: int in [9,22]: img.fill_rect(Rect2i(x,9,1,14),Color("c89460"))
		for x: int in [6,24]:
			for y: int in [6,24]:
				img.fill_rect(Rect2i(x-2,y,6,2),edge)
				img.fill_rect(Rect2i(x,y-2,2,6),edge)
				img.fill_rect(Rect2i(x,y,2,2),gold)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	for side: int in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		sb.set_texture_margin(side,depth)
		sb.set_content_margin(side, px if side == SIDE_LEFT or side == SIDE_RIGHT else py)
	_frames[key] = sb
	return sb

func ring() -> StyleBoxTexture:
	if _frames.has("key-ring"): return _frames["key-ring"]
	var img := Image.create(32,32,false,Image.FORMAT_RGBA8)
	_cut(img,0,8,Color("753c29"))
	_cut(img,1,7,Color("ffbe3c"))
	_cut(img,3,5,Color.TRANSPARENT)
	for a: int in [4,24]:
		for b: int in [4,24]:
			img.fill_rect(Rect2i(a,b,4,4),Color("ffdd6d"))
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	for side: int in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		sb.set_texture_margin(side,9)
		sb.set_expand_margin(side,3)
		sb.set_content_margin(side,0)
	_frames["key-ring"] = sb
	return sb

func icon(kind: String) -> Texture2D:
	if _pictures.has(kind): return _pictures[kind]
	var img := Image.create(16,16,false,Image.FORMAT_RGBA8)
	var pattern: Array
	var palette := {"k":DEEP,"a":Color("4c959c"),"t":SKY,"h":HONEY,"w":CREAM,"r":Color("d25137"),"b":BRONZE,"u":Color("527183"),"l":Color("ffa550"),"s":Color("a25738")}
	match kind:
		"tide":
			pattern = [
				"................","........h.......","....h.......h...",".......hhh......",
				"......hwwwh.....","..h..hwwwwwh..h.",".....hwwwwwh....","....ttttttttt...",
				".ttt..aaa....tt.","....aa...aaaa...","..ww..ttt...ww..","....aa...aaa....",
				".aa....tt...aaa.","....tt....tt....","................","................"]
		"book":
			pattern = [
				"................","......kkkkkk....","..kkkkhhhhhbk...",".khwwwhhhhbbkk..",
				".khwsssssssbak..",".khshhhhhhhsak..",".khshttttahsak..",".khshtwhhahsak..",
				".khshaaaaahsak..",".khshhhhhbhsak..",".khssssssssbak..",".kbbbbbbbbwttk..",
				".kwwwwwwwwwwhk..","..kkkkkkrrkkk...","........rr......","........r......."]
		"map":
			pattern = [
				"................",".........hh.....","...hh..hhwwhh...",".hhwwhhwwaatwhh.",
				".hwatwhwtaatwwh.",".hwaathwttwrrwh.",".hwtwwhwwtrrrwh.",".hwwwhhwbbwkrth.",
				".hwtbbhbwwhwtth.",".hwbwthwtttwwah.",".hwwtthwtaaahwh.",".hwahwhwtwwhhhh.",
				".hhwwhhwwhh..hh.","...hh..hh.......","................","................"]
		"basket":
			pattern = [
				"................",".....kkkkkk.....","....khbbbbhk....","...khbkkkkbhk...",
				"...khk.aa.khk...","...kbkaattaakbk.",".kkkkkkttkkkkkk.","khhhhhhhhhhhhhhk",
				".kssssssssssssk.",".kbbhhbbhhbbhbk.",".khhbbhhbbhhbbk.","..kbhhbbhhbbhk..",
				"..khbbhhbbhhbk..","..kbbbbbbbbbbk..","...kkkkkkkkkk...","................"]
		"moon":
			pattern = [
				"................","......hh........","....hhwh.....h..","...hwwh.....hhh.",
				"..hwwhh......h..","..hwwhh.........",".hhwwhh...w.....",".hwwwwhh........",
				".hhwwwwhh.......","..hwwwwwwhhhhhh.","..hhwwwwwwwwhh..","...lhhwwwwhhh...",
				"....llhhhhhl....","......lll.......","................","................"]
		"compass":
			pattern = [
				".......h........","......hwh.......","....hhhhhhlh....","...hwkkukkwkh...",
				"..hwkkkukrrkhl..","..hkkkuurrkkkl..",".hwkkkurrukkwhl.","hwhuuurwwuuuuhhl",
				".hwkkuwwukkwhhl.","..hkkwwuukkklh..","..hhwwkukkkwhl..","...hwkkukkwhl...",
				"....hhhhhhhl....","......hhh.......",".......l........","................"]
		"ship":
			pattern = [
				".......rrrrr....",".......hrr......","......wh........",".....wwh.w......",
				"....wwwh.ww.....","...wwwwh.ww.....","..wwwwwh.www....",".wwwwwwh.wwww...",
				"...hhhhhhhhhh...","..bbbbbbbbbbbbb.","...rssssrssssr..","....brrrbrrrb...",
				".tt...tttt..ttt.","...ttt...ttt....","....aa...aa.....","................"]
		"bell":
			pattern = [
				"......kkkk......",".....khhhhk.....",".....kbkkbk.....",".....khhhhk.....",
				"....khwhhhbk....","...khwwhhhlbk...","...khwhhhhllk...","...khwhhhhllk...",
				"...khhhhhhllk...","..klhhhhhhlblk..",".kwhhhhhhhhhhbk.",".kbbbbbbbbbbbbk.",
				"..kkkkkkkkkkkk..","......khhk......",".......kk.......","................"]
		"paw":
			pattern = [
				"................","....kk...kk.....","...khhk.khhk....","...kwhk.kwhk....",
				".kkkllk.kllkkk..","khhkkk...kkkhhk.","kwhk..kkk..kwhk.","kllk.khhhk.kllk.",
				".kk.kwhhhhk.kk..","...kwhhhhhhk....","..kwhhhhhhhhk...","..khhhhhlhhhk...",
				"..klhlkkklhlk...","...kkk...kkk....","................","................"]
		"camera":
			pattern = [
				"................","......kkkk......","..kk.khwwhk.kk..",".khhkhbbbbkhhhk.",
				"kwhhhhhhhhhhhhwk","khbssshhhhssrshk","kbssskwttwksssbk","kbuukwatatwkuubk",
				"khauktaawutkuahk","kbuuktawuutkuubk","kbsskwtuuawkbbsk","ksbbskwttwksbbsk",
				"khhhhhkkkkhhhbhk",".kbbhbbbbbbhbbk.","..kkkkkkkkkkkk..","................"]
		"coin":
			pattern = [
				"................","......bbbb......","....bhhhhhbs....","...bhwwhhhbbs...",
				"..bhwhhhhhlhbs..","..bwhhsssslhbs..",".bhwhhskkblhlbs.",".bhwhbskkblhlbs.",
				".bhhhblbbblhlbs.",".blhhlllllhhlbs.","..blhhhhhhlbbs..","..sbllllllbbs...",
				"...sbbbbbbbs....",".....sssss......","................","................"]
		_:
			pattern = [
				"................","................",".......t........","......ttt.......",
				"......twt.......",".....twhwt......","...ttwhhhwtt....",".tttwhhhhhtttt..",
				"...ttwhhhwtt....",".....twhwt......","......twt.......","......ttt.......",
				".......t........","................","................","................"]
	for y: int in range(pattern.size()):
		var row: String = pattern[y]
		for x: int in range(mini(16,row.length())):
			if palette.has(row[x]): img.set_pixel(x,y,palette[row[x]])
	img.resize(32,32,Image.INTERPOLATE_NEAREST)
	var texture := ImageTexture.create_from_image(img)
	_pictures[kind] = texture
	return texture

func nav_button(button: Button, kind: String) -> void:
	button.icon = icon(kind)
	button.add_theme_constant_override("h_separation", 8)
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", HONEY)
	button.add_theme_color_override("font_pressed_color", HONEY)
	button.add_theme_stylebox_override("normal", frame("nav",12,8))
	button.add_theme_stylebox_override("hover", frame("hover",12,8))
	button.add_theme_stylebox_override("pressed", frame("message",12,8))
