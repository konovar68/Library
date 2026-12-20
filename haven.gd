extends "res://haven_space.gd"

const Cloud=preload("res://cloud_copy.gd")
var cloud:=Cloud.new()

const MOODS=["Хочется тишины","Нужна поддержка","Радость","Любопытство"]
const GROUPS=["В одиночку","С другом","С семьёй","Книжный клуб"]
const BEDS=["Пруд с карпами","Беседка","Дом на дереве","Поляна светлячков","Оранжерея","Сад желаний"]
const FLOWERS=["Кувшинки","Пионы","Глициния","Ночные фиалки","Лунные лилии","Незабудки"]
const MEDALS=["Знакомые лица","Гости луны","Прочитанные книги","Адреса","Доверие питомцев","Цветоводство","Судьбы","Коллекция вещей","Печати","Письма"]

func draw(game) -> void:
	ui=game
	s=ui.story
	d=s.district
	a=s.harbor.f
	x=ui.size.x/2
	h=ui.size.y
	motion=not s.festival.f.still and s.legacy.options[1] and s.world.quality and not s.world.battery
	if screen!=STORAGE: cloud.clear()
	if screen==DOZE:
		doze()
		return
	ui.picture(preload("res://assets/live_hall.png"),Rect2(Vector2.ZERO,ui.size))
	ui.box(ui.page,Rect2(Vector2.ZERO,ui.size),Color("#231729dd"))
	match screen:
		PORT: map110()
		LOBBY,MOON: guests()
		BUY: moon_market()
		WING,STROLL,SCENE: space()
		ITEMS: catalog110()
		STREET: facade110()
		PETS: pets()
		GROVE: garden110()
		QUIET: mixer()
		READING: shelf()
		PAGE110: reading110()
		CITYMAP: town_map()
		ADDRESS: walk110()
		TREE: kin()
		WISH: wishes()
		FINAL: finale()
		VAULT: vault()
		ENDINGS: endings()
		WORDS: warm()
		AWARDS: awards()
		STORAGE: cloud.draw(self)
	if is_instance_valid(banner) and banner.get_parent()==ui.page:
		var rise:=minf(maxf(0,h-1280)*0.82,420)
		banner.size.y+=rise
		for node in ui.page.get_children():
			if not node is Control or node==banner or node.position.y<10: continue
			if node.position.y>=h-290 and screen not in [WISH,STORAGE]: continue
			if node.position.y==418: node.size.y-=rise
			node.position.y+=rise*(0.5 if node.position.y<297 else 1.0)
	if not exporting:
		button(h-138,"Назад",back,ui.VIOLET)

func back() -> void:
	if screen==STORAGE: cloud.clear()
	super.back()

func guests() -> void:
	var night:bool=screen==MOON
	if (a.guest>=15)!=night: s.harbor.next_guest(night)
	var i:int=a.guest
	var person:Array=H.MOONLIGHT[i-15] if night else H.PEOPLE[i]
	var j:int=10+2*(i-15)
	var head:String=("Лунная пыль · %d" % a.dust) if night else ("Знакомства · %d / 15" % s.harbor.stats()[0])
	hero(person[0],13 if night else 0,MOODS[a.moods[i]]+"  ·  "+head)
	var group:int=a.group
	var count:int=1+group
	for k in count:
		var posx:=x+(k-(count-1)*0.5)*minf(228,620.0/count)
		var member:=companion_id(i,k)
		var tex:=guest_tex(member)
		inset(tex,posx,164,mini(226,571/count))
		animate(ui.page.get_child(-1),0)
		if k>0:
			var size1:=mini(226,571/count)
			ui.touch(ui.page,Rect2(posx-size1/2,164-size1/2,size1,size1),"Поговорить с гостем "+str(k+1),speak.bind(member))
	var books:Array=[V.BOOKS[j][0],V.BOOKS[j+1][0]] if night else person.slice(2,4)
	if result<0:
		var last:String=GROUPS[group]
		if a.choices[i] in [1,2]:
			last="Помню «%s»" % books[a.choices[i]-1]
			if not night: last=person[3+a.choices[i]]
		line(442,78,last,24,true,RUST)
		line(524,137,person[1],28,true)
		if a.moods[i]==0 and not a.visits[i]:
			line(665,66,"Можно просто посидеть рядом?",25)
			button(744,"Посидеть вместе",give.bind(3))
			button(839,"Предложить книги",set_mood,ui.VIOLET)
		else:
			for k in 2: button(673+94*k,books[k],give.bind(k+1),ui.TEAL if k==0 else ui.VIOLET)
			button(861,"Просто поговорить",give.bind(3),RUST)
	else:
		var reply:String=person[3+result] if not night and result<3 else "Спасибо, что выслушали. Посижу у окна."
		if night: reply="Открыты книги «%s» и «%s». Лунная пыль +%d." % [books[0],books[1],2 if result==3 else 3]
		line(451,176,reply,27,true)
		line(635,97,["Здесь так тихо.","Мне стало легче.","Улыбка на весь зал!","Хочу узнать больше!"][a.moods[i]],25,false,RUST)
		button(752,"Почитать вместе" if night else "Заглянуть в зал",push.bind(READING,j+int(result==2)) if night else push.bind(STROLL))
		button(854,"Пригласить следующего",invite_next)
	button(h-282,"Сменить гостя" if result<0 else "День" if night else "Ночь",invite_next if result<0 else switch_to.bind(LOBBY if night else MOON),ui.TEAL,0,22)
	button(h-282,"Лунная лавка" if night else "Лунная смена",push.bind(BUY) if night else switch_to.bind(MOON),ui.VIOLET,1,22)

