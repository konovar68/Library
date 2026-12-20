extends "res://hearthbook_base.gd"

func puzzle(n:int) -> Array:
	var i:=n/5
	var t:Array=P.CAST[i]
	var k:int=4+3*u.paths[i]
	match n%5:
		0: return t.slice(3,7)
		1:
			var start:=4+i*2
			var step:=i%4+2
			return ["Какой номер пропущен?  %d, %d, …, %d" % [start,start+step,start+3*step],str(start+step*2),str(start+step*2+1),str(start+step*2-1)]
		2:
			var word:String=t[k].split(" ")[0].to_upper()
			var letter:int=(i+1)%word.length()
			var other:=["Б","Р","Л","А","Е","К"]
			other.erase(word[letter])
			return ["Вставьте букву из названия книги   "+word.left(letter)+"_"+word.substr(letter+1),word[letter],other[(i+2)%5],other[i%5]]
		3:
			var piles:=2+i%4
			var books:=3+i/4
			var left:=piles*books-1
			return ["В каждой из %d стопок по %d книг. Одну выдали. Осталось…" % [piles,books],str(left),str(left+1),str(left+3)]
		_: return t.slice(14,18)

func tale130() -> void:
	var n:int=u.page
	if n==100:
		if u.ending: final130()
		else: closing130()
		return
	var i:=n/5
	var j:=n%5
	var k:int=u.paths[i]
	var t:Array=P.CAST[i]
	var chapter:=3*i+1+int(j>=2)+int(j==4)
	var ttl:String=t[1] if j<2 else (t[4+3*k] if j<4 else "Страница в подарок")
	hero(ttl,111,"Глава %d / 60   ·   Загадка %d / 100" % [chapter,n+1])
	guest130(i)
	line(435,53,t[0],26,true,RUST)
	var passage:String=t[2] if j<2 else (t[5+3*k]+"\n"+t[6+3*k] if j<4 else t[13])
	if not k:
		line(491,225,passage,26)
		line(722,81,"Какую книгу вручить?",26,true,RUST)
		for p in 2: button(826+p*99,t[7+3*p],lend130.bind(i,p))
	else:
		var q:=puzzle(n)
		line(487,179,passage,25)
		line(667,99,q[0],25,true,RUST)
		for b in 3:
			var id:=posmod(b+(n*n+2*i+1)%7,3)
			button(776+93*b,q[id+1],answer130.bind(id,b))
		line(1049,54,note,22,true,RUST)

func answer130(id:int,b:int) -> void:
	if id:
		note="Ещё попытка. Страница подождёт."
		if s.effects: ui.sound.pluck(0,0)
		return
	journal.solve(b,s.calendar_day)
	note=""
	if s.effects: ui.sound.bell.play()

func closing130() -> void:
	hero("Последняя страница",111,"Место, где тебя ждут")
	if result<0:
		var count:int=u.paths.count(1)
		line(442,165,"У двери ждёт "+P.CAST[0][0]+". "+P.CAST[0][6+3*u.paths[0]],24,true)
		line(626,90,"Чем продолжить свою историю?",26,true,RUST)
		for j in 4:
			var k:int=(j+count+s.harbor.bits(z.ends))%4
			button(730+95*(j/2),["Общий дом","Каникулы","Своё дело","Тихий вечер"][k],set.bind("result",k),ui.TEAL,j%2,22)
		if u.comfort and u.dream: button(933,"Перевернуть лист лапой",select_end.bind(12),RUST)
		else: line(946,147,"Для письма Рыжика загляните в его сон и примите книгу от читателя.",23)
	else:
		line(450,125,"Какую фразу впишем в книгу?",28,true)
		for j in 3:
			var k:=result*3+j
			button(598+j*99,P.FINISH[k][0],select_end.bind(k))
		button(925,"Другой путь",set.bind("result",-1),ui.VIOLET)

func select_end(i:int) -> void:
	journal.end_book(i)
	result=-1

func final130() -> void:
	var n:int=u.ending-1
	hero(P.FINISH[n][0],111,"Место, где тебя ждут  ·  Финал %d / 13" % (n+1))
	if n==12: ui.ornament(paw(7),Rect2(x-120,64,240,217))
	line(447,264,P.FINISH[n][1],28,true)
	line(720,126,"Записка от Нелли\n"+P.CAST[2][6+3*u.paths[2]],23,false,RUST)
	button(861,"Открытые финалы",push.bind(END130,n))
	button(963,"Выбрать другой финал",repeat_end,ui.VIOLET)

func repeat_end() -> void:
	u.ending=0
	result=-1

func ends130() -> void:
	var seen:bool=bool(u.ends&(1<<index))
	hero(P.FINISH[index][0] if seen else "Чистый лист",111,"Финалы · %d / 13" % (index+1))
	line(469,302,P.FINISH[index][1] if seen else "Соберите все 60 глав. На последней странице можно выбрать другой финал, сохранив предыдущие.",27,true)
	button(819,"К истории",push.bind(TALE130))
	arrows(13)

