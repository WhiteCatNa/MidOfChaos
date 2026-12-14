extends "coast_journey.gd"
## Test only actual door, seat, invitation, replay and save calls. Use the
## independent Main test to drive the visible guest picker and short film.
func show_people() -> Dictionary:
	var known:={}
	for person:Dictionary in game.bridge.journal_data().people:
		known[person.id]=person.relation
	return known

func scenario()->void:
	var api:Object=game.bridge
	var doors:=0
	for p:Dictionary in snap().places:
		if p.key=="movie":doors+=1
	if not check(doors==1 and api.has_method("confirm_movie"),"cinema reachable from the live map"):return
	var before:=snap()
	var people:=show_people()
	var entrance:=place("movie")
	var q:=walk(entrance)
	check(q.title=="影院" and q.verb=="进门","honest entrance verb")
	if not await go("movie","movie"):return
	check(snap().scene_name=="影院" and snap().player==Vector2(80,72),"theater spawn")
	check(not api.confirm_movie(0,0).ok,"no invitation at the entry")
	var seat:=place("movie_seat")
	check(walk(seat).verb=="邀约","available invitation")
	var old:Dictionary=api.interact_player()
	if not check(old.ok and old.kind=="movie_offer" and not old.replay and old.token>0,"no automatic guest"):return
	check(old.title=="春汛纪" and old.season==0 and old.guests.size()==17,"right film and in-town roster")
	var ids:=[]
	for g:Dictionary in old.guests:
		check(not ids.has(g.id) and g.id>=0 and g.id<=17 and g.id!=9 and not str(g.name).is_empty(),"present neighbour "+str(g))
		ids.append(g.id)
	check(ids.has(0) and ids.has(17),"both ends of the roster")
	check(show_people()==people and not snap().movie_today,"opening does not collect social rewards")
	api.close_interaction()
	check(not api.confirm_movie(old.token,2).ok,"closing cancels the offer")
	var offer:Dictionary=api.interact_player()
	check(not api.confirm_movie(old.token,2).ok,"superseded ticket")
	check(not api.confirm_movie(offer.token,9).ok,"out of season")
	for id:int in [-1,28,27,9223372036854775807]:
		offer=api.interact_player()
		check(not api.confirm_movie(offer.token,id).ok,"only invited IDs are allowed")
	check(show_people()==people and not snap().movie_today,"failed requests are free")
	offer=api.interact_player()
	walk(Vector2(80,72))
	check(not api.confirm_movie(offer.token,2).ok,"too far from seat")
	walk(seat)
	offer=api.interact_player()
	if not check(api.save_game().ok and api.load_game().ok,"load while at cinema seat"):return
	check(not api.confirm_movie(offer.token,2).ok and not snap().movie_today,"load invalidates open ticket")
	offer=api.interact_player()
	var ticket:Dictionary=api.confirm_movie(offer.token,2)
	if not check(ticket.ok and ticket.kind=="movie_show" and ticket.guest_id==2 and not ticket.replay,"chosen guest only"):return
	check(ticket.guest_name=="小林" and ticket.title=="春汛纪" and ticket.gain==8,"cinema ticket from core")
	check(snap().movie_today and snap().movie_guest==2 and snap().money==before.money,"no unannounced cost")
	check(snap().prompt.verb=="重看" and show_people().get(2)==8,"met and journaled")
	check(not api.confirm_movie(offer.token,2).ok,"spent token")
	offer=api.interact_player()
	if not check(offer.replay and offer.guests.size()==1 and offer.guests[0].id==2,"same-day repeat keeps guest"):return
	check(not api.confirm_movie(offer.token,0).ok,"may not switch guest on a replay")
	offer=api.interact_player()
	ticket=api.confirm_movie(offer.token,2)
	check(ticket.ok and ticket.replay and ticket.gain==0 and show_people().get(2)==8,"replay is free of rewards")
	check(api.save_game().ok and api.load_game().ok,"save watched film")
	offer=api.interact_player()
	check(offer.replay and snap().movie_guest==2 and show_people().get(2)==8,"same day survives reload")
	api.close_interaction()
	if not await back():return
	check(snap().player.distance_to(entrance)<32.0 and snap().prompt.title!="影院","exit on street away from prompt")
	if not await night():return
	if not await go("movie","movie"):return
	check(not snap().movie_today and snap().movie_guest==-1,"the new day has its own invitation")
	walk(place("movie_seat"))
	offer=api.interact_player()
	ticket=api.confirm_movie(offer.token,0)
	check(ticket.ok and ticket.guest_id==0 and ticket.gain==8,"new day new guest")
	check(show_people().get(2)==8 and show_people().get(0)==8,"separate journal entries")
