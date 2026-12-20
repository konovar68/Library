extends "res://hearthbook_story.gd"
const O=preload("res://ordinary.gd")
const TREASURES=["Синяя лента","Медная пуговица","Закладка с розой","Золотое пёрышко","Ключ от чердака","Письмо с лапкой"]
const DREAMS=[
 ["Рыжик во сне плывёт по реке на раскрытой книге. За мостом мерцает рыбка.","Поймать отражение","Оставить ей крошки","На подушке блестит серебряная чешуйка."],
 ["Синие мыши строят лестницу к луне. Коту досталась последняя ступенька.","Поддержать мышку","Запрыгнуть наверх","На усах осталась лунная пыль."],
 ["Рыжик дежурит у стойки. В очереди пять котят и библиотекарь.","Выдать сказку","Позвать всех на чай","Теперь вы знаете, кто подменяет вас во сне."]]
var pet_tick:=0
var touching_cat:=false
var stroke:=0.0

func make_cat(rect:Rect2,guest:bool) -> void:
	var cat:=CatWalk.new()
	cat.position=rect.position
	cat.size=rect.size
	for j in 8: cat.poses.append(paw(j))
	cat.still=not motion
	cat.t=7.4 if not motion else fposmod(Time.get_ticks_msec()*0.001,24.0)
	if guest: cat.guest=guest_tex(maxi(0,a.last-1))
	if screen==CAT130: cat.toy=place(111)
	ui.page.add_child(cat)
	room_cat=cat

func cat130() -> void:
	var low:=h-534
	var area:=Rect2(x-335,20,670,low-32)
	ui.picture(room_style(),area)
	make_cat(area,true)
	ui.box(ui.page,Rect2(x-335,low,670,393),ui.PAPER,26)
	line(low+8,69,"Рыжик   ·   Находки %d / 6" % s.harbor.bits(u.finds),29,true)
	line(low+82,102,note if note else "Проведите пальцем по спинке. Рыжик сам выберет, где устроиться.",25)
	button(low+193,"Посмотреть сон",push.bind(DREAM130,u.dream%3),ui.VIOLET,0,22)
	button(low+193,"Что принёс?",found130,ui.TEAL,1)
	button(low+290,"Пойти за Рыжиком",push.bind(STROLL))

func found130() -> void:
	if not u.finds:
		note="Сначала погладьте Рыжика."
		return
	var items:=[]
	for i in 6:
		if u.finds&(1<<i): items.append(TREASURES[i])
	note=" · ".join(items)

func input(event:InputEvent) -> void:
	if screen in [CAT130,STROLL] and is_instance_valid(room_cat) and room_cat.is_inside_tree():
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			touching_cat=event.pressed and room_cat.pet(event.position)
			room_cat.held=touching_cat
			stroke=0
		if touching_cat and event is InputEventMouseMotion and room_cat.pet(event.position):
			stroke+=event.relative.length()
			if stroke>=34 and Time.get_ticks_msec()>pet_tick:
				pet_tick=Time.get_ticks_msec()+850
				stroke=0
				room_cat.love=1
				room_cat.queue_redraw()
				u.cat=mini(9999,u.cat+1)
				u.finds|=1<<((u.cat-1)%6)
				if s.effects: ui.sound.pet()
				if u.vibration and OS.has_feature("android"): Input.vibrate_handheld(32,0.23)
				ui.persist()
			return
	super.input(event)

func dream130() -> void:
	var p:Array=DREAMS[index]
	hero("Сон Рыжика",[101,103,107][index],"Сон %d / 3" % (index+1))
	ui.ornament(paw(5),Rect2(x-111,69,222,210))
	line(459,186,p[0],28,true)
	if result<0:
		for i in 2: button(684+i*101,p[i+1],see_dream.bind(i))
	else:
		line(673,151,p[3],27,true,RUST)
		button(896,"Следующий сон",cycle.bind(1,3))

func see_dream(i:int) -> void:
	result=i
	u.dream=index+1

func event130() -> void:
	var i:int=index if screen==PAST130 else u.event
	var p:Array=O.DAYS[i]
	var chosen:int=u.incidents[i]
	hero(p[0],100+[3,0,11,10,2,5,4,8,7,9][i/10],O.TOPICS[i/10]+"  ·  %d / 100" % (i+1))
	line(450,132,p[1],28,true)
	if not chosen and screen!=PAST130:
		button(632,p[2],day_choice.bind(1))
		button(735,"Пусть всё идёт своим чередом",day_choice.bind(2),ui.VIOLET, -1,22)
	else:
		line(605,206,[p[2],p[3],"Всё устроилось само собой. Смена продолжается."][chosen],28,true,RUST)
	if screen==PAST130: arrows(100)
	else:
		button(861,"Листать события",push.bind(PAST130,i))
		line(981,102,"Следующее событие появится в другой день у стойки.",23)

func day_choice(k:int) -> void:
	u.incidents[u.event]=k
	u.last=u.event+1