func portal130() -> void:
	var p:Array=P.PORTALS[index]
	var j:int=u.world[index]
	hero(p[0],100+index,"Портал %d / 10   ·   Сувениров %d" % [index+1,u.world.count(3)])
	if j==0:
		line(471,208,p[1],27,true)
		button(741,"Войти в книгу",travel_step.bind(0))
	elif j<3:
		var at:=1+3*(j-1)
		line(458,175,p[at],28,true)
		for b in 2:
			var k:=(index+j+b)%2
			button(669+99*b,p[at+1+k],travel_step.bind(k))
		line(866,108,note,25,true,RUST)
	else:
		line(459,199,p[7],27,true)
		line(665,107,"На память · "+p[8],28,true,RUST)
		button(826,"Пройти ещё раз",restart_world)
	arrows(10)

func travel_step(k:int) -> void:
	if k:
		note="Присмотритесь. Здесь есть другой путь."
		return
	u.world[index]=mini(3,u.world[index]+1)
	if u.world[index]==3: journal.snap(40+index,current_actor,s.calendar_day)
	note=""

func restart_world() -> void:
	u.world[index]=1

func children130() -> void:
	var person:int=[0,7,12][index]
	var stage:int=u.kids[index]
	var info:Array=P.KIDS[index]
	hero(info[0] if stage<2 else P.CAST[person][0],110,"Детский отдел · "+["Первая книга","Школа","Через годы","Снова в гостях"][stage])
	guest130(person)
	line(434,135,info[mini(3,stage+1)],26,true)
	if stage==0:
		for j in 2: button(584+95*j,P.CAST[person][7+3*j],first_book.bind(person,j))
	else:
		button(584,"Читаем вслух",push.bind(STORY130,index))
		button(679,"Через несколько лет" if stage<3 else "Вспомнить детство",grow130)
	button(780,"Сделать книжку",push.bind(DRAW130,index),ui.VIOLET,0,22)
	button(780,"Наши рисунки",push.bind(ART130),ui.VIOLET,1,22)
	button(877,"Рисунок в зале" if u.wall_art==index+1 else "На стену в зале",hang130.bind(index))
	arrows(3)

func first_book(i:int,k:int) -> void:
	lend130(i,k)
	u.kids[index]=1

func grow130() -> void:
	u.kids[index]=(u.kids[index]+1)%4

func hang130(i:int) -> void:
	u.wall_art=i+1
	note="Рисунок в зале"

func story130() -> void:
	var t:Array=P.TALES[index]
	hero(t[0],100+[3,5,1][index],"Читаем вместе · %d / 2" % (cue+1))
	line(462,260,t[cue+1],30,true)
	button(761,"Дальше" if cue==0 else "Сначала",flip130)
	button(861,"Прочесть вслух",speak130.bind(t[cue+1]),ui.VIOLET)
	line(966,122,note,22)

func flip130() -> void:
	cue=1-cue
	note=""

func speak130(words:String) -> void:
	var language:String="en" if s.festival.f.language else "ru"
	var voices:=DisplayServer.tts_get_voices_for_language(language)
	if voices.is_empty():
		note="Голос не найден. Проверьте синтез речи на устройстве."
		return
	DisplayServer.tts_speak(ui.localize(words),voices[0],75,1,0.88,0,true)

func art130() -> void:
	var i:int=index if screen==ART130 else u.drawing%12
	var id:int=u.art[i] if screen==ART130 else cue
	var tale:int=u.lines[i] if screen==ART130 else choice_page
	hero(["Маленькая книжка","Волшебный альбом","Прогулка во сне","Бумажный мир","Утро Рыжика","Лунная сказка"][tale],100+id,"Страница %d / 12" % (i+1))
	line(448,142,["У края окна начиналась дорога. По ней можно было уйти в сказку.","Карандаш сам рисовал тех, кто скучал по дому.","Мы уснули в библиотеке и проснулись по ту сторону книги.","Я сложил из бумаги ключ, и дверь поддалась.","Кот сунул лапу под страницу и вытащил оттуда солнце.","Луна осветила последнюю строчку. «До завтра»."][tale],26,true)
	if screen==ART130:
		if i<u.drawing: button(735,"Повесить в зале" if u.wall_art!=i+1 else "Рисунок в зале",hang130.bind(i))
		else: line(645,168,"Свободный лист. Подберите картинку и строчку в детской мастерской.",25)
		button(851,"В мастерскую",push.bind(DRAW130))
		arrows(12)
	else:
		button(619,"Иллюстрация",set.bind("cue",(cue+1)%12),ui.TEAL,0,23)
		button(619,"Строчка",set.bind("choice_page",(choice_page+1)%6),ui.TEAL,1)
		if u.drawing<12: button(730,"Вклеить страницу",save_art)
		else: line(737,80,"Все страницы заполнены",26)
		button(843,"Полистать книжку",push.bind(ART130,maxi(0,u.drawing-1)))
		line(946,96,note,23)

func save_art() -> void:
	if u.drawing>=12: return
	u.art[u.drawing]=cue
	u.lines[u.drawing]=choice_page
	u.drawing+=1
	note="Страница добавлена"
