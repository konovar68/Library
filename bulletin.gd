extends RefCounted

const Motion = preload("res://living_scene.gd")
const Life = preload("res://life.gd")
const N = Life.News
const Rooms = preload("res://rooms.gd")
const DAYS = preload("res://assets/days.png")
const ROADS = preload("res://assets/routes.png")
const PLUM := Color("#4c315c")
const RUST := Color("#873c30")
const GOLD := Color("#ffcf72")
enum Page { EVENT, PEOPLE, PET, FEST, FLOOR, BUS, WRITER, PORTAL, BOX, PAPER, INDEX }
const NAMES := ["Сегодня", "Судьбы", "Питомцы", "Праздники", "Этажи", "Библиобус", "Моя книга", "Порталы", "Поставки", "Репутация", "Афиша"]
const ICONS := [8, 7, 6, 0, 18, 9, 15, 12, 16]
var opened := false
var section := Page.INDEX
var index := -1
var note := ""
var branch := -1
var loft := preload("res://loft.gd").new()
var writer := preload("res://writer.gd").new()

func show() -> void:
	opened = true
	section = Page.INDEX
	select(-1)

func select(i: int) -> void:
	index = i
	note = ""
	branch = -1
	loft.selected = 0
	loft.editing=false

func enter(id: int, s) -> void:
	section = id
	select(0 if id == Page.PET else -1)
	if id == Page.FEST:
		select(s.season)

func back() -> void:
	if section==Page.FLOOR and loft.editing:
		loft.editing=false
	elif section == Page.INDEX:
		opened = false
	elif branch >= 0:
		branch = -1
	elif index >= 0 and section not in [Page.PET, Page.FEST]:
		select(-1)
	else:
		show()

static func scene(i: int) -> AtlasTexture:
	if i == 18:
		return preload("res://loft.gd").wall(5)
	var local := i % 9
	var tex := Rooms.tile(DAYS if i < 9 else ROADS, Vector2(local % 3, local / 3), Vector2(3,3))
	if i >= 9:
		var y := [0,391,808,1254]
		var row := local / 3
		tex.region = Rect2(tex.region.position.x, y[row]+5, tex.region.size.x, y[row+1] - y[row] - 10)
	return tex

func art(ui) -> Texture2D:
	var i := maxi(0,index)
	match section:
		Page.EVENT: return scene(N.EVENTS[Life.event_id(ui.story)][0])
		Page.PEOPLE:
			if index < 0 or (index == 0 and ui.story.life.people[0] == -2):
				return scene(7)
			return ui.illustration(ui.Friends.PORTRAITS[index])
		Page.PET: return scene([6,4,5][i])
		Page.FEST: return scene(i)
		Page.BUS: return scene(9+i)
		Page.PORTAL: return scene(12+i)
		Page.WRITER: return scene(15)
		Page.BOX: return scene(16)
	return scene(17)

func stage(ui, w: float, desk: float) -> void:
	if section == Page.FLOOR:
		loft.stage(ui, index, w, desk)
	else:
		ui.picture(art(ui), Rect2(0,0,w,desk+2))
		if section == Page.INDEX:
			ui.page.add_child(Motion.new(Motion.Kind.CURTAINS,Rect2(0,0,w,desk)))
		elif section == Page.BUS and index >= 0 and ui.story.life.routes[index] < 3:
			ui.page.add_child(Motion.new(Motion.Kind.READER,Rect2(w-191,desk-211,170,170),index*3+ui.story.life.routes[index]))
		elif section == Page.PET and branch == 1:
			ui.page.add_child(Motion.new(Motion.Kind.BALL,Rect2(0,0,w,desk)))
			branch = -1
		if section in [Page.PORTAL,Page.INDEX,Page.FEST]:
			ui.page.add_child(ui.SeasonEffect.new(1, Rect2(0,0,w,desk)))

