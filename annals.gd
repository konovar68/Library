extends RefCounted

const L=preload("res://legacy.gd")
const A=preload("res://archive.gd")
const K=preload("res://keepsake.gd")
const Rooms=preload("res://rooms.gd")
const Motion=preload("res://living_scene.gd")
const HALL="res://assets/rooms50.png"
const STORY="res://assets/tale50.png"
const ANIMALS=preload("res://assets/pets50.png")
const GREEN:=Color("#1a554e")
const BLUE:=Color("#433051")
const RED:=Color("#873e32")
const HONEY:=Color("#ffdb91")
enum Screen { HOME, DREAM, PET, BUILD, MAGIC, TALE, EVENT, MONEY, PHOTO, RANK, SETTINGS, VISIT, TRANSFER }
const LABELS:=["Летопись","Мечты","Питомцы","Корпус","Магия","Тайна","Случай","Бюджет","Альбом","Награды","Параметры","Новые гости","Перенос"]
const TILES:=[31,12,39,7,21,16,22,4,31,30]
var opened:=false
var screen:=Screen.HOME
var index:=-1
var tab:=0
var note:=""
var parent:=Screen.HOME
var incoming
var from_profile:=false
var from_counter:=false
var action:=-1
var photo_height:=0.0

static func art(id:int) -> AtlasTexture:
	var sheet:Texture2D=load(HALL) if id<16 else (load(STORY) if id<32 else ANIMALS)
	var n:=id%16
	return Rooms.tile(sheet,Vector2(n%4,n/4),Vector2(4,4))

func open(target:=Screen.HOME,profile:=false,counter:=false) -> void:
	opened=true
	from_profile=profile
	from_counter=counter
	go(target)

func go(target:int) -> void:
	parent=screen
	screen=target
	select(-1)

func select(i:int) -> void:
	index=i
	note=""
	tab=0
	action=-1
	incoming=null

func back() -> void:
	if incoming:
		incoming=null
		note=""
	elif index>=0: select(-1)
	elif screen==Screen.TRANSFER: go(Screen.SETTINGS)
	elif screen==Screen.VISIT: go(parent)
	elif screen==Screen.HOME or from_profile or from_counter: opened=false
	else: go(Screen.HOME)

func flip(i:int) -> void:
	tab=i
	note=""

func row(ui,y:float,title:String,fn:Callable,c:=GREEN) -> void:
	ui.atlas.row(ui,y,title,fn,c)

func pair(ui,y:float,i:int,label:String,fn:Callable,on:=false) -> void:
	ui.atlas.pair(ui,y,i,label,fn,on)

func line(ui,y:float,h:float,message:String,sz:=26,bold:=false) -> void:
	ui.atlas.line(ui,y,h,message,sz,bold)

func card(ui,y:float,i:int,label:String,id:int,fn:Callable) -> void:
	var r:=Rect2(ui.size.x/2-302+(i%3)*204,y+(i/3)*163,195,154)
	ui.box(ui.page,r,GREEN if i%2==0 else BLUE,17,HONEY,4)
	var img:=Rect2(r.position+Vector2(6,6),Vector2(183,94))
	if id>=32: ui.ornament(art(id),img)
	else: ui.picture(art(id),img)
	ui.caption(ui.page,Rect2(r.position+Vector2(0,100),Vector2(195,52)),label,23,ui.PAPER,true)
	ui.touch(ui.page,r,label,fn)

func background(ui) -> Texture2D:
	var s=ui.story
	match screen:
		Screen.DREAM:
			if index>=0:
				if s.legacy.dreams[index]<=-2 and index<4: return art(12+index)
				return ui.illustration(L.Readers[index])
			return art(12)
		Screen.PET: return art(0)
		Screen.BUILD: return art(index if index>=0 else 7)
		Screen.TALE: return art(16+mini(14,s.legacy.chapter))
		Screen.EVENT: return art([3,6,16,5,7,4,17,0][s.legacy.event(s)%8])
		Screen.MAGIC:
			if index==5 and tab>0: return art(24 if tab==1 else 22)
			return art(26 if index<0 else [13,29,23,20,22,25][index])
		Screen.VISIT: return art(8+index if index>=0 else 7)
		Screen.MONEY: return art(4)
		Screen.RANK: return art(30)
		Screen.PHOTO:
			if index>=0:
				if index==0: return ui.illustration(0)
				if index==1: return ui.bulletin.scene(6)
				if index==2: return ui.Seasons.art(3)
				if index==3: return ui.night_art(0)
				if index>=12 and index<=16: return ui.illustration(L.Readers[index-8])
				return art([7,0,7,7,4,15,12,12,12,13,14,15,7,7,7,7,7,8,9,10,11,7,27,30][index])
	return art(31)