func seasonal130() -> void:
	var label:String=["Заглянула на минутку","Думаю о новой книге","Вот это находка!","Как раз об этом я мечтала!"][cue]
	hero("Дарья",140+index*4+cue,label)
	var art:TextureRect=banner
	if motion:
		art.pivot_offset=art.size*0.5
		var anim:=art.create_tween().set_loops()
		anim.tween_property(art,"scale",Vector2(1.015,1.016),1.9)
		anim.tween_property(art,"scale",Vector2.ONE,2.2)
		if index==3 or index==0 or index==2:
			var dust:=preload("res://weather_effect.gd").new(ui.Weather.Condition.SNOW if index==3 else (ui.Weather.Condition.LEAVES if index==2 else ui.Weather.Condition.RAIN),Rect2(x-340,40,680,237))
			ui.page.add_child(dust)
	line(442,146,["Дарья складывает зонт и стряхивает с него капли.","Дарья снимает соломенную шляпу и обмахивается ею.","Дарья оставляет мокрый зонт у порога.","Дарья стряхивает снег с пальто и греет руки."][index],26,true)
	line(604,116,["Я замёрзла в дороге. Можно зайти?","А у вас есть что-нибудь о доме?","Так это же улица моего детства!","Спасибо. Я возьму книгу с собой."][cue],26)
	button(746,["Проходите","Показать обложку","Дать книгу","Встретить снова"][cue],react130)
	button(862,"Сезон · "+["Весна","Лето","Осень","Зима"][index],cycle.bind(1,4),ui.VIOLET)
	button(970,"К судьбе Дарьи",push.bind(FRIENDS130,19))

func react130() -> void:
	cue=(cue+1)%4
	if cue==3: journal.pick(19,index%2,s.calendar_day)
	if s.effects:
		if cue==2: ui.sound.bell.play()
		else: ui.sound.steps.play()

func records130() -> void:
	if screen==RECORD130:
		hero(P.RECORDS[index],100+index%10,"Проигрыватель · %d / 20" % (index+1))
		var vinyl:=preload("res://vinyl.gd").new()
		vinyl.position=Vector2(x,588)
		vinyl.cover=place(100+index%10)
		vinyl.live=motion and bool(s.music)
		ui.page.add_child(vinyl)
		button(759,"Настроить звуки",push.bind(MIX130))
		button(865,"Слушать и читать",push.bind(LISTEN130),ui.VIOLET)
		arrows(20)
		return
	if screen==LISTEN130:
		ui.picture(place(100+u.record%10),Rect2(Vector2.ZERO,ui.size))
		if folded:
			ui.touch(ui.page,Rect2(Vector2.ZERO,ui.size),"Показать кнопки",set.bind("folded",false))
			return
		ui.box(ui.page,Rect2(x-332,h-694,664,518),Color("#241625e6"),25)
		line(h-659,95,P.RECORDS[u.record],30,true,ui.PAPER)
		button(h-554,"Таймер · "+(["выкл","15 минут","30 минут","45 минут","60 минут"][ui.calm.minutes/15]),sleep_time)
		button(h-440,"Спрятать всё",set.bind("folded",true),ui.VIOLET)
		button(h-325,"Читать в игре",push.bind(SHELF130))
		return
	hero(P.RECORDS[u.record],100+u.record%10,"Звуки · от 0 до 4")
	for j in 6:
		var titles:=["Музыка",["Дождь по крыше","По стеклу","По листве"][u.rain],"Половицы","Далёкий город","Страницы","Чашки"]
		button(439+97*(j/2),titles[j]+" · "+str(u.levels[j]),level130.bind(j),ui.TEAL,j%2,21)
	button(731,"Сменить дождь",toggle_rain,ui.VIOLET,0,21)
	button(731,"Микс · %d" % (u.side+1),mix_step,ui.VIOLET,1)
	button(826,"Запомнить",mix130.bind(false),ui.TEAL,0)
	button(826,"Восстановить",mix130.bind(true),ui.TEAL,1,22)
	button(922,"Слушать",push.bind(LISTEN130))
	line(1015,83,note,22)

func sleep_time() -> void:
	ui.calm.timer((ui.calm.minutes+15)%75)

func toggle_rain() -> void:
	u.rain=(u.rain+1)%3

func level130(j:int) -> void:
	u.levels[j]=(u.levels[j]+1)%5

func mix_step() -> void:
	u.side=(u.side+1)%3
	note=""

func mix130(restore:bool) -> void:
	if restore and not u.mixes[u.side*8]:
		note="Здесь пока нет записи."
		return
	journal.store_mix(u.side,restore)
	note="Микс восстановлен" if restore else "Микс сохранён"

func record_mix() -> Dictionary:
	var f:Dictionary=ui.story.hearthbook.f
	var levels:=[]
	for i in 6:
		var gain:int=ui.story.music_level*ui.story.music if i==0 else ui.story.effects_level*ui.story.effects
		levels.append(f.levels[i]*gain/5.0)
	return {"dim":0,"song":f.record,"volumes":levels+[0,0,0],"files":["vinyl%d_130.ogg" % f.record,["amb0_130.ogg","glass110.ogg","amb1_130.ogg"][f.rain],"amb2_130.ogg","amb3_130.ogg","amb4_130.ogg","amb5_130.ogg"]}
