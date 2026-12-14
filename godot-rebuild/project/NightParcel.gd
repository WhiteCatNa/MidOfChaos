extends RefCounted
## A held-over meteor belongs on the desk, not just in a notification.
## Keep the original fixture's feet, draw order, bounds and input target.
var _wood: Texture2D
var _item: Texture2D
var _parcel: Texture2D

func desk(art: RefCounted, key: int) -> Texture2D:
	var table: Texture2D=art.furniture(2)
	if key<0 or table==null:return table
	var stone: Texture2D=art.item(key)
	if not stone:return table
	if _wood==table and _item==stone and _parcel:return _parcel
	var original:=table.get_image()
	var gem:=stone.get_image()
	if not original or not gem or original.get_width()<22 or original.get_height()<25:return table
	# In the headless renderer get_image can alias the source texture.
	var top:Image=original.duplicate()
	var bounds:=gem.get_used_rect()
	if not bounds.has_area():return table
	# Set it down beside the open pages, borrowing the same cuts and
	# colours as the item in the basket. No new shadow on the floor.
	gem=gem.get_region(bounds)
	gem.resize(10,9,Image.INTERPOLATE_NEAREST)
	var pos:=Vector2i(0,2)
	top.blend_rect(gem,Rect2i(Vector2i.ZERO,gem.get_size()),pos)
	top.set_pixel(2,2,Color("e5bb62"))
	top.set_pixel(1,1,Color("e5bb62"))
	top.set_pixel(3,1,Color("e5bb62"))
	top.set_pixel(2,0,Color("e5bb62"))
	top.set_pixel(2,1,Color("fffadb"))
	_wood=table
	_item=stone
	_parcel=ImageTexture.create_from_image(top)
	return _parcel