func heading(l) -> String:
	if screen==Screen.TALE: return "Исчезнувший библиотекарь"
	if index>=0:
		match screen:
			Screen.DREAM: return L.NAMES[index]
			Screen.PET: return L.PETS[index]
			Screen.BUILD: return L.WINGS[index]
			Screen.MAGIC: return L.SKILLS[index]
			Screen.VISIT: return A.GUESTS[index][0]
	if screen==Screen.BUILD: return "Новый корпус"
	if screen==Screen.EVENT: return "Событие дня"
	if screen==Screen.HOME: return "Память библиотеки"
	if screen==Screen.RANK: return "Легендарная библиотека"
	return LABELS[screen]

func draw(ui,top:float,bottom:float) -> void:
	var s=ui.story
	var l:L=s.legacy
	var cx:float=ui.size.x/2
	var y:float=(top+bottom)/2-19
	var frame:=Rect2(0,0,ui.size.x,top+3)
	ui.picture(background(ui),frame)
	if screen==Screen.BUILD and index<0: building(ui,l,frame)
	if screen==Screen.BUILD and index>=0 and l.wings&(1<<index):
		var staff:int=index%3
		var r:=Rect2(27,top-221,150,150)
		ui.box(ui.page,r,GREEN,12,HONEY,6)
		ui.picture(art(8+index%4),r.grow(-6))
		if s.staff.jobs[staff]>=0:
			ui.box(ui.page,Rect2(ui.size.x-227,top-156,198,70),BLUE,25,HONEY)
			ui.caption(ui.page,Rect2(ui.size.x-227,top-156,198,70),s.Staff.NAMES[staff],26,ui.PAPER,true)
	if screen==Screen.PET:
		pet_scene(ui,l,frame)
		photo_height=top-39
	if screen==Screen.PHOTO: photo_height=y+102
	if screen==Screen.HOME or screen==Screen.RANK:
		var b:=Rect2(cx-229,top-166,458,93)
		ui.box(ui.page,b,Color("#351e29ef"),32,HONEY,6)
		ui.caption(ui.page,b,"Ур. %d  ·  Награды %d/175" % [s.era.level(s),s.era.medals(s)],25,ui.PAPER,true)
	if screen==Screen.TALE and l.step==0 and l.chapter<15:
		var pt:=Vector2((0.20+0.29*(l.chapter%3))*ui.size.x,top*(0.24+0.15*(l.chapter%4)))
		ui.ornament(art(47),Rect2(pt-Vector2(50,50),Vector2(100,100)))
		ui.touch(ui.page,Rect2(pt-Vector2(63,63),Vector2(126,126)),"Найти улику",l.set.bind("step",1))
	ui.box(ui.page,Rect2(cx-334,top,668,bottom-top-38),ui.PAPER,32,HONEY,8)
	var tag:=Rect2(cx-307,top-37,614,74)
	ui.box(ui.page,tag,BLUE,37,HONEY,5)
	ui.caption(ui.page,tag,heading(l),27 if heading(l).length()<23 else 23,ui.PAPER,true)
	match screen:
		Screen.HOME:
			pair(ui,y-267,0,"Новые гости",go.bind(Screen.VISIT))
			pair(ui,y-267,1,"Параметры",go.bind(Screen.SETTINGS),true)
			for i in 9: card(ui,y-168,i,LABELS[i+1],TILES[i+1],go.bind(i+1))
		Screen.DREAM: dreams(ui,l,y)
		Screen.PET: pets(ui,l,y)
		Screen.BUILD: wings(ui,l,y)
		Screen.TALE: tale(ui,l,y)
		Screen.EVENT: event(ui,l,y)
		Screen.VISIT: visitors(ui,l,y)
		Screen.MAGIC: magic(ui,l,y)
		Screen.MONEY: money(ui,l,y)
		Screen.PHOTO: album(ui,l,y)
		Screen.RANK: awards(ui,l,y)
		Screen.SETTINGS: settings(ui,l,y)
		Screen.TRANSFER: transfer(ui,y)
	ui.action_button(cx-282,bottom,564,"Назад",back,true)