func companion_id(i:int,k:int) -> int:
	return 15+(i-15+k)%20 if i>=15 else (i+k)%15

func speak(member:int) -> void:
	a.guest=member
	result=-1

func set_mood() -> void:
	a.moods[a.guest]=3

func give(k:int) -> void:
	s.harbor.visit(a.guest,k)
	s.hearthbook.remember(a.guest,clampi(k-1,0,1),s.calendar_day)
	result=k

func invite_next() -> void:
	s.harbor.next_guest(screen==MOON)
	result=-1

func moon_market() -> void:
	index=maxi(index,0)
	hero("Лунная лавка",13,"Лунная пыль · %d" % a.dust)
	var item:=index+75
	tint_node([0,item],Rect2(x-140,463,280,280))
	line(753,67,FURNITURE[index]+"  ·  Сирень",29,true)
	if a.dust_spent&(1<<index):
		button(844,"Добавить в гостиную",buy_piece.bind(item))
	elif a.dust>=4 or a.free: button(844,"Получить" if a.free else "Купить за 4 пылинки",s.harbor.decorate.bind(index))
	else: line(836,111,"Нужно 4 пылинки. Их приносят ночные гости.",25)
	if note: line(948,44,note,20)
	arrows(10)

func buy_piece(id:int) -> void:
	a.room=0
	if s.harbor.put(id,510,610)<0: note="Сначала освободите место в гостиной."
	else: push(WING)

func pets() -> void:
	index=maxi(index,0)
	var pet:Array=H.PALS[index]
	hero(pet[0],11,"%s  ·  Доверие %d / 20" % [pet[1],a.pet[index]])
	var home:int=a.homes[index]
	if home: tint_node([0,[0,15,20,5][home]],Rect2(x-150,63,300,226))
	ui.ornament(tile110("pets",index,3,3),Rect2(x-106,63,212,222))
	ui.touch(ui.page,Rect2(x-106,63,212,222),"Погладить друга",care.bind(false))
	line(443,189,note if note else (pet[2] if a.favors[index] else "Покормите друга или погладьте его. Когда доверие достигнет двух сердечек, он сможет вам помочь."),26,true)
	button(651,"Покормить",care.bind(true),ui.TEAL,0)
	button(651,"Погладить",care.bind(false),ui.TEAL,1)
	button(748,"Домик · "+["Подушка","Скамья","Пенёк","Пряник"][home],roll.bind("homes",index,4),ui.VIOLET)
	if a.pet[index]>=2 and not a.favors[index]:
		button(844,"Попросить помочь",favor)
	else: button(844,"Пригласить в зал",companion)
	arrows(6)

func companion() -> void:
	a.together=index
	push(STROLL)

func favor() -> void:
	s.harbor.help(index,s)
	note=H.PALS[index][2]

