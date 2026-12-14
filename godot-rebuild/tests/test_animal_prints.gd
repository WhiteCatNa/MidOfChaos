extends SceneTree
## Bounded native PNGs only. Tests own their entire temporary photo tree.
const Prints = preload("res://AnimalPrints.gd")
const Pose = Prints.Pose
var checks := 0
var failures := 0
var place := OS.get_cache_dir().path_join("field-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
var station := place.path_join("photos")
var book := Prints.new(station)
var state := {"day":112,"scene_key":"barn","minute":1272.6}

func check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FIELD_PRINT_FAIL ",label)
	return ok

func _initialize() -> void:
	call_deferred("run")

func clean(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir): return
	for f: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)

func lay(path: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(path,FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()

func run() -> void:
	if not check(DirAccess.make_dir_recursive_absolute(place)==OK,"sandbox"): quit(1); return
	book.scan()
	check(not DirAccess.dir_exists_absolute(station) and book.total()==0,"reading an empty album creates nothing")
	var pic := Image.create(96,64,false,Image.FORMAT_RGBA8)
	pic.fill(Color("e0a960"))
	var extra := Image.create(100,100,false,Image.FORMAT_RGB8)
	for i: int in range(-1,Prints.Pose.size()+1):
		var valid := i>=0 and i<Prints.Pose.size()
		check(book.keep(pic,2,i,state).is_empty()!=valid,"pose limits %d"%i)
	var before := DirAccess.get_files_at(book.folder)
	check(before.size()==15,"one file per picture, no partials")
	book.scan()
	check(book.stamps(2)==3 and book.total()==3,"the fourth tab adds no quota")
	for code: int in [0,1,2,3]:
		var pile := book.exposures(2,code)
		check(pile.size()==[6,2,2,5][code],"classification %d"%code)
		for row: Dictionary in pile:
			var copy := book.image(row)
			check(copy!=null and copy.get_data()==pic.get_data(),"unchanged pixels")
			check(Prints.date(row)=="第2年  春1日  21:12  ·  畜棚","day label")
			check(not Prints.caption(2,row.pose).is_empty(),"caption")
	var file: Dictionary = book.exposures(2,0)[0]
	var path := book.folder.path_join(file.name)
	var bytes := FileAccess.get_file_as_bytes(path)
	var bad := file.duplicate()
	bad.name="../"+file.name
	check(book.image(bad)==null and book._parse(bad.name).is_empty(),"no relative path")
	bad=file.duplicate()
	bad.day=99
	check(book.image(bad)==null,"metadata must belong to this negative")
	check(book._parse(file.name+"\n").is_empty(),"exact file name")
	for attr: String in ["day","scene_key","minute"]:
		var missing := state.duplicate()
		missing.erase(attr)
		check(book.keep(pic,3,Pose.TILT,missing).is_empty(),"partial snapshot")
	check(book.keep(extra,3,Pose.HAPPY,state).is_empty(),"unexpected aspect")
	check(book.keep(pic,10,Pose.HAPPY,state).is_empty() and book.keep(pic,-1,Pose.HAPPY,state).is_empty(),"kind bounds")
	check(book.keep(pic,4,Pose.NAP,{"scene_key":"coop","day":1,"minute":1259}).is_empty(),"no early night stamp")
	check(book.keep(pic,4,Pose.DEEP,{"scene_key":"overworld","day":1,"minute":1260}).is_empty(),"no outdoor sleeping")
	check(DirAccess.get_files_at(book.folder)==before,"bad calls have no effect")
	for broken: PackedByteArray in [bytes.slice(0,24),extra.save_png_to_buffer(),bytes.slice(0,bytes.size()-1)]:
		lay(path,broken)
		check(book.image(file)==null,"invalid image skipped")
		book.scan()
		check(book.exposures(2,0).size()==5 and book.stamps(2)==3,"bad top image rolls back to a good print")
	lay(path,bytes)
	check(book.image(file)!=null,"restored externally")
	for kind: int in 10:
		for pose: int in [Pose.TILT,Pose.HAPPY,Pose.NAP]:
			for i: int in 2:
				check(not book.keep(pic,kind,pose,state).is_empty(),"repeat prints")
	var fresh := Prints.new(station)
	fresh.scan()
	check(fresh.total()==30,"all unique stamps")
	for kind: int in 10:
		check(fresh.stamps(kind)==3,"all three moments")
		for code: int in 3:
			check(fresh.exposures(kind,code).size()>=2,"old prints remain")
	for who: int in 10:
		fresh.scan(who)
		check(fresh.total()==3 and fresh.stamps(who)==3 and fresh.stamps((who+1)%10)==0,"only current subject at framing")
	fresh.scan()
	check(fresh.total()==30,"full book after framing")
	var after := DirAccess.get_files_at(book.folder)
	check(after.size()==75 and FileAccess.get_file_as_bytes(path)==bytes,"bursts never overwrite")
	var unrelated := station.path_join("潮间带-春.png")
	lay(unrelated,bytes)
	lay(book.folder.path_join("field1-broken.png"),bytes)
	fresh.scan()
	check(fresh.total()==30 and fresh.exposures(9,2).size()==2,"unrelated files ignored")
	var blocked := place.path_join("taken")
	lay(blocked,bytes)
	check(Prints.new(blocked).keep(pic,2,Pose.NAP,state).is_empty() and FileAccess.get_file_as_bytes(blocked)==bytes,"unwritable album does not replace a file")
	check(Prints.new("test").keep(pic,2,Pose.NAP,state).is_empty(),"no relative store")
	clean(book.folder)
	clean(station)
	clean(place)
	print("ANIMAL_PRINTS checks=",checks," failures=",failures)
	quit(int(failures>0))