func dreams(ui,l:L,y:float) -> void:
	var s=ui.story
	if index<0:
		line(ui,y-279,71,"Истории читателей · %d/9" % l.finished(),27,true)
		for i in 9:
			var r:=Rect2(ui.size.x/2-302+(i%3)*204,y-195+(i/3)*166,195,157)
			var c:=BLUE if l.first[i]<0 else (GREEN if l.dreams[i]>=-1 else RED)
			ui.box(ui.page,r,c,16,HONEY,4)
			ui.picture(ui.illustration(L.Readers[i]),Rect2(r.position+Vector2(6,6),Vector2(183,99)))
			ui.caption(ui.page,Rect2(r.position+Vector2(0,104),Vector2(195,51)),L.NAMES[i],24,ui.PAPER,true)
			if l.first[i]>=0: ui.star(r.position+Vector2(170,23),16)
			ui.touch(ui.page,r,L.NAMES[i],select.bind(i))
		return
	if l.first[index]<0:
		line(ui,y-163,326,"Выдайте этому читателю книгу за стойкой. Летопись запомнит вашу первую встречу после обновления.")
		return
	var a:Array=A.DREAMS[index]
	var n:=l.dreams[index]
	var book:String=ui.Catalog.BOOKS.values()[l.first[index]].title.replace("\n"," ")
	line(ui,y-275,109,"День %d · «%s»" % [l.dates[index],book],24,true)
	if n==-1:
		line(ui,y-142,197,a[0]+" Какую книгу посоветуете?",26)
		for i in 2: row(ui,y+75+i*110,a[1+i],l.recommend.bind(index,i,s),GREEN if i==0 else BLUE)
	elif n>=0:
		line(ui,y-128,194,"Читаю «%s». Скоро расскажу, что из этого вышло." % a[1+n%2])
		if s.shifts<=n/2: line(ui,y+105,127,"Вернитесь после смены",26,true)
		else: row(ui,y+131,"Узнать, как всё прошло",l.complete.bind(index,s))
	elif index>0:
		line(ui,y-113,296,a[3+(-n-2)],27)
		line(ui,y+201,79,"Встреча в фотоальбоме",24,true)
	elif tab==0:
		line(ui,y-156,244,"Помните нашу первую книгу? "+a[3+(-n-2)]+" Это вам, с посвящением!",26)
		row(ui,y+145,"Сказка Сони",flip.bind(1),BLUE)
	elif l.echo==-1 and l.gave>=0:
		line(ui,y-118,271,"Соня прочла отзыв и принесла вторую главу. Теперь на обложке два имени — её и ваше. Обе главы ждут на домашней полке.")
	else:
		line(ui,y-155,190,"«Огонёк для двоих»\nТому, кто научил меня читать вслух.\n"+l.sonya_text(),25)
		if l.gave<0:
			if s.reader.portrait==0 or s.stage!=s.Stage.REQUEST: line(ui,y+80,151,"Зайдите сюда, когда за стойкой будет другой читатель.")
			else: row(ui,y+133,"Выдать · "+s.reader.name,l.pass_story.bind(s))
		elif L.Life.day(s)>l.gave:
			if tab==1:
				row(ui,y+99,"Прочесть отзыв",flip.bind(2))
			else:
				var person:=L.Readers.find(l.echo)
				var author:String=L.NAMES[person] if person>=0 else "Читатель"
				if l.echo>=9 and l.echo<=15: author=ui.Night.GUESTS[l.echo-9].name
				var words:="«Вечером я тоже оставлю огонёк для тех, кто в пути»."
				if person<0: words="«Наши звёзды подмигивают твоему маяку, Соня!»"
				line(ui,y+39,143,author+" · "+words,23,true)
				row(ui,y+193,"Передать Соне",l.reply.bind(s))
		else: line(ui,y+93,116,"Завтра придёт первый отзыв.",25,true)


func pet_scene(ui,l:L,f:Rect2) -> void:
	var cx:=f.size.x/2
	if index<0:
		for i in 5: ui.ornament(art(36+i),Rect2(cx-351+140*i,f.size.y-244-(i%2)*73,144,157))
		return
	var bed:=l.beds[index]
	var dim:=minf(f.size.y-84,336)
	var base:=Vector2(cx,f.end.y-63)
	if bed>0: ui.ornament(art(40+bed),Rect2(base-Vector2(184,344),Vector2(368,368)))
	var r:=Rect2(base-Vector2(dim*0.5,dim),Vector2(dim,dim))
	if action==2 and index==0: ui.ornament(ui.atlas.prop(7),r)
	else: ui.ornament(art(36+index),r)
	if action==1 and l.options[1]: ui.page.add_child(Motion.new(Motion.Kind.BALL,f))
	if action==2:
		var z:Label=ui.caption(ui.page,Rect2(cx+120,top_of(r),102,65),"z Z",30,HONEY,true)
		if l.options[1]:
			var tween:=z.create_tween().set_loops()
			tween.tween_property(z,"position:y",z.position.y-35,1.3)
			tween.tween_property(z,"position:y",z.position.y,0.2)
	if l.pairs&(1<<((index+1)%5)):
		ui.ornament(art(36+(index+1)%5),Rect2(f.end.x-171,f.end.y-203,155,155))
	if l.pairs&(1<<index):
		ui.ornament(art(36+(index+4)%5),Rect2(16,f.end.y-203,155,155))