func care(feed:bool) -> void:
	a.pet[index]=mini(20,a.pet[index]+1)
	a.fed[index]=int(feed)
	note=["Снежок щурится и мурчит.","Архип расправляет крылья.","Искра виляет хвостом.","Плюша шевелит ушами.","Уголёк выдохнул дымное сердечко.","Тимоша щекочет ладонь носом."][index]
	if feed: note=["Молоко","Ягоды","Яблоко","Морковь","Печенье","Груша"][index]+"  ·  "+note
	if s.effects and index==0: ui.sound.pet()

func garden110() -> void:
	index=maxi(index,0)
	var n:int=a.garden[index]
	hero(BEDS[index],index+10,"Большой сад  ·  %d / 6" % (index+1))
	animate(banner,1 if index==0 else 2)
	if motion: ui.page.add_child(ui.Motion.new(ui.Motion.Kind.LIGHT,Rect2(x-336,42,672,244),index,index))
	for k in n:
		var size1:=85+17*n
		ui.ornament(preload("res://assets/peonies.tres"),Rect2(x-300+166*k,289-size1,size1,size1))
	if a.seat: inset(guest_tex(a.seat-1),x+240,181,125)
	line(442,69,FLOWERS[index]+"  ·  "+["Клумба","Росток","Бутоны","Цветение"][n],28,true)
	line(526,140,note if note else ["У водопада плавают карпы.","Откроем летние чтения в беседке?","На крыше шуршит листва.","У тропинки мерцают крошечные огоньки.","Под стеклом распускаются лилии.","Здесь можно загадать желание."][index],27)
	if n<3:
		button(687,"Посадить" if n==0 else "Полить",s.harbor.plant.bind(index,s.calendar_day))
		line(781,61,"Растёт и само после каждой смены.",22)
	else: button(691,"Полюбоваться цветами",push.bind(DOZE,index+10))
	button(861,"Летние чтения" if index==1 else "Читать в саду",push.bind(READING),ui.VIOLET)
	arrows(6)

func mixer() -> void:
	var c=ui.calm
	line(23,66,"Абсолютное спокойствие",36,true,ui.PAPER)
	button(101,"♫  "+c.SONGS[a.song]+"  ›",step_key.bind("song",12))
	var dy:float=(h-680)/9
	for i in 9:
		var y:=214+i*dy
		var vol:int=a.volumes[i]
		var r:=Rect2(x-311,y,622,dy-8)
		ui.box(ui.page,r,Color("#412d3b"),17)
		ui.caption(ui.page,Rect2(x-205,y,405,dy-8),c.SOUNDS[i]+"   "+str(vol*20)+"%",24,ui.PAPER,true)
		for j in 2:
			ui.atlas.button(ui,Rect2(x-310+j*532,y,88,dy-9),"−" if not j else "+",volume.bind(i,2*j-1),ui.TEAL,29)
	var labels:=["Без таймера","15 мин","30 мин","45 мин","60 мин"]
	button(h-451,labels[c.minutes/15],c.timer.bind((c.minutes+15)%75),ui.VIOLET,0,22)
	button(h-451,"Затемнение · %d" % a.dim,step_key.bind("dim",4),ui.VIOLET,1,22)
	c.clock=ui.caption(ui.page,Rect2(x-85,h-357,170,75),"∞",25,ui.HONEY,true)
	button(h-268,"Спрятать всё",push.bind(DOZE))

func volume(i:int,k:int) -> void:
	a.volumes[i]=clampi(a.volumes[i]+k,0,5)
	if ui.calm.expired: ui.calm.timer(0)

func doze() -> void:
	var r:=Rect2(Vector2.ZERO,ui.size)
	var scene=ui.picture(place(index) if index>=10 else preload("res://assets/fireside.png"),r)
	if index<10:
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://firelight.gdshader")
		mat.set_shader_parameter("animate",motion)
		scene.material=mat
		ui.ornament(tile110("pets",7,3,3),Rect2(x+18,h*0.68,264,228))
	else: animate(scene,1 if index==10 else 2)
	var cover:=ColorRect.new()
	cover.size=r.size
	cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cover.color=Color(0,0,0,a.dim*0.24)
	ui.page.add_child(cover)
	ui.calm.shade=cover
	ui.touch(ui.page,r,"Показать кнопки",back)

