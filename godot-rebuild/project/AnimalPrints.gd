extends RefCounted
## Local prints live beside the player's landscape shots. They are never
## game progress, a reason to change a save, or a source of currency.
const Frames = preload("res://HerdFrames.gd")
const Pose = Frames.Pose
const PLACES := ["草地","鸡舍","畜棚"]
const SCENES := ["overworld","coop","barn"]
const NAMES := ["白鸡","鸭","牛","山羊","棕鸡","虚空鸡","兔","绵羊","猪","恐龙"]
const ORDER := [0,4,1,6,5,3,2,7,8,9]
enum Moment { DETAIL, FRIEND, NIGHT, SNAP }
const TITLES := ["小动作","认出我","晚安","随拍"]
const MAX_BYTES := 32 * 1024 * 1024
const MAX_EDGE := 3240
const SUFFIX := "牧场"
var folder := ""
var _roll := {}
var _pattern := RegEx.new()
var _root := ""

func _init(root: String) -> void:
	if root.is_absolute_path() and root == root.simplify_path():
		_root = root
		folder = root.path_join(SUFFIX)
	# Only this version's prints, never general screenshots, thumbnails or
	# file names entered by a player. The digest catches partial copies.
	_pattern.compile("^field1-([0-9]{14})-([0-9]{4})-([0-9])-([0-3])-([0-9]{1,9})-([0-9]{1,4})-([0-2])-([0-9]{1,2})-([0-9a-f]{16})[.]png$")

static func moment(pose: int) -> int:
	if pose in [Pose.NAP,Pose.DEEP]: return Moment.NIGHT
	if pose in [Pose.REACH,Pose.HAPPY]: return Moment.FRIEND
	if pose in [Pose.TILT,Pose.LOWER,Pose.GRAZE,Pose.CHEW,Pose.LEAN,Pose.NIBBLE]: return Moment.DETAIL
	return Moment.SNAP

static func caption(kind: int, pose: int) -> String:
	match pose:
		Pose.TILT: return "歪头听"
		Pose.LEAN: return "探出头"
		Pose.LOWER: return "低下头"
		Pose.GRAZE,Pose.NIBBLE,Pose.CHEW:
			if kind in [0,1,4,5]: return "啄两下"
			if kind == 8: return "拱拱草"
			return "嚼青草"
		Pose.NAP: return "打个盹"
		Pose.DEEP: return "睡得香"
		Pose.REACH: return "凑过来"
		Pose.HAPPY: return "眯起眼"
		Pose.BLINK: return "眨了眼"
		Pose.LEFT,Pose.RIGHT: return "走两步"
	return "静静看"

static func date(row: Dictionary) -> String:
	var d := int(row.day)
	var m := int(row.minute)
	return "第%d年  %s%d日  %02d:%02d  ·  %s" % [1+d/112,["春","夏","秋","冬"][(d/28)%4],1+d%28,m/60,m%60,PLACES[row.place]]

static func _linked(path: String) -> bool:
	var dir := DirAccess.open(path.get_base_dir())
	return dir != null and dir.is_link(path.get_file())

func _safe_folder() -> bool:
	return not folder.is_empty() and not _linked(_root) and not _linked(folder)

func _parse(file: String) -> Dictionary:
	if file.length()>78: return {}
	var bits := _pattern.search(file)
	if not bits or bits.get_string(0)!=file: return {}
	var row := {"name":file,"kind":int(bits.get_string(3)),"moment":int(bits.get_string(4)),
		"day":int(bits.get_string(5)),"minute":int(bits.get_string(6)),"place":int(bits.get_string(7)),
		"pose":int(bits.get_string(8)),"sum":bits.get_string(9)}
	if row.minute>=1440 or row.pose>=Pose.size() or moment(row.pose)!=row.moment: return {}
	if row.moment==Moment.NIGHT and (row.minute<1260 or row.place==0): return {}
	return row

static func _dimensions_ok(w: int, h: int) -> bool:
	return w>=48 and h>=32 and w<=MAX_EDGE and h<=MAX_EDGE and absi(2*w-3*h)<=5

func _source(row: Dictionary) -> FileAccess:
	var path := folder.path_join(row.name)
	if _linked(path): return null
	var f := FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<65 or f.get_length()>MAX_BYTES: return null
	f.big_endian = true
	if f.get_32()!=0x89504e47 or f.get_32()!=0x0d0a1a0a or f.get_32()!=13 or f.get_32()!=0x49484452: return null
	var w := f.get_32()
	var h := f.get_32()
	if not _dimensions_ok(w,h) or f.get_8()!=8 or f.get_8() not in [2,6]: return null
	f.seek(0)
	return f