func top_of(r:Rect2) -> float:
	return maxf(62,r.position.y+7)

func pets(ui,l:L,y:float) -> void:
	if index<0:
		line(ui,y-272,85,"Дружеские пары · %d/5" % L.Life.bits(l.pairs),26,true)
		for i in 5: row(ui,y-180+i*96,L.PETS[i]+" · "+str(l.bond[i])+" ♥",select.bind(i),BLUE if i%2 else GREEN)
		return
	var likes:String=["паштет","рыба","морковка","яблоко","перец"][index]
	var temper:String=["Лежебока","Охотник","Тихоня","Знаток","Непоседа"][index]
	var j:=index*3
	line(ui,y-278,73,"%s  ·  %d ♥  ·  Любит %s" % [temper,l.bond[index],likes],24,true)
	for i in 3:
		var r:=Rect2(ui.size.x/2-299+i*202,y-189,192,103)
		var text:String=["Сытость","Радость","Энергия"][i]
		ui.atlas.button(ui,r,"%s\n%d/5" % [text,l.care[j+i]],tend.bind(ui,i),BLUE if l.last_care[j+i]==L.Life.day(ui.story) else GREEN,23)
	var hint:="Нажимайте на показатели для заботы. Поиграйте с соседями по списку в один день, чтобы подружить их."
	if l.spells&16: hint=A.PET_LINES[index]
	line(ui,y-67,144,note if note else hint,24)
	pair(ui,y+93,0,["Лежанка · 3","Домик · 3","Домик готов"][l.beds[index]],bed.bind(l))
	pair(ui,y+93,1,"Фото",save_photo.bind(ui),true)
	var mood:String="Хочется спать" if l.care[j+2]<=1 else ("Хочется есть" if l.care[j]<=1 else ("Скучно" if l.care[j+1]<=1 else "Всё хорошо!"))
	if l.care[j]+l.care[j+1]+l.care[j+2]>=13: mood="Счастье!"
	line(ui,y+194,113,mood+" · Еда, игра, сон\nКаждое действие раз в игровой день",22,true)

func tend(ui,i:int) -> void:
	var l:L=ui.story.legacy
	if l.last_care[3*index+i]==L.Life.day(ui.story):
		note="На сегодня хватит. Загляните завтра!"
		return
	l.tend(index,i,ui.story)
	action=i
	note=["Миска опустела. Спасибо!","Клубок покатился под стол.","Тише, малыш засыпает."][i]
	if ui.story.effects: ui.sound.pet()

func bed(l:L) -> void:
	if l.beds[index]==2: return
	if l.coins<3: note="Нужно 3 монеты из бюджета."
	else:
		l.pet_home(index)
		note="Теперь сон даёт больше привязанности."

func building(ui,l:L,f:Rect2) -> void:
	var dx:float=(f.size.x-66)/3
	var dy:float=(f.size.y-91)/3
	ui.box(ui.page,Rect2(24,22,f.size.x-48,dy*3+16),Color("#422319"),10,HONEY,6)
	for i in 7:
		var r:=Rect2(33+dx*(i%3),30+dy*(2-i/3),dx if i<6 else 3*dx,dy).grow(-3)
		ui.picture(art(i),r)
		if not l.wings&(1<<i): ui.box(ui.page,r,Color("#1a0e20ad"))
		else:
			var side:=minf(r.size.y-4,75)
			ui.picture(art(8+i%4),Rect2(r.position.x+4,r.end.y-side,side,side))
			if ui.story.staff.jobs[i%3]>=0:
				ui.ornament(ui.atlas.prop(i%3),Rect2(r.end-Vector2(side,side),Vector2.ONE*side))
		ui.caption(ui.page,r,str(i+1),28,ui.PAPER,true)
		ui.touch(ui.page,r,"Зал %d" % (i+1),select.bind(i))