func shelf() -> void:
	if index<0: index=a.book
	var book:Array=V.BOOKS[index]
	hero(book[0],31,"Читать самому  ·  %d / 50" % (index+1))
	if index>=10: inset(guest_tex(15+(index-10)/2),x,164,212)
	if s.harbor.unlocked(index):
		line(453,203,book[1],28)
		button(680,"Продолжить · стр. %d" % (1+a.marks[index]) if a.marks[index] else "Читать",open_book)
		line(775,76,"Прочитано" if a.read[index] else "Две развязки" if book.size()>4 else "Три страницы",24,true,RUST)
	else:
		line(468,176,"Пригласите в лунную смену гостя по имени "+H.MOONLIGHT[(index-10)/2][0]+".",28,true)
		button(685,"Пригласить гостя",find_author)
	button(866,"−10",cycle.bind(-10,50),ui.VIOLET,0)
	button(866,"+10",cycle.bind(10,50),ui.VIOLET,1)
	arrows(50)

func open_book() -> void:
	a.book=index
	push(PAGE110,index)

func find_author() -> void:
	a.guest=15+(index-10)/2
	a.group=0
	push(MOON)

func reading110() -> void:
	var book:Array=V.BOOKS[index]
	var page:int=a.marks[index]
	var ink:Color=ui.PAPER if a.night else DARK
	ui.box(ui.page,Rect2(x-337,36,674,h-206),Color("#24213b") if a.night else ui.PAPER,26,ui.HONEY,4)
	line(76,132,book[0],37,true,ink)
	line(216,60,"·   %d / 3   ·" % (page+1),26,true,ink)
	var part:=6 if page==2 and a.picks[index]==2 and book.size()>4 else page+1
	line(283,h-847,book[part],34,false,ink)
	if page==1 and book.size()>4:
		for j in 2: button(h-537+98*j,book[4+j],turn.bind(2,j+1),ui.TEAL if j==0 else ui.VIOLET)
	else: button(h-436,"Сначала" if page==2 else "Дальше",turn.bind((page+1)%3))
	button(h-324,"День" if a.night else "Ночь",toggle.bind("night"),ui.VIOLET,0)
	button(h-324,"Закладка  ✓",back,ui.VIOLET,1)
	line(h-232,47,"Страница запоминается автоматически",21,false,ink)

func turn(page:int,choice:=0) -> void:
	a.marks[index]=page
	if choice: a.picks[index]=choice
	if page==2: a.read[index]|=maxi(choice,1)
	if s.effects: ui.sound.pages.play()

func town_map() -> void:
	line(24,62,"Прогулка по городу",36,true,ui.PAPER)
	line(89,52,"Посещено · %d / 10" % s.harbor.stats()[3],25,false,ui.HONEY)
	var gap:float=(h-309)/5
	var width:float=minf(445,x-23)
	for i in 10:
		var r:=Rect2(x-width+(i%2)*width,152+gap*(i/2),width-7,gap-10)
		ui.box(ui.page,r,Color("#174c43") if a.town[i] else Color("#412937"),15,ui.HONEY,3)
		ui.picture(place(i),Rect2(r.position+Vector2(7,7),r.size-Vector2(14,65)))
		ui.caption(ui.page,Rect2(r.position.x+5,r.end.y-55,r.size.x-10,52),("✓  " if a.town[i] else "")+H.TOWN[i][0],23,ui.PAPER,true)
		ui.touch(ui.page,r,H.TOWN[i][0],push.bind(ADDRESS,i))

func walk110() -> void:
	if index<0: index=a.location
	var q:Array=H.TOWN[index]
	hero(q[0],index,"Прогулка по городу  ·  %d / 10" % (index+1))
	inset(guest_tex(q[1]),x+208,188,171)
	var n:int=a.town[index]
	if n:
		line(434,135,q[4+n],28,true)
		tint_node([0,q[7]],Rect2(x-105,575,210,210))
		button(837,"В зал  ·  "+FURNITURE[q[7]],souvenir.bind(q[7]))
		line(930,52,note,22,true)
	else:
		line(463,238,q[2],28,true)
		for k in 2: button(740+100*k,q[3+k],task.bind(k+1),ui.TEAL if not k else ui.VIOLET)
	arrows(10)

