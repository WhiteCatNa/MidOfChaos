extends "coast_journey.gd"
## Four real premieres, four same-day replays, 84 trips home to sleep.
## Every transition uses a seat, keys and the game's own calendar.
const Lines=preload("res://CinemaLines.gd")
const TITLES:=["春汛纪","伏旱灯","秋潮声","冬网影"]
const PEOPLE:=[2,9,7,1]

func watch(month:int,choice:int)->bool:
	var id:int=PEOPLE[month]
	var before:=snap()
	var d:Node=game._audio_director
	check(d._channels.music.target=="night" and d._channels.ambience.target.is_empty(),"piano in the lobby")
	await key(KEY_E)
	var offer:RefCounted=game.ui._cinema_visit
	if not check(offer!=null and offer.ticket.title==TITLES[month],"seasonal bill"):return false
	if choice==0:
		if not check(offer.choices.size()==(18 if month==1 else 17) and not offer.ticket.replay,"new roster"):return false
		var at:=-1
		for j:int in offer.ticket.guests.size():
			var person:Dictionary=offer.ticket.guests[j]
			if person.id==id:at=j
			if person.id==9:check(month==1,"summer painter")
		if not check(at>=0,"guest present"):return false
		for j:int in at:await key(KEY_RIGHT)
		await key(KEY_ENTER)
		if not check(at==offer.selected and offer.confirm.has_focus(),"chosen person"):return false
	else:
		check(offer.ticket.replay and offer.ticket.guests.size()==1 and offer.ticket.guests[0].id==id,"repeat with one person")
	await key(KEY_ENTER)
	var film:Control=game.ui._screening
	if not check(is_instance_valid(film) and film.ticket.guest_id==id and film.ticket.season==month,"film and face"):return false
	check(film.ticket.gain==(8 if choice==0 else 0),"gain once per day")
	var score:String="film_"+["spring","summer","autumn","winter"][month]
	if not check(d._channels.music.target==score and d._streams.has(score),"seasonal music "+score):return false
	var stream:AudioStreamWAV=d._streams[score]
	var duration:int=40 if month==3 else 36
	check(stream.stereo and stream.mix_rate==32000 and absf(stream.get_length()-duration)<.002,"full score "+score)
	check(stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and stream.loop_begin==0 and abs(stream.loop_end-duration*32000)<=1,"loop "+score+" "+str(stream.loop_mode)+" "+str(stream.loop_end))
	for k:int in 24:d._process(.1)
	var channel:Dictionary=d._channels.music
	check(channel.current==score and channel.player.playing and channel.player.stream==stream and is_equal_approx(channel.player.pitch_scale,1.),"playing unpitched "+score)
	var starts:int=channel.starts
	for j:int in 4:
		game._refresh(false)
		check(channel.target==score and channel.starts==starts,"no restart between reels")
		if not check(film.stage==j and film.caption.text==Lines.caption(month,id,j,choice),"shot and dialogue"):return false
		var first:=hash(film.artist.img.get_data())
		film._process(.23)
		check(hash(film.artist.img.get_data())!=first,"moving cels")
		if j==3:
			check(film.face.visible and film.face.texture!=null and film.ticket.guest_name in film.guest.text,"guest resolves")
		await key(KEY_2 if j==0 and choice==1 else KEY_1)
	check(d._channels.music.target=="night","lobby music after exit")
	check(game.ui._screening==null and not game.ui.is_modal_open(),"credits close")
	check(snap().movie_today and snap().movie_guest==id and snap().minute==before.minute and snap().money==before.money,"no further state change")
	print("CINEMA_DAY ",snap().day+1," ",offer.ticket.title," ",id," track ",choice)
	return true

func scenario()->void:
	for month:int in 4:
		if not check(snap().season==month and snap().day==28*month,"calendar transition"):return
		if not await go("movie","movie"):return
		if not check(walk(place("movie_seat")).verb=="邀约","reach a new show"):return
		if not await watch(month,0):return
		if not await watch(month,1):return
		if not await back():return
		if month<3:
			for day:int in 28:
				if not await night():return