func wings(ui,l:L,y:float) -> void:
	if index<0:
		line(ui,y-269,65,"Бюджет · %d монет" % l.coins,26,true)
		for i in 7:
			var text:="%d   %s" % [i+1,L.WINGS[i]]
			if not l.wings&(1<<i): text+="  ·  %d м." % (3+i)
			ui.atlas.button(ui,Rect2(ui.size.x/2-293,y-200+i*72,586,69),text,select.bind(i),GREEN if l.wings&(1<<i) else BLUE,24)
	elif not l.wings&(1<<index):
		line(ui,y-209,219,"Постройка обойдётся в %d монет.\nВ бюджете %d." % [3+index,l.coins],29,true)
		if l.coins>=3+index: row(ui,y+93,"Построить",l.build.bind(index))
		else: line(ui,y+64,166,"Вернитесь в «Бюджет» за недельной выплатой или завершите смену.")
	else:
		var member:int=index%3
		var text:String=ui.story.Staff.NAMES[member] if ui.story.staff.jobs[member]>=0 else "Нет сотрудника"
		line(ui,y-266,112,"%s · %s" % [A.GUESTS[index%4][0],text],26,true)
		line(ui,y-130,187,A.WORK[index])
		if not l.visits&(1<<index): row(ui,y+97,"Помочь в зале",l.attend.bind(index,ui.story))
		else: line(ui,y+100,96,"Гости довольны. Зал работает!",25,true)
		row(ui,y+207,"К посетителям",go.bind(Screen.VISIT),BLUE)

func tale(ui,l:L,y:float) -> void:
	if l.chapter==15:
		var ending:Array=A.FINALS[l.ending()]
		line(ui,y-252,90,ending[0],30,true)
		line(ui,y-151,213,ending[1],26)
		line(ui,y+70,90,"Концовки · %d/5" % L.Life.bits(l.ends),27,true)
		row(ui,y+182,"Расследовать снова",l.replay)
		return
	var a:Array=A.CLUES[l.chapter]
	line(ui,y-271,71,"%d / 15 · %s" % [l.chapter+1,a[0]],26,true)
	match l.step:
		0:
			line(ui,y-180,289,a[1])
			line(ui,y+136,137,"Коснитесь золотой книги на иллюстрации, чтобы найти улику.",24,true)
		1:
			line(ui,y-155,136,a[2],28)
			for i in 3:
				ui.atlas.button(ui,Rect2(ui.size.x/2-300+201*i,y+15,194,111),a[3+i],solve.bind(l,i),BLUE,22)
			line(ui,y+151,97,note,23,true)
		2:
			line(ui,y-180,198,"«Я верю вам», — шепчет Ада." if l.chapter>9 else "На полях проступают две строчки. По какому следу пойти?",28)
			for i in 2: row(ui,y+47+i*112,a[7+i],l.choose.bind(i,ui.story),BLUE if i else GREEN)

func solve(l:L,i:int) -> void:
	if A.CLUES[l.chapter][6]==i:
		l.step=2
		note=""
	else: note="Улика не подходит. Попробуйте ещё."

func event(ui,l:L,y:float) -> void:
	var a:Array=A.EVENTS[l.event(ui.story)]
	line(ui,y-260,80,"События · %d/80" % l.count,26,true)
	line(ui,y-161,159,a[0],28)
	if l.today==L.Life.day(ui.story):
		line(ui,y+16,127,a[l.choice+3],26,true)
		if l.spells&2 and l.replayed!=l.today: row(ui,y+166,"Вернуть время",l.rewind.bind(ui.story),BLUE)
		else: line(ui,y+167,111,"Следующий случай завтра.",24)
	else:
		for i in 2:
			var suffix:String="" if l.seen_event(l.event(ui.story)) else [" · 3 монеты"," · 2 тома"][i]
			row(ui,y+42+117*i,a[1+i]+suffix,l.decide.bind(i,ui.story),BLUE if i else GREEN)

func visitors(ui,l:L,y:float) -> void:
	if index<0:
		line(ui,y-259,71,"Встречи · %d/4" % L.Life.bits(l.guests),27,true)
		for i in 4:
			var a:Array=A.GUESTS[i]
			var title:String=a[0]+(" ✓" if l.guests&(1<<i) else "")
			row(ui,y-136+i*108,title,select.bind(i),BLUE if i>=2 else GREEN)
		return
	var a:Array=A.GUESTS[index]
	if index>=2 and not l.spells&4:
		line(ui,y-165,291,"Найдите «Книгу сновидений» в разделе «Магия», чтобы заглянуть в сон этого гостя.")
	elif l.guests&(1<<index):
		line(ui,y-177,262,a[4])
		line(ui,y+131,88,"Книга выдана",25,true)
	else:
		line(ui,y-237,156,note if note else a[1],27)
		for i in 3:
			ui.draw_book(ui.Catalog.BOOKS[a[2][i]],Vector2(ui.size.x/2-292+202*i,y-48),false,offer.bind(ui,i),0.90)

