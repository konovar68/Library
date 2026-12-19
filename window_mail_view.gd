extends RefCounted

const Mail = preload("res://window_mail.gd")
const BIRD := preload("res://assets/postman.png")
const GOLD := Color("#ffd88d")
const GREEN := Color("#164d48")
const PLUM := Color("#493153")
const INK := Color("#482521")

static func open(ui,mail:Mail) -> void:
	mail.open(ui.story)
	if ui.story.effects: ui.sound.chirp(0)

static func perch(ui,mail:Mail,at:Vector2,zoom:float) -> void:
	if ui.profiles.protected_file: return
	var finished := Mail.total(ui.story.world.mail)==Mail.count(ui.story.week)
	var perch_rect := Rect2(at+Vector2(268,250)*zoom,Vector2(184,175)*zoom)
	ui.ornament(BIRD,Rect2(at+Vector2(298,299)*zoom,Vector2(124,124)*zoom))
	var tag := Rect2(perch_rect.position,Vector2(184,49)*zoom)
	ui.box(ui.page,tag,PLUM if finished else GREEN,22,GOLD,4)
	ui.caption(ui.page,tag,"Ответы" if finished else "Почта",24,ui.PAPER,true)
	ui.touch(ui.page,perch_rect,"Почта у окна",open.bind(ui,mail))

static func paper(ui,cx:float,y:float,h:float,heading:String,body:String) -> void:
	ui.box(ui.page,Rect2(cx-300,y,600,h),ui.PAPER,20,Color("#c48b51"),5)
	ui.caption(ui.page,Rect2(cx-276,y+7,552,54),heading,26,GREEN,true)
	for side in [-1,1]:
		ui.star(Vector2(cx+side*245,y+34),10)
	var body_rect := Rect2(cx-272,y+60,544,h-76)
	var text = ui.caption(ui.page,body_rect,body,26,INK)
	var points:int = text.get_theme_font_size("font_size")
	while points>20 and text.get_minimum_size().y>body_rect.size.y:
		points -= 1
		text.add_theme_font_size_override("font_size",points)
	text.size = body_rect.size