func title(s) -> String:
	match section:
		Page.EVENT: return N.EVENTS[Life.event_id(s)][1]
		Page.PEOPLE:
			if index >= 0: return N.LIVES[index][0]
		Page.PET: return Life.PETS[index]
		Page.FEST: return N.FESTS[index][0]
		Page.FLOOR:
			if index >= 0: return Life.FLOORS[index]
		Page.BUS:
			if index >= 0: return N.STOPS[index]
		Page.PORTAL:
			if index >= 0: return N.WORLDS[index][0]
		Page.PAPER: return "Городская газета"
	return NAMES[section]

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2 - 19
	var s = ui.story
	var l: Life = s.life
	ui.box(ui.page, Rect2(cx-334,top,668,bottom-top-38),ui.PAPER,32,ui.HONEY,8)
	var tag := Rect2(cx-295, top-35,590,70)
	ui.box(ui.page,tag,PLUM,35,ui.HONEY,5)
	ui.caption(ui.page,tag,title(s),31,ui.PAPER,true)
	match section:
		Page.INDEX: draw_index(ui,l,cx,cy)
		Page.PAPER: newspaper(ui,l,cx,cy)
		Page.EVENT: event(ui,l,cx,cy)
		Page.PEOPLE: people(ui,l,cx,cy)
		Page.PET: pets(ui,l,cx,cy)
		Page.FEST: festival(ui,l,cx,cy)
		Page.FLOOR: loft.draw(ui,self,index,cx,cy)
		Page.BUS, Page.PORTAL: travel(ui,l,cx,cy)
		Page.BOX: parcel(ui,l,cx,cy)
		Page.WRITER: writer.draw(ui,self,index,cx,cy)
	var label := "К меню" if section == Page.INDEX else "К афише"
	if branch >= 0 or (index >= 0 and section not in [Page.PET,Page.FEST]):
		label = "Назад"
	ui.action_button(cx-281,bottom,562,label,back,true)

func button(ui, rect: Rect2, label: String, action: Callable, color: Color, font := 26) -> void:
	var theme_id:int=ui.story.skyline.f.theme
	if theme_id:
		var palette:Array=[[],[Color("#28436a"),Color("#473366"),Color("#963b53")],[Color("#335337"),Color("#634130"),Color("#963f29")]][theme_id]
		color=palette[0 if color.g>color.r else (1 if color.b>color.g else 2)]
	ui.box(ui.page, rect, color, 24, ui.HONEY, 5)
	ui.caption(ui.page, rect.grow(-5), label, font, ui.PAPER, true)
	ui.touch(ui.page,rect,label,action)

func line(ui, cx: float, y: float, h: float, text: String, bold := false, font := 27) -> void:
	ui.caption(ui.page,Rect2(cx-294,y,588,h),text,font,ui.TEAL if bold else ui.INK,bold)

func draw_index(ui,l: Life,cx: float,cy: float) -> void:
	var rank := Rect2(cx-301,cy-277,602,82)
	ui.box(ui.page,rank,RUST,36,ui.HONEY,5)
	ui.star(Vector2(cx-249,rank.get_center().y),22)
	ui.caption(ui.page,Rect2(cx-211,rank.position.y,490,82),"Репутация · %d   Газета  ›" % l.points(),26,ui.PAPER,true)
	ui.touch(ui.page,rank,"Репутация",enter.bind(Page.PAPER,ui.story))
	for i in 9:
		var pos := Vector2(cx-307+207*(i%3),cy-179+161*(i/3))
		var rect := Rect2(pos,Vector2(200,153))
		ui.box(ui.page,rect,ui.TEAL if i%2 == 0 else PLUM,17,ui.HONEY,5)
		var tile: int = ICONS[i]
		if i == Page.FEST: tile = ui.story.season
		if i == Page.EVENT: tile = 8
		ui.picture(scene(tile),Rect2(pos+Vector2(7,7),Vector2(186,95)))
		ui.caption(ui.page,Rect2(pos+Vector2(0,102),Vector2(200,49)),NAMES[i],24,ui.PAPER,true)
		ui.touch(ui.page,rect,NAMES[i],enter.bind(i,ui.story))
		if (i == Page.EVENT and l.day_event != Life.day(ui.story)) or (i == Page.PEOPLE and has_invitation(l,ui.story.shifts)):
			ui.star(pos+Vector2(178,21),17)

func has_invitation(l: Life, shifts: int) -> bool:
	for start in l.people:
		if start >= 0 and shifts >= start+2: return true
	return false

