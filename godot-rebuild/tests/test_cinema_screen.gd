extends "coast_journey.gd"
## A regular life, an invitation by keyboard and an entire screening by
## both keyboard and mouse. No relationship or time assignments.
const Lines=preload("res://CinemaLines.gd")

func relation(id:int)->int:
	for person:Dictionary in game.bridge.journal_data().people:
		if person.id==id:return person.relation
	return 0

func scenario()->void:
	if not await go("movie","movie"):return
	var normal:Color=game.ui._shade.color
	if not check(walk(place("movie_seat")).verb=="邀约","cinema seat"):return
	await key(KEY_E)
	var offer:RefCounted=game.ui._cinema_visit
	if not check(offer!=null,"ticket available"):return
	await key(KEY_RIGHT)
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	if not check(offer.selected==2 and offer.confirm.has_focus() and not snap().movie_today,"select only"):return
	var before:=snap()
	await key(KEY_ENTER)
	var film:Control=game.ui._screening
	if not check(is_instance_valid(film) and game.ui.modal_kind()=="movie_show","projection visible"):return
	check(snap().movie_today and snap().movie_guest==2 and relation(2)==8,"one invitation to Lin")
	check(film.ticket.guest_name=="小林" and film.ticket.gain==8,"right guest")
	check(film.stage==0 and film.left.has_focus() and film.caption.text==Lines.OPENING[0],"opening choice")
	check(film.picture.get_size()==Vector2(240,96),"native cels")
	check(game.ui._shade.color.a==1.0 and not game.ui._notice.visible,"uninterrupted projection")
	check(not film.face.visible and not film.guest.visible,"no premature coda")
	var start:=int(film.frame_no)
	for j:int in 6:
		film._process(.05)
		game._physics_process(.05)
		game._pump_toast_queue()
	check(film.frame_no!=start and snap().minute==before.minute,"only film time advances")
	check(not game.ui._notice.visible and not game._toast_queue.is_empty(),"achievement held for exit")
	await key(KEY_SPACE)
	if not check(film.paused and "继续" in film.toggle.text,"pause"):return
	var at:=int(film.frame_no)
	var stamp:int=hash(film.artist.img.get_data())
	var sound:Node=game._audio_director
	check(sound._paused,"music also paused")
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	film._process(.23)
	check(film.suspended and int(film.frame_no)==at,"focus loss freezes film")
	game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not film.suspended and film.paused and sound._paused,"manual pause survives focus return")
	await key(KEY_Q)
	if not check(game.ui.progress_guard_kind()=="quit" and film.suspended,"quit over showing"):return
	await key(KEY_ESCAPE)
	check(game.ui.modal_kind()=="movie_show" and film.paused and sound._paused,"cancel does not unpause")
	film._process(.2)
	check(film.frame_no==at and hash(film.artist.img.get_data())==stamp,"frame remains held")
	await key(KEY_SPACE)
	check(not film.paused and not sound._paused,"resume")
	await key(KEY_Q)
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(film.suspended and sound._paused,"quit guard survives focus cycle")
	await key(KEY_ESCAPE)
	check(not film.suspended and not sound._paused,"resume after guard")
	await key(KEY_RIGHT)
	check(film.right.has_focus(),"arrow focus")
	await key(KEY_E)
	if not check(film.stage==1 and film.track==1 and "围巾" in film.caption.text,"look back at the pier"):return
	await key(KEY_2)
	check(film.stage==1 and film.track==0 and "船票" in film.caption.text,"change viewpoint")
	await key(KEY_KP_ENTER)
	check(film.stage==2 and film.track==0 and "书包" in film.caption.text,"finish")
	await key(KEY_ENTER)
	check(film.stage==3 and film.caption.text==Lines.SPRING[2][0],"ticket-specific reply")
	check(film.face.visible and film.face.texture!=null and "+8" in film.guest.text,"portrait and actual points")
	await click(film.right)
	check(film.stage==0 and film.caption.text==Lines.OPENING[0],"replay opening by mouse")
	await click(film.right)
	await click(film.left)
	await click(film.left)
	check(film.stage==3 and film.track==1 and film.caption.text==Lines.SPRING[2][1],"second track by mouse")
	check(relation(2)==8 and snap().minute==before.minute,"no extra credit and no lost time")
	await click(film.left)
	if not check(not game.ui.is_modal_open() and game.ui._screening==null and game.ui._shade.color==normal,"leave and restore normal shade"):return
	# Earlier messages may be queued. The cinema entry
	# must be delivered exactly once after leaving them intact.
	var seen:=[]
	var previous:=""
	for i:int in 260:
		game._process(.1)
		game.ui._process(.1)
		var current:String=game.ui._notice_text.text if game.ui._notice.visible else ""
		if current!=previous and not current.is_empty():seen.append(current)
		previous=current
		if game._toast_queue.is_empty() and current.is_empty():break
	check(seen.count("成就：影院")==1,"achievement displayed once after exit "+str(seen))
	check("成就：恐龙" not in seen,"no animal achievements on a cinema trip")
	await key(KEY_E)
	offer=game.ui._cinema_visit
	if not check(offer!=null and offer.ticket.replay and offer.confirm.has_focus(),"repeat only"):return
	await key(KEY_ENTER)
	film=game.ui._screening
	if not check(is_instance_valid(film) and film.ticket.replay and film.ticket.gain==0,"replay ticket"):return
	await key(KEY_1)
	await key(KEY_1)
	await key(KEY_1)
	check(film.stage==3 and "好感" not in film.guest.text and relation(2)==8,"no repeat credit label")
	await click(film.toggle)
	check(film.paused and sound._paused,"pause by mouse")
	await key(KEY_ESCAPE)
	check(not game.ui.is_modal_open() and not sound._paused and game.ui._screening==null,"exit while paused")
	check(before.player==snap().player and before.minute==snap().minute,"leave in the same spot")
	if not await back():return
