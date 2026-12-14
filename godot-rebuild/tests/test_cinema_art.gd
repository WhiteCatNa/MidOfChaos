extends "coast_journey.gd"
## Exhaustive presentation fixtures. A separate year test reaches the films
## by normal play. These local captions never change the underlying world.
const Screen=preload("res://CinemaScreen.gd")
const Artwork=preload("res://CinemaArt.gd")
const Lines=preload("res://CinemaLines.gd")
const TITLE:=["春汛纪","伏旱灯","秋潮声","冬网影"]
const NAMES:=["老陈","阿珍","小林","阿强","阿婆","阿福","小周","林姨","村长","画家","阿吉","阿海","阿梅","小云","阿山","阿禾","阿桃","阿军"]

func typography(label:Label)->void:
	var font:=label.get_theme_font("font")
	var px:=label.get_theme_font_size("font_size")
	var long:=0.
	var strokes:=true
	for part:String in label.text.split("\n"):
		long=maxf(long,font.get_string_size(part,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
		for i:int in part.length():
			if not font.has_char(part.unicode_at(i)) and part[i]!=" ":strokes=false
	check(long<=label.size.x+.01 and label.get_minimum_size().y<=label.size.y+.01,"fits "+label.text)
	check(strokes,"glyphs present "+label.text)

func scenario()->void:
	var all:={}
	var seen:={}
	var cells:=0
	for season:int in 4:
		var reel:RefCounted=Screen.REELS[season].new()
		for stage:int in 3:
			for track:int in (1 if stage==0 else 2):
				var frames:={}
				var first:PackedByteArray
				var opaque:=true
				for i:int in Artwork.FRAMES:
					var frame:Image=reel.exposure(stage,track,i)
					if i==0:first=frame.get_data()
					opaque=opaque and frame.get_size()==Vector2i(240,96) and frame.detect_alpha()==Image.ALPHA_NONE
					frames[hash(frame.get_data())]=true
					cells+=1
				check(opaque,"full frame %d/%d/%d"%[season,stage,track])
				check(frames.size()>=100,"animated "+str(frames.size()))
				check(reel.exposure(stage,track,Artwork.FRAMES).get_data()==first,"loop without drift")
				check(not all.has(hash(first)),"distinct choice")
				all[hash(first)]=true
		# Same frame after editing the order is independent of the cache.
		var reset:Image=reel.exposure(0,1,0)
		check(reset.get_data()==Screen.REELS[season].new().exposure(0,0,0).get_data(),"same opening either way")
		for id:int in NAMES.size():
			var fixture:={"ok":true,"title":TITLE[season],"season":season,"guest_id":id,"guest_name":NAMES[id],"gain":8,"replay":false}
			game.ui.show_movie(fixture)
			var show:Control=game.ui._screening
			if not check(is_instance_valid(show) and show.stage==0,"opens"):return
			typography(show.caption)
			for track:int in 2:
				for stage:int in range(1,4):
					show._show_scene(stage,track)
					typography(show.caption)
					for b:Button in show.controls:
						check(b.get_minimum_size().x<=b.size.x and b.get_minimum_size().y<=b.size.y and Rect2(Vector2.ZERO,show.size).encloses(b.get_rect()),"button "+b.text)
				typography(show.guest)
				check(show.face.texture!=null and show.face.visible and show.guest.visible,"portrait "+NAMES[id])
				check(not seen.has(show.caption.text),"one original comment per viewing choice")
				seen[show.caption.text]=true
			game.ui.close_modal()
		await process_frame
	check(seen.size()==144 and all.size()==20 and cells==2880,"four seasons, two tracks, eighteen possible guests")
	check(not snap().has("movie_today") and not game.ui.is_modal_open(),"fixtures leave the world alone")
	print("CINEMA_ART previews=",cells," shots=",all.size()," comments=",seen.size())