func newspaper(ui,l: Life,cx: float,cy: float) -> void:
	var rank := l.level()
	line(ui,cx,cy-270,72,N.NEWS[rank][0],true,32)
	line(ui,cx,cy-181,169,N.NEWS[rank][1])
	line(ui,cx,cy+3,68,"Репутация · %d" % l.points(),true)
	line(ui,cx,cy+82,122,"Помогайте соседям, заботьтесь о питомцах, издавайте книги и ездите по маршрутам.",false,25)
	var next := "Все награды открыты" if rank == 3 else "Следующая награда · %d" % Life.MILESTONES[rank+1]
	line(ui,cx,cy+221,59,next,true,25)

func event(ui,l: Life,cx: float,cy: float) -> void:
	var entry: Array = N.EVENTS[Life.event_id(ui.story)]
	if l.day_event == Life.day(ui.story):
		line(ui,cx,cy-243,103,entry[3+l.decision*2],true)
		line(ui,cx,cy-121,260,entry[4+l.decision*2])
		line(ui,cx,cy+181,91,"Новое событие завтра",true,25)
	else:
		line(ui,cx,cy-247,254,entry[2])
		for i in 2:
			button(ui,Rect2(cx-298,cy+52+i*127,596,105),entry[3+2*i],l.decide.bind(ui.story,i),ui.TEAL if i == 0 else PLUM)

func books(ui,cx: float,y: float,task: Array,offset: int) -> void:
	line(ui,cx,y,182,note if note else task[offset],false,26)
	for i in 3:
		var book: Dictionary = ui.Catalog.BOOKS[task[offset+1][i]]
		ui.draw_book(book,Vector2(cx-291+201*i,y+207),false,answer.bind(i,task[offset+2],ui),0.90)

func answer(which: int, target: int, ui) -> void:
	if which != target:
		note = "Попробуйте ещё раз. Подойдёт книга «%s»." % ui.Catalog.BOOKS[current_book(ui.story,target)].title.replace("\n"," ")
		return
	var s = ui.story
	var l: Life = s.life
	note = ""
	match section:
		Page.PEOPLE:
			if l.people[index] == -1: l.people[index] = s.shifts
		Page.FEST: l.festivals |= 1 << index
		Page.BUS:
			l.routes[index] += 1
			if l.routes[index] < 3: note = ""
	if s.effects: ui.sound.bell.play()

func current_book(s, target: int) -> String:
	match section:
		Page.PEOPLE: return N.LIVES[index][2][target]
		Page.FEST: return N.FESTS[index][2][target]
		_: return N.ROUTES[index][s.life.routes[index]][1][target]

func people(ui,l: Life,cx: float,cy: float) -> void:
	var shifts: int = ui.story.shifts
	if index < 0:
		line(ui,cx,cy-281,65,"Личные истории · %d/6" % l.people.count(-2),true)
		for i in 6:
			var pos := Vector2(cx-301+(i%2)*306,cy-192+(i/2)*164)
			var r := Rect2(pos,Vector2(295,151))
			ui.box(ui.page,r,PLUM,17,ui.HONEY,4)
			ui.picture(ui.illustration(ui.Friends.PORTRAITS[i]),Rect2(pos+Vector2(7,8),Vector2(126,135)))
			var status := "В гости" if l.people[i] == -2 else "Просьба"
			if l.people[i] >= 0:
				status = "Письмо" if shifts >= l.people[i]+2 else "Ждём"
			ui.caption(ui.page,Rect2(pos+Vector2(134,11),Vector2(158,64)),N.LIVES[i][0],25,ui.PAPER,true)
			ui.caption(ui.page,Rect2(pos+Vector2(134,79),Vector2(158,59)),status,23,GOLD)
			ui.touch(ui.page,r,N.LIVES[i][0],select.bind(i))
		return
	var start := l.people[index]
	var entry: Array = N.LIVES[index]
	if start == -1:
		line(ui,cx,cy-281,63,"Выберите книгу для друга",true,25)
		books(ui,cx,cy-200,entry,1)
	elif start == -2:
		line(ui,cx,cy-240,99,"Встреча после письма",true)
		line(ui,cx,cy-123,309,entry[5])
	elif shifts < start + 2:
		line(ui,cx,cy-208,99,"Книга передана",true)
		line(ui,cx,cy-96,267,"До письма осталось смен · %d\n\nЗавершите смены за стойкой, затем загляните в «Судьбы»." % (start+2-shifts))
	else:
		line(ui,cx,cy-253,83,"Вам письмо!",true)
		line(ui,cx,cy-123,240,entry[4])
		ui.action_button(cx-282,cy+174,564,"Пойти в гости",l.visit.bind(index,shifts))