func offer(ui,i:int) -> void:
	if A.GUESTS[index][3]==i:
		ui.story.legacy.meet(index,ui.story)
		if ui.story.effects: ui.sound.bell.play()
	else: note="Нужна другая книга. "+A.GUESTS[index][1]

func magic(ui,l:L,y:float) -> void:
	var s=ui.story
	var found:int=mini(18,s.shifts+l.count)
	if index<0:
		line(ui,y-277,87,"Страницы · %d/18" % found,27,true)
		for i in 6:
			var title:String=L.SKILLS[i]+(" ✓" if l.spells&(1<<i) else " · %d/3" % clampi(found-3*i,0,3))
			ui.atlas.button(ui,Rect2(ui.size.x/2-296,y-180+81*i,592,77),title,select.bind(i),GREEN if l.spells&(1<<i) else BLUE,25)
		return
	line(ui,y-234,157,A.SPELLS[index],27,true)
	if not l.spells&(1<<index):
		if found>=(index+1)*3:
			line(ui,y-25,139,"Все три страницы найдены. Соедините их, чтобы пробудить книгу.")
			row(ui,y+157,"Восстановить заклинание",l.skill.bind(index,s))
		else: line(ui,y-43,245,"Нужны ещё %d стр. Завершайте смены и участвуйте в разных событиях дня." % ((index+1)*3-found))
		return
	match index:
		0:
			line(ui,y-40,136,"Сначала полейте растения в саду. Собрано магией · %d" % l.fast)
			row(ui,y+156,"Ускорить цветение",l.grow.bind(s))
		1: row(ui,y+90,"Событие дня",go.bind(Screen.EVENT))
		2: row(ui,y+90,"Войти в сон",go.bind(Screen.VISIT))
		3: line(ui,y+40,136,"Дополнительные звёзды · %d" % l.gold)
		4: row(ui,y+90,"Поговорить с питомцами",go.bind(Screen.PET))
		5:
			line(ui,y-43,114,note,23,true)
			for i in 2:
				var name:String=["Остров без часов","Бумажный лес"][i]
				row(ui,y+90+i*105,name+(" ✓" if l.visions&(1<<i) else ""),secret.bind(ui,i),BLUE if i else GREEN)

func secret(ui,i:int) -> void:
	var l:L=ui.story.legacy
	if not l.visions&(1<<i):
		l.visions|=1<<i
		l.coins+=5
		ui.story.world.earn(2)
	note=["Здесь время измеряют приливами. Вы нашли дневники лодочника.","Оригами на ветках расправили крылья. У корней лежат две книги."][i]
	tab=i+1

func money(ui,l:L,y:float) -> void:
	var s=ui.story
	line(ui,y-279,70,"Монеты · %d    Неделя %d" % [l.coins,s.week],26,true)
	if index<0:
		var need:int=2+s.week%4
		var done:int=s.shifts-(s.week-1)*7
		if l.funded<s.week: row(ui,y-192,"Получить бюджет · +8",l.weekly.bind(s))
		else: line(ui,y-194,88,"За смену +2, взнос читателей +%d" % (1+L.Life.bits(l.upgrades)),25)
		if l.grant<s.week and done>=need: row(ui,y-90,"Получить грант · +10",l.claim.bind(s),BLUE)
		else: line(ui,y-92,93,"Грант получен" if l.grant==s.week else "Задание города · смены %d/%d" % [done,need],25,true)
		pair(ui,y+20,0,"Сотрудники",select.bind(0))
		pair(ui,y+20,1,"Оснащение",select.bind(1),true)
		row(ui,y+127,"Купить 3 тома · 4 монеты",purchase.bind(s),BLUE)
		line(ui,y+223,78,note if note else "В каталоге · %d/350" % s.world.volumes,23)
	elif index==0:
		line(ui,y-185,117,"Обучение стоит 4 монеты. За поручение обученный сотрудник принесёт больше денег.",24)
		for i in 3:
			var name:String=s.Staff.NAMES[i]
			if s.staff.jobs[i]<0: name+=" · Нанять"
			else: name+=" · Обучение %d/3" % l.training[i]
			row(ui,y-52+96*i,name,train.bind(i,s),BLUE if i==1 else GREEN)
		line(ui,y+234,73,note,21,true)
	else:
		line(ui,y-157,144,"С каждым улучшением посетители жертвуют ещё одну монету за смену.")
		for i in 3:
			var name:String=["Кресла","Лампы","Стеллажи"][i]
			row(ui,y+8+100*i,name+(" ✓" if l.upgrades&(1<<i) else " · 6 монет"),l.upgrade.bind(i),BLUE if i==1 else GREEN)