static func draw(ui,m:Mail) -> void:
	var cx:float = ui.size.x/2
	var y:float = (ui.size.y-1140)/2
	var mask:int = ui.story.world.mail
	var n := Mail.total(mask)
	var available := Mail.count(ui.story.week)
	ui.picture(preload("res://assets/live_hall.png"),Rect2(Vector2.ZERO,ui.size))
	ui.box(ui.page,Rect2(Vector2.ZERO,ui.size),Color("#270f1d88"))
	ui.box(ui.page,Rect2(cx-327,y,654,1140),Color("#351d25f5"),36,GOLD,9)
	ui.ornament(BIRD,Rect2(cx-289,y+18,124,124))
	var title := "Альбом ответов" if m.screen==Mail.Screen.ALBUM else "Почта у окна"
	ui.caption(ui.page,Rect2(cx-161,y+16,454,65),title,35,ui.PAPER,true)
	ui.caption(ui.page,Rect2(cx-161,y+80,454,42),"Доставлено %d из %d" % [n,Mail.LETTERS.size()],25,GOLD,true)
	match m.screen:
		Mail.Screen.LETTER:
			paper(ui,cx,y+158,288,"Письмо без имени",Mail.LETTERS[m.current][1])
			var hint := "Кому передать письмо?"
			if m.missed>=0: hint = "Письмо для кого-то другого. Попробуем ещё?"
			ui.caption(ui.page,Rect2(cx-288,y+454,576,87),hint,25,GOLD,true)
			for j in 3:
				var i:int = m.options[j]
				var r := Rect2(cx-300+204*j,y+552,192,282)
				ui.box(ui.page,r,PLUM if i==m.missed else GREEN,17,GOLD,3)
				var picture = ui.picture(ui.illustration(Mail.face(i)),Rect2(r.position+Vector2(5,5),Vector2(182,153)))
				if m.missed==i: picture.modulate = Color("#b3a5a2")
				ui.caption(ui.page,Rect2(r.position+Vector2(1,159),Vector2(190,48)),Mail.reader(i),24,ui.PAPER,true)
				ui.caption(ui.page,Rect2(r.position+Vector2(4,204),Vector2(184,70)),Mail.LETTERS[i][0],21,GOLD)
				ui.touch(ui.page,r,Mail.reader(i),m.choose.bind(ui.story,i))
			ui.caption(ui.page,Rect2(cx-274,y+842,548,62),"За доставку вы получите жетон",23,ui.PAPER)
			ui.atlas.row(ui,y+916,"Альбом ответов",m.album)
		Mail.Screen.RESPONSE, Mail.Screen.REREAD:
			var fresh := m.screen==Mail.Screen.RESPONSE
			var i := m.current if fresh else m.opened_reply
			ui.box(ui.page,Rect2(cx-279,y+146,558,303),GREEN,12,GOLD,5)
			ui.picture(ui.illustration(Mail.face(i)),Rect2(cx-274,y+151,548,293))
			paper(ui,cx,y+463,219,"Письмо",Mail.LETTERS[i][1])
			paper(ui,cx,y+697,206,"Ответ  ·  "+Mail.reader(i),Mail.LETTERS[i][2])
			if fresh:
				ui.caption(ui.page,Rect2(cx-290,y+904,580,59),"Доставлено  ·  +1 жетон",23,GOLD,true)
				if n<available:
					ui.atlas.button(ui,Rect2(cx-300,y+969,310,78),"Следующее",m.open.bind(ui.story))
					ui.atlas.button(ui,Rect2(cx+19,y+969,281,78),"Все ответы",m.album,PLUM)
				else:
					ui.atlas.button(ui,Rect2(cx-300,y+969,600,78),"Все ответы",m.album)
			else:
				ui.caption(ui.page,Rect2(cx-290,y+921,580,85),"Из альбома ответов",24,GOLD,true)
		Mail.Screen.ALBUM:
			for j in 2:
				ui.atlas.button(ui,Rect2(cx-300+305*j,y+151,295,75),["Читатели","Герои книг"][j],m.set.bind("page",j),GREEN if m.page==j else PLUM)
			for i in range(m.page*Mail.REGULARS,Mail.REGULARS if m.page==0 else Mail.LETTERS.size()):
				var j := i-m.page*Mail.REGULARS
				var r := Rect2(cx-300+305*(j%2),y+249+166*(j/2),295,150)
				var received := Mail.delivered(mask,i)
				ui.box(ui.page,r,GREEN if received else Color("#4b3638"),15,GOLD if received else Color("#836247"))
				if i>=available:
					ui.caption(ui.page,r.grow(-6),"Со второй недели",22,Color("#e4c9a6"))
					continue
				var portrait = ui.picture(ui.illustration(Mail.face(i)),Rect2(r.position+Vector2(6,5),Vector2(283,95)))
				ui.caption(ui.page,Rect2(r.position+Vector2(2,100),Vector2(291,48)),Mail.reader(i),23,ui.PAPER,true)
				if received:
					ui.star(r.position+Vector2(26,26),16)
					ui.touch(ui.page,r,Mail.reader(i),m.reread.bind(i))
				else:
					portrait.modulate = Color("#baa99b70")
			var hint := "Нажмите на портрет, чтобы перечитать ответ."
			if n==Mail.LETTERS.size(): hint = "Все письма доставлены! Ответы можно перечитать."
			elif available==Mail.REGULARS: hint = "Со второй недели откроются письма для героев книг."
			ui.caption(ui.page,Rect2(cx-275,y+919,550,90),hint,25,GOLD)
	var bottom := y+1056 if m.screen==Mail.Screen.RESPONSE else y+1019
	ui.atlas.button(ui,Rect2(cx-300,bottom,600,1130-(bottom-y)),"Назад",ui.atlas.back,PLUM)