func task(k:int) -> void:
	a.town[index]=k
	a.location=index

func souvenir(id:int) -> void:
	if s.harbor.put(id,330,610)>=0: push(WING)
	else: note="В зале уже 24 вещи."

func kin() -> void:
	index=maxi(0,index)
	var p:Array=H.KIN[index]
	var n:int=a.heirs[index]
	var job:int=a.jobs[index]
	hero(p[0],6,"Поколения  ·  "+["Первая книга","Спустя годы","Дети","Семейный альбом"][n])
	var kid:Texture2D=ui.illustration(index) if index<3 else face(index-3)
	var adult:Texture2D=guest_tex([14,4,3,11,8,2,6,9,12,7][index])
	if n==3: adult=guest_tex([5,0,10,0,5,13,10,13,5,0][index])
	inset(kid if n==0 else adult,x-105 if n>=2 else x,161,205)
	if n>=2: inset(ui.illustration((index+1)%3),x+119,173,155)
	if exporting:
		line(466,230,"Семейное дерево",40,true)
		line(725,280,"%s  ·  %s\n↓\n%s" % [p[0],p[2+job],p[5]],34,true)
		return
	if job==0:
		line(449,222,"Первая книга может изменить жизнь. О чём почитаем вместе?",29,true)
		for j in 2: button(708+99*j,"Про "+p[j+1],job_pick.bind(j+1),ui.TEAL if not j else ui.VIOLET)
	else:
		var future:String=p[2+job]
		var memory:String="Вы меня помните? Моя первая книга была про %s. Теперь я %s." % [p[job],future]
		if future=="писательница": memory+=" Я сама написала книгу. Вот первый экземпляр. Для вас."
		line(459,218,memory if n==1 else "Семейное дерево\n%s  ·  %s\n↓\n%s  ·  новое поколение" % [p[0],future,p[5]],27,true)
		line(690,100,"Сегодня мы пришли за первой книгой для ребёнка." if n==2 else "Семейное фото сохранено" if n==3 else "Листайте годы в своём темпе.",24)
		if n<3: button(826,"Спустя годы" if n==1 else "Сделать семейное фото",grow_family)
		else:
			button(799,"Вспомнить молодость",set_age)
			button(903,"Сохранить фото",take_picture,ui.VIOLET)
			line(990,31,note,20,true)
	arrows(10)

func job_pick(job:int) -> void:
	a.jobs[index]=job
	a.heirs[index]=1

func grow_family() -> void:
	a.heirs[index]=mini(3,a.heirs[index]+1)
	if a.heirs[index]==3: a.portraits[index]=1

func set_age() -> void:
	a.heirs[index]=1

func wishes() -> void:
	var n:int=a.chapter
	if n==60:
		if a.ending: finale()
		else: threshold()
		return
	var i:=n/3
	var j:=n%3
	var g:=(i*2+int(j==2))%12
	var p:Array=W.PAGES[i]
	var clue:Array=W.LOCKS[n]
	hero(p[0],30 if n==0 else 28+i%2,"Глава %d / 40   ·   Печать %d / 60" % [2*i+1+int(j==2),n+1])
	inset(place(16+g),x+206,172,174)
	line(427,57,W.GUIDES[g],24,true,RUST)
	var prev:String=""
	if i and j==0: prev=W.PAGES[i-1][3 if a.route&1 else 4]+"  ·  "
	line(483,156,prev+p[1+int(j==2)],25)
	if j==2 and result<0:
		line(652,64,"Как поступить?",27,true)
		for k in 2: button(724+103*k,p[k+3],set.bind("result",k),ui.TEAL if k==0 else ui.VIOLET)
	else:
		line(643,122,clue[0],25,true)
		for k in 3:
			var id:=(k+n*7+i+1)%3
			button(772+k*94,clue[id+1],answer.bind(id),ui.TEAL)
		line(1052,49,note,22,true,RUST)