func purchase(s) -> void:
	if s.world.volumes==350: note="Все полки заполнены."
	elif s.legacy.pay(4):
		s.world.volumes=mini(350,s.world.volumes+3)
		note="В каталоге · %d/350" % s.world.volumes
	else: note="Не хватает монет"

func train(i:int,s) -> void:
	note=""
	if s.staff.jobs[i]<0:
		s.staff.hire(i,s)
		if s.staff.jobs[i]<0: note="Завершите смену" if i==1 else "Сначала откройте кафе"
	elif s.legacy.coins<4: note="Не хватает монет"
	else: s.legacy.train(i,s)

func awards(ui,l:L,y:float) -> void:
	var s=ui.story
	if index<0:
		pair(ui,y-260,0,"Цели · 55",select.bind(0))
		pair(ui,y-260,1,"Медали · 45",select.bind(1),true)
		line(ui,y-143,122,"Два знака дают уровень. За каждую награду и за три смены вы получаете по знаку.",24)
		row(ui,y+6,"Редкие украшения",select.bind(2),BLUE)
		if not l.anniversary:
			if s.shifts>=28: row(ui,y+119,"Отметить годовщину",l.ceremony.bind(s))
			else: line(ui,y+94,148,"Годовщина через %d см. Год в игре длится четыре недели." % (28-s.shifts),25,true)
		elif not l.award and l.level(s)==50:
			row(ui,y+119,"Принять награду города",l.ceremony.bind(s),RED)
		else: line(ui,y+109,171,"Лучшая библиотека города! Золотая книга ваша. Бесконечные смены продолжаются." if l.award else "Город празднует годовщину! +15 монет. Церемония на уровне 50.",25,true)
	elif index==2:
		line(ui,y-260,95,"Выберите украшение для стойки.",26,true)
		for i in 4:
			var x:float=ui.size.x/2-300+305*(i%2)
			var r:=Rect2(x,y-142+(i/2)*215,292,206)
			ui.box(ui.page,r,RED if l.displayed==i else BLUE,16,HONEY)
			ui.ornament(art(44+i),Rect2(x+65,r.position.y+2,162,143))
			var label:String=["Корабль · 5","Дерево · 15","Часы · 30","Кубок · 50"][i]
			ui.caption(ui.page,Rect2(x,r.position.y+146,292,52),label,23,ui.PAPER,true)
			ui.touch(ui.page,r,label,l.decorate.bind(i,s))
	else:
		var stats:=l.progress(s) if index==0 else s.achievements().counts as Array
		var n:=stats.size()
		var id:=tab%n
		var label:String=L.TITLES[id] if index==0 else s.Achievements.GOALS[id][0]
		var goals:Array=L.TARGETS[id] if index==0 else s.Achievements.GOALS[id][2]
		line(ui,y-256,79,label,28,true)
		var help:String=["Исполните мечты читателей","Собирайте сердечки питомцев","Постройте залы","Восстановите заклинания","Открывайте случаи дня","Пройдите главы расследования","Соберите фотографии","Открывайте тома каталога","Обучайте сотрудников","Подружите питомцев","Завершайте смены"][id] if index==0 else s.Achievements.GOALS[id][3]
		line(ui,y-158,144,help,23)
		var marks:=PackedStringArray()
		for value in goals: marks.append(("✓" if stats[id]>=value else "")+str(value))
		line(ui,y+3,145,"Сейчас · %d\n%s" % [stats[id],"   ".join(marks)],24,true)
		pair(ui,y+186,0,"‹ Назад",flip.bind(posmod(id-1,n)))
		pair(ui,y+186,1,"Дальше ›",flip.bind((id+1)%n))

func photo_text(i:int) -> Array:
	if i<8: return A.PHOTOS[i]
	if i<=16: return [L.NAMES[i-8],"Сбылась мечта. "+A.DREAMS[i-8][3]]
	if i<=20: return [A.GUESTS[i-17][0],A.GUESTS[i-17][4]]
	return [["День сюрпризов","Когда знакомый зал вдруг стал местом приключений."],["Два хранителя","Мы нашли человека, нарисовавшего Рыжика."],["Годовщина","Весь город пришёл поздравить нас с праздником."]][i-21]