static func _digest(bytes: PackedByteArray) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return hash.finish().hex_encode().left(16)

func image(row: Dictionary) -> Image:
	if not _safe_folder() or row.is_empty() or row != _parse(str(row.get("name",""))): return null
	var f := _source(row)
	if not f: return null
	var bytes := f.get_buffer(f.get_length())
	f.close()
	if bytes.is_empty() or _digest(bytes)!=row.sum: return null
	var photo := Image.new()
	if photo.load_png_from_buffer(bytes)!=OK: return null
	return photo

static func _slot(kind: int, shot: int) -> int:
	return kind*4+shot

# Framing a subject only needs that animal's stamps. Reopening the
# album always validates the latest saved print in every slot.
func scan(only_kind := -1) -> void:
	_roll.clear()
	if not _safe_folder() or not DirAccess.dir_exists_absolute(folder): return
	var names := DirAccess.get_files_at(folder)
	names.sort()
	names.reverse()
	for file: String in names:
		var row := _parse(file)
		if row.is_empty() or (only_kind!=-1 and row.kind!=only_kind): continue
		var slot := _slot(row.kind,row.moment)
		if not _roll.has(slot): _roll[slot]=[]
		_roll[slot].append(row)
	# Don't decode entire histories or allocate 40 large textures each time
	# the album opens. Validate older prints only as their pages are turned.
	for slot: int in _roll:
		var rows: Array = _roll[slot]
		var bad := 0
		for top: Dictionary in rows:
			var f := _source(top)
			if f and _digest(f.get_buffer(f.get_length()))==top.sum: break
			bad+=1
		if bad>0: _roll[slot]=rows.slice(bad)

func exposures(kind: int, shot: int) -> Array:
	return _roll.get(_slot(kind,shot),[])

func stamps(kind: int) -> int:
	var n := 0
	for i: int in 3:
		if not exposures(kind,i).is_empty(): n+=1
	return n

func total() -> int:
	var n := 0
	for i: int in ORDER: n+=stamps(i)
	return n

func keep(photo: Image, kind: int, pose: int, state: Dictionary) -> Dictionary:
	if not _safe_folder() or FileAccess.file_exists(_root) or FileAccess.file_exists(folder): return {}
	if not photo or photo.is_empty() or kind<0 or kind>=10 or pose<0 or pose>=Pose.size(): return {}
	if not state.get("day") is int or not state.get("scene_key") in SCENES: return {}
	var place := SCENES.find(state.scene_key)
	var minute := int(state.get("minute",-1))
	var day := int(state.day)
	if day<0 or day>999999999 or minute<0 or minute>=1440: return {}
	var img := photo
	if img.get_width()>MAX_EDGE and absi(2*img.get_width()-3*img.get_height())<=5:
		img=photo.duplicate()
		img.resize(MAX_EDGE,MAX_EDGE*2/3,Image.INTERPOLATE_NEAREST)
	if not _dimensions_ok(img.get_width(),img.get_height()): return {}
	if img.get_format() not in [Image.FORMAT_RGBA8,Image.FORMAT_RGB8]:
		img=img.duplicate()
		img.convert(Image.FORMAT_RGB8)
	var bytes := img.save_png_to_buffer()
	if bytes.is_empty() or bytes.size()>MAX_BYTES: return {}
	if DirAccess.make_dir_recursive_absolute(folder)!=OK or not _safe_folder(): return {}
	var stamp := Time.get_datetime_string_from_system(true).replace("-","").replace(":","").replace("T","")
	var prefix := "field1-"+stamp+"-"
	var ordinal := 0
	for file: String in DirAccess.get_files_at(folder):
		if file.begins_with(prefix) and not _parse(file).is_empty():
			ordinal=maxi(ordinal,int(file.substr(prefix.length(),4))+1)
	if ordinal>=10000: return {}
	var name := prefix + "%04d-%d-%d-%d-%d-%d-%d-%s.png" % [ordinal,kind,moment(pose),day,minute,place,pose,_digest(bytes)]
	var row := _parse(name)
	if row.is_empty(): return {}
	var dest := folder.path_join(name)
	var temp := dest+".%d-%d.part"%[OS.get_process_id(),Time.get_ticks_usec()]
	if FileAccess.file_exists(temp) or _linked(temp) or FileAccess.file_exists(dest) or _linked(dest): return {}
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if not f: return {}
	f.store_buffer(bytes)
	f.flush()
	var ok := f.get_error()==OK and f.get_position()==bytes.size()
	f.close()
	if not ok or FileAccess.file_exists(dest) or _linked(dest) or DirAccess.rename_absolute(temp,dest)!=OK:
		DirAccess.remove_absolute(temp)
		return {}
	return row