func answer(id:int) -> void:
	if id:
		note="Печать не открылась. Попробуем ещё?"
		return
	if a.chapter%3==2:
		if result<0: return
		s.harbor.decide(result==0)
	s.harbor.solve(true)
	if s.effects: ui.sound.bell.play()
	result=-1
	note=""

func threshold() -> void:
	hero("Ключ на ладони",29,"Библиотека несбывшихся желаний")
	line(454,180,"Последние три решения определили, какой станет библиотека. Что скрывается за дверью?",27,true)
	button(670,"Открыть дверь",s.harbor.finish.bind(a.route&7))
	if s.harbor.secret(): button(790,"За Рыжиком",s.harbor.finish.bind(8),RUST)
	else: line(789,189,"Другая тропа откроется, когда вы подружитесь со всеми питомцами, побываете по десяти адресам, выберете книги десяти семьям и прочитаете десять историй.",24)

func finale() -> void:
	var id:int=a.ending-1
	var f:Array=W.FINALES[id]
	hero(f[0],29,"Финалы  ·  %d / 9" % s.harbor.bits(a.ends))
	line(446,209,f[1],28,true)
	button(673,"Тайная комната",push.bind(VAULT,id))
	button(774,"Открытые финалы",push.bind(ENDINGS,id),ui.VIOLET)
	button(876,"Переиграть три решения",replay,RUST)
	if s.harbor.secret() and id!=8: button(981,"За Рыжиком",s.harbor.finish.bind(8))

func replay() -> void:
	a.ending=0
	a.route>>=3
	a.chapter=53

func endings() -> void:
	var known:bool=bool(a.ends&(1<<index))
	hero(W.FINALES[index][0] if known else "Закрытая дверь",29,"Финал %d / 9" % (index+1))
	line(474,285,W.FINALES[index][1] if known else ("Идите за Рыжиком у последней двери." if index==8 else "Выбирайте в трёх последних главах по порядку\n"+("верхнюю" if index&4 else "нижнюю")+" · "+("верхнюю" if index&2 else "нижнюю")+" · "+("верхнюю" if index&1 else "нижнюю")),28,true)
	if known: button(816,"Забрать подарок",push.bind(VAULT,index))
	arrows(9)

func vault() -> void:
	var id:=16+index
	hero("Тайная комната",28,W.FINALES[index][0])
	tint_node([0,id+50],Rect2(x-162,455,324,324))
	button(828,"В зал  ·  "+FURNITURE[id],souvenir.bind(id+50))
	line(924,73,note,23)

func warm() -> void:
	if index<0: index=a.note
	if index==9 and not a.favors[0]: index=0
	hero("Тёплые слова",31,"От Рыжика  ·  %d / %d" % [index+1,9+a.favors[0]])
	ui.ornament(tile110("pets",6,3,3),Rect2(x-134,46,268,249))
	line(458,300,H.LETTERS[index],31,true)
	button(794,"Сохранить письмо" if not a.letters&(1<<index) else "В письмах  ✓",keep_letter)
	button(894,"При встрече · "+("вкл" if a.gentle else "выкл"),toggle.bind("gentle"),ui.VIOLET)
	arrows(9+a.favors[0])

func keep_letter() -> void:
	a.letters|=1<<index
	a.note=index
	welcome_letter=-1

func awards() -> void:
	var stats:Array=s.harbor.stats()
	line(40,74,"Мои достижения",37,true,ui.PAPER)
	line(124,67,"Получено · %d / 100" % s.harbor.medals(),28,true,ui.HONEY)
	var gap:float=(h-375)/10
	for i in 10:
		var y:=200+gap*i
		var goal:int=s.harbor.TARGETS[i]
		var count:int=stats[i]*10/goal
		ui.box(ui.page,Rect2(x-314,y,628,gap-9),Color("#352033ed"),16)
		line(y+3,43,"%s  ·  %d / %d" % [MEDALS[i],stats[i],goal],24,true,ui.PAPER)
		for j in 10: ui.box(ui.page,Rect2(x-274+j*56,y+51,46,17),ui.HONEY if j<count else Color("#785766"),8)
		ui.touch(ui.page,Rect2(x-314,y,628,gap-9),MEDALS[i],push.bind([LOBBY,MOON,READING,CITYMAP,PETS,GROVE,TREE,WING,WISH,WORDS][i]))