func album(ui,l:L,y:float) -> void:
	if index<0:
		line(ui,y-276,73,"Кадры · %d/24    Лист %d/4" % [24-l.photos.count(-1),tab+1],26,true)
		for j in 6:
			var i:=tab*6+j
			pair(ui,y-175+108*(j/2),j%2,photo_text(i)[0] if l.photos[i]>=0 else "№ %d  ·  ?" % (i+1),view.bind(l,i),l.photos[i]<0)
		pair(ui,y+187,0,"‹",flip.bind(posmod(tab-1,4)))
		pair(ui,y+187,1,"›",flip.bind((tab+1)%4))
	else:
		var data:=photo_text(index)
		var subtitle:String=data[1]
		if index>=8 and index<=16: subtitle=A.DREAMS[index-8][3+(-l.dreams[index-8]-2)]
		line(ui,y-258,101,data[0]+" · День "+str(l.photos[index]),26,true)
		line(ui,y-134,213,subtitle,26)
		row(ui,y+119,"Посмотреть снимок" if ui.browser else "Сохранить PNG",save_photo.bind(ui))
		line(ui,y+217,88,note,22,true)

func view(l:L,i:int) -> void:
	if l.photos[i]>=0: select(i)

func save_photo(ui) -> void:
	var old:=screen
	var id:=index
	await RenderingServer.frame_post_draw
	if not is_instance_valid(ui) or not opened or screen!=old or index!=id: return
	var image:Image=ui.get_viewport().get_texture().get_image()
	if image==null or image.is_empty(): return
	# У открытки остаётся подпись с датой, у портрета только сцена.
	var height:=clampi(roundi(image.get_height()*photo_height/ui.size.y),1,image.get_height())
	note=K.image_to_gallery(image.get_region(Rect2i(0,0,image.get_width(),height)))
	ui.render()

func settings(ui,l:L,y:float) -> void:
	for i in 5:
		var label:String=L.SETTINGS[i]+" · "+(["мельче","обычный","крупнее"][l.options[i]] if i==0 else ("вкл" if l.options[i] else "выкл"))
		ui.atlas.button(ui,Rect2(ui.size.x/2-291,y-265+93*i,582,84),label,toggle.bind(l,i),GREEN if l.options[i] else BLUE,25)
	row(ui,y+205,"Перенос сохранения",go.bind(Screen.TRANSFER),RED)

func toggle(l:L,i:int) -> void:
	l.options[i]=(l.options[i]+1)%(3 if i==0 else 2)

func transfer(ui,y:float) -> void:
	if incoming:
		line(ui,y-227,265,"Заменить текущий профиль библиотекой «%s»?\nПройдено смен · %d" % [incoming.world.library,incoming.shifts],27)
		row(ui,y+125,"Подтвердить замену",apply_save.bind(ui),RED)
		return
	if ui.browser:
		line(ui,y-264,200,"Код переносит весь профиль. Храните его у себя и не публикуйте. Перед заменой сделайте копию.",26)
		row(ui,y-31,"Показать код",export_save.bind(ui))
		row(ui,y+79,"Ввести код",ui.browser.ask.bind("Код профиля",decode_save),BLUE)
		line(ui,y+181,119,note,23,true)
		return
	line(ui,y-264,200,"На старом телефоне скопируйте код и передайте его себе. На новом скопируйте код и нажмите «Импорт».",26)
	row(ui,y-31,"Экспорт в буфер",export_save.bind(ui))
	row(ui,y+79,"Импорт из буфера",read_save,BLUE)
	line(ui,y+181,119,note if note else "Перед заменой сделайте копию в профиле.",23,true)

func export_save(ui) -> void:
	if ui.browser:
		ui.browser.api.codes("Личный код профиля", K.encode(ui.story))
		return
	DisplayServer.clipboard_set(K.encode(ui.story))
	note="Код профиля скопирован"

func read_save() -> void:
	decode_save(DisplayServer.clipboard_get())

func decode_save(code: String) -> void:
	incoming=K.decode(code)
	if not incoming: note="Код не распознан. Профиль без изменений."

func apply_save(ui) -> void:
	if K.install(ui,incoming):
		incoming=null
		opened=false
		ui.atlas.go(ui.atlas.Page.TITLE)
	else:
		incoming=null
		note="Не удалось сохранить профиль."