func tabs(ui, labels: Array,cx: float, y: float) -> void:
	var pitch := 610.0/labels.size()
	for i in labels.size():
		button(ui,Rect2(cx-305+pitch*i,y,pitch-9,88),labels[i],select.bind(i),ui.TEAL if i == index else PLUM,23)

func pets(ui,l: Life,cx: float,cy: float) -> void:
	tabs(ui,Life.PETS,cx,cy-274)
	line(ui,cx,cy-167,66,"Забота · %d ♥" % l.hearts,true)
	if not l.adoptable(index):
		line(ui,cx,cy-52,235,"Чтобы подружиться, соберите %d сердечек. Угощайте питомцев, играйте с ними и готовьте им постель." % (index*3))
		return
	var mask := ((l.care >> (index*3)) & 7) if l.care_day == Life.day(ui.story) else 0
	var mood: String = ["Хочется внимания","Любопытно","Весело","Счастливый сон"][Life.bits(mask)]
	line(ui,cx,cy-95,111,note if note else mood)
	var options := [["Паштет","Клубок","Подушка"],["Корм","Мышка","Корзинка"],["Сено","Мячик","Домик"]]
	for i in 3:
		var text: String = options[index][i]
		if mask & (1 << i): text += " ✓"
		button(ui,Rect2(cx-302+i*204,cy+48,196,110),text,care.bind(ui,i),ui.TEAL if mask & (1<<i) else RUST,23)
	line(ui,cx,cy+174,116,mood + " · Завтра можно снова" if mask == 7 else "Угостите, поиграйте и уложите спать.",false,24)

func care(ui,i: int) -> void:
	ui.story.life.pamper(ui.story,index,i)
	branch = 1 if i == 1 else -1
	note = [["Миска блестит как новая!","Весь зал в красных нитках!","Рыжик свернулся клубком."],["Уголёк поделился с Рыжиком.","Плюшевая мышка под диваном!","Из корзинки торчит кончик хвоста."],["За ушком застряла травинка.","Мяч укатился под книжный шкаф.","Ушки спрятались в домике."]][index][i]
	if ui.story.effects:
		if index == 2: ui.sound.pluck(1,i)
		else: ui.sound.pet()

func festival(ui,l: Life,cx: float,cy: float) -> void:
	tabs(ui,ui.Seasons.NAMES,cx,cy-274)
	if index >= ui.story.week:
		line(ui,cx,cy-119,263,"Этот праздник откроется на неделе %d. Прошедшие праздники остаются на афише." % (index+1))
	elif l.festivals & (1<<index):
		line(ui,cx,cy-151,186,N.FESTS[index][4])
		line(ui,cx,cy+39,113,ui.Seasons.GIFTS[index],true,25)
		ui.action_button(cx-290,cy+177,580,"Снять со стойки" if l.garland == index else "Украсить стойку",l.wear.bind(index))
	else:
		books(ui,cx,cy-182,N.FESTS[index],1)

