extends "coast_journey.gd"
## Net changes are tested independently of slot order. The second half
## walks an ordinary coop route and observes the real player controls.
const Ribbon=preload("res://GatherRibbon.gd")
var ribbon:RefCounted

func sample(id:int,n:int,quality:int=0)->Dictionary:
	return {"id":id,"count":n,"name":"鸡蛋" if id==1 else "新鲜果子","icon":2+id,
		"quality":quality,"quality_name":["普通","银星","金星","砗磲星"][quality]}

func changed(first:Array,second:Array)->Array[Dictionary]:
	return Ribbon.incoming(Ribbon.basket(first),Ribbon.basket(second))

func arithmetic()->void:
	for q:int in 4:
		var base:=sample(1,3,q)
		var other:=sample(2,12,3-q)
		check(changed([base,other],[other,base]).is_empty(),"swap")
		check(changed([base],[sample(1,1,q),sample(1,2,q)]).is_empty(),"split")
		check(changed([sample(1,1,q),sample(1,2,q)],[base]).is_empty(),"coalesce")
		check(changed([base],[sample(1,1,q)]).is_empty(),"ship")
		for next:int in 4:
			var added:=sample(1,1,next)
			var growth:=changed([base,other],[added,other,base])
			check(growth.size()==1 and growth[0].count==1 and growth[0].quality==next,"real tier")
			check(growth[0].grade==(added.quality_name if next else ""),"tier name")
			check(changed([base],[sample(1,3,next)]).is_empty(),"regrade")
		var mixed:=changed([base],[sample(1,4,q),sample(1,3,(q+1)%4)])
		check(mixed.size()==2 and mixed[0].count+mixed[1].count==4,"mixed additions")
	var count:=changed([sample(1,4,1)],[sample(1,6,2)])
	check(count.size()==1 and count[0].count==2 and count[0].grade=="","mixed turnover displays only verified net")
	check(changed([],[null,[],42,{},sample(0,2),sample(1,0),{"id":1,"count":-1}]).is_empty(),"ignore unfilled slots")
	var pair:=Ribbon.new()
	var batch:=changed([],[sample(1,1,1),sample(2,3,2),sample(3,1)])
	pair.receive(batch,0)
	check(pair.lines.size()==2 and pair._extra==1,"honest overflow count")
	pair.clear()
	var egg:=changed([],[sample(1,2,1)])
	pair.receive(egg,1)
	pair.advance(.1)
	pair.receive(egg,2)
	check(pair.lines.size()==1 and pair.lines[0].count==4 and egg[0].count==2,"same grade adds without mutating input")
	pair.receive(changed([],[sample(1,1,2)]),3)
	check(pair.lines.size()==2 and pair._chain==3 and pair.lines[1].count==4,"different tiers stay distinct")
	pair.advance(.9)
	pair.receive(egg,0)
	check(pair.lines.size()==1 and pair.lines[0].count==2,"independent pickup")
	pair.advance(1.5)
	check(pair.lines.is_empty() and pair.layout().is_empty(),"cleanup")
	var keep:Array[Rect2]=[Rect2(0,0,50,45),Rect2(52,23,110,72),Rect2(135,100,40,60)]
	var room:=Rect2(0,0,200,200)
	var test:=Rect2(70,45,90,32)
	var corner:=Ribbon.place(test,room,keep)
	test.position=corner
	check(room.encloses(test) and Ribbon.place(test,room,keep)==corner,"resting origin")
	for r:Rect2 in keep:check(not test.intersects(r),"no overlap with reserved areas")
	var blocked:Array[Rect2]=[room]
	test.position=Ribbon.place(test,room,blocked)
	check(room.encloses(test),"fully occupied fallback stays inside screen")

func observe(_name:String)->void:
	await process_frame

func settle()->void:
	# Finish the doorway fade without advancing the world clock.
	for j:int in 10:game._process(.08)

func scenario()->void:
	arithmetic()
	if not await go("coop","coop"):return
	ribbon=game.world_view._pickups
	# Step only visual time to make the quick-pick and fade thresholds
	# deterministic on slower machines. World state still uses normal input.
	game.set_process(false)
	settle()
	var before:=snap()
	var rows:Array=snap().husbandry.animals
	if not check(rows.size()>=5,"normal coop"):return
	for i:int in 5:
		var a:Dictionary=rows[i]
		if not check(walk(a.pos).kind==35 and a.can_collect,"reach "+a.name):return
		await key(KEY_E)
		if not check(not ribbon.lines.is_empty(),"pickup "+str(i)):return
		var row:Dictionary=ribbon.lines[0]
		check(row.name==a.product_name and row.count==1 and row.quality==a.quality,"committed product and grade")
		check(ribbon.lines.size()==mini(2,i+1),"at most two")
		check(ribbon._chain==(i+1 if i>=2 else 0),"only one counter")
		check(game.world_view._popups.is_empty(),"no duplicate old labels")
		game.world_view.advance_time(.19)
		await observe("coop"+str(i))
	check(snap().inventory!=before.inventory,"actually collected")
	game.world_view.advance_time(1.6)
	check(ribbon.lines.is_empty(),"fully faded")
	await key(KEY_E)
	check(ribbon.lines.is_empty(),"empty nest not a second pickup")
	if not await back():return
	check(ribbon.lines.is_empty() and game._action_combo==0,"door ends chain")
	if not await go("barn","barn"):return
	settle()
	for i:int in 2:
		var a:Dictionary=snap().husbandry.animals[i]
		if not check(walk(a.pos).kind==35 and a.can_collect,"reach milk"):return
		await key(KEY_E)
		check(ribbon.lines.size()==1 and ribbon.lines[0].count==i+1 and ribbon.lines[0].name=="鲜奶","same quality adds")
		game.world_view.advance_time(.16)
		await observe("milk"+str(i))
	if not await back():return
	check(ribbon.lines.is_empty(),"no stale text outside")
	if not await night() or not await go("coop","coop"):return
	game.ui.dismiss_day_summary()
	settle()
	var now:Dictionary=snap().husbandry.animals[0]
	if not check(now.quality>rows[0].quality and walk(now.pos).kind==35,"higher grade on day two"):return
	await key(KEY_E)
	if not check(ribbon.lines.size()==1 and ribbon.lines[0].quality==now.quality and ribbon.lines[0].count==1,"gold despite silver in bag"):return
	game.world_view.advance_time(.2)
	await observe("gold")
	check(game.bridge.save_game().ok,"save")
	game._command("load",{})
	check(ribbon.lines.is_empty(),"no phantom prize after reload")