func travel(ui,l: Life,cx: float,cy: float) -> void:
	var bus := section == Page.BUS
	if index < 0:
		line(ui,cx,cy-273,75,"По три выдачи на маршруте" if bus else "За каждой дверью два исхода",true,25)
		for i in 3:
			var r := Rect2(cx-302,cy-184+i*163,604,150)
			ui.box(ui.page,r,ui.TEAL if bus else PLUM,18,ui.HONEY,4)
			ui.picture(scene((9 if bus else 12)+i),Rect2(r.position+Vector2(8,8),Vector2(171,134)))
			var name: String = N.STOPS[i] if bus else N.WORLDS[i][0]
			ui.caption(ui.page,Rect2(cx-119,r.position.y+7,410,67),name,27,ui.PAPER,true)
			var label := "Выдано · %d/3" % l.routes[i]
			if not bus:
				label = "Находки · %d/2" % Life.bits((l.magic >> (2*i)) & 3) if l.routes[i] == 3 else "Рейс · " + N.STOPS[i]
			ui.caption(ui.page,Rect2(cx-119,r.position.y+74,410,61),label,24,GOLD)
			ui.touch(ui.page,r,name,select.bind(i))
		return
	if l.routes[index] < 3:
		if bus:
			line(ui,cx,cy-272,65,"Библиобус · %d/3" % (l.routes[index]+1),true)
			books(ui,cx,cy-199,N.ROUTES[index][l.routes[index]],0)
		else:
			line(ui,cx,cy-216,285,"Сначала раздайте три книги на маршруте «%s»." % N.STOPS[index])
			ui.action_button(cx-285,cy+124,570,"К библиобусу",go_to.bind(Page.BUS))
	elif bus:
		line(ui,cx,cy-260,80,"Маршрут пройден",true)
		line(ui,cx,cy-149,258,N.ROAD_END[index])
		ui.action_button(cx-286,cy+169,572,"Войти в портал",go_to.bind(Page.PORTAL))
	else:
		var scene_data: Array = N.WORLDS[index]
		if branch == -1:
			line(ui,cx,cy-244,228,scene_data[1])
			for i in 2:
				var label: String = scene_data[2+i]
				if l.magic & (1 << (2*index+i)): label += " ✓"
				button(ui,Rect2(cx-295,cy+2+i*113,590,99),label,choose.bind(l,i),ui.TEAL if i==0 else PLUM)
			line(ui,cx,cy+226,64,"Артефакты · %d/6" % Life.bits(l.magic),true,24)
		else:
			line(ui,cx,cy-246,81,N.RELICS[index][branch],true,31)
			line(ui,cx,cy-155,234,scene_data[4+branch])
			var end := "Артефакты · %d/6" % Life.bits(l.magic)
			if l.magic == 63:
				end = "Искорка вернула все шесть чудес в книгу. На корешке зажглось ваше окно."
			line(ui,cx,cy+99,175,end,true,24)

func go_to(where: int) -> void:
	section = where
	note = ""

func choose(l: Life,i: int) -> void:
	l.spell(index,i)
	branch = i

func parcel(ui,l: Life,cx: float,cy: float) -> void:
	if index >= 0:
		line(ui,cx,cy-230,111,N.PARCELS[index][0],true)
		line(ui,cx,cy-98,265,N.PARCELS[index][4])
		return
	line(ui,cx,cy-272,62,"Редкие издания · %d/6" % l.deliveries,true)
	if l.deliveries < 6 and l.parcel_day != Life.day(ui.story):
		var parcel_data: Array = N.PARCELS[l.deliveries]
		line(ui,cx,cy-205,109,note if note else parcel_data[1],false,25)
		for i in 3:
			button(ui,Rect2(cx-304+i*205,cy-84,196,96),parcel_data[2][i],unpack.bind(ui,i),PLUM,24)
	else:
		line(ui,cx,cy-188,156,"Каталог собран!" if l.deliveries==6 else "Новая поставка завтра. Коснитесь названия, чтобы открыть книгу.")
	for i in l.deliveries:
		button(ui,Rect2(cx-301+304*(i%2),cy+30+91*(i/2),296,83),N.PARCELS[i][0],select.bind(i),ui.TEAL,22)
	if l.deliveries == 0: line(ui,cx,cy+76,141,"Выберите посылку по печати. Найденные книги появятся здесь.")

func unpack(ui,i: int) -> void:
	var l: Life = ui.story.life
	if l.deliveries >= 6 or l.parcel_day == Life.day(ui.story): return
	if N.PARCELS[l.deliveries][3] != i:
		note = "Проверьте печать. " + N.PARCELS[l.deliveries][1]
		return
	l.parcel_day = Life.day(ui.story)
	l.deliveries += 1
	select(l.deliveries-1)
	if ui.story.effects: ui.sound.pages.play()
