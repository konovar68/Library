extends "res://sky_activity.gd"

const GENRES120=["Сказка","Детектив","Дневник","Приключение","Стихи"]
const REVIEWS=[
 "Кажется, когда я закрыл книгу, оттуда выпорхнула настоящая птица.",
 "Разгадку искали вдвоём с соседом. Чуть не пропустили последний трамвай!",
 "Прочитала утром за чаем. Теперь хочется завести свою тетрадь.",
 "Всё, собираю рюкзак. Одолжите ещё и карту?",
 "Переписал любимые строчки на оборот билета."]
var writing:LineEdit
var editor_part:=0

func studio120() -> void:
	var b:Dictionary=z.draft
	hero(b.title if b.title else "Писательская мастерская",41+b.cover,"Черновик  ·  Глав %d / 6" % b.chapters.size())
	inset(place(57+b.hero),x-196,174,175)
	button(434,"Название",edit120.bind(-1),ui.TEAL,0)
	button(434,GENRES120[b.genre],book_key.bind("genre",5),ui.TEAL,1,22)
	button(528,S.PEOPLE[b.hero],book_key.bind("hero",15),ui.VIOLET,0,20)
	button(528,"Обложка  ›",book_key.bind("cover",8),ui.VIOLET,1)
	button(623,"Писать по главам",push.bind(DRAFT,0))
	button(718,"Издать в городе",publication,RUST)
	button(813,"Моя полка  ·  %d" % z.shelf.size(),push.bind(LIBRARY120,0),ui.TEAL,0)
	button(813,"Ввести код",edit120.bind(-2),ui.TEAL,1)
	line(920,155,note if note else "Коснитесь жанра, героя или обложки, чтобы сменить их. Для издания нужны название и текст.",23)

func book_key(k:String,n:int) -> void:
	z.draft[k]=(z.draft[k]+1)%n

func chapter120() -> void:
	var b:Dictionary=z.draft
	hero("Глава %d" % (index+1),41+b.art[index],"Черновик  ·  "+S.PEOPLE[b.hero])
	line(443,280,b.chapters[index] if b.chapters[index] else "Здесь появится ваш текст.",22)
	button(743,"Изменить текст",edit120.bind(index),ui.TEAL,0,22)
	button(743,"Иллюстрация  ›",picture120,ui.VIOLET,1,21)
	if b.art.size()<6: button(841,"Добавить главу",add120)
	arrows(b.art.size())

func picture120() -> void:
	z.draft.art[index]=(z.draft.art[index]+1)%16

func add120() -> void:
	if z.draft.art.size()>=6: return
	z.draft.art.append((z.draft.art[-1]+1)%16)
	z.draft.chapters.append("")
	index=z.draft.art.size()-1

func edit120(k:int) -> void:
	editor_part=k
	if ui.browser:
		ui.browser.ask(ui.localize("Код книги" if k==-2 else "Название" if k==-1 else "Текст главы · до 300 знаков"),accept120)
	else: push(EDIT120)

func text120() -> void:
	hero("Моя рукопись",36,"Код книги" if editor_part==-2 else "Название" if editor_part==-1 else "Текст главы · до 300 знаков")
	writing=LineEdit.new()
	writing.max_length=15000 if editor_part==-2 else 40 if editor_part==-1 else 300
	writing.text="" if editor_part==-2 else z.draft.title if editor_part==-1 else z.draft.chapters[editor_part]
	writing.position=Vector2(x-298,464)
	writing.size=Vector2(596,88)
	writing.add_theme_font_size_override("font_size",24)
	ui.page.add_child(writing)
	button(591,"Вставить",paste120,ui.VIOLET,0)
	button(591,"Готово",confirm120,ui.TEAL,1)
	if editor_part>=0:
		var preview=ui.caption(ui.page,Rect2(x-289,703,578,350),writing.text,21,DARK)
		writing.text_changed.connect(func(value): preview.text=value)

func paste120() -> void:
	writing.text=DisplayServer.clipboard_get().left(writing.max_length)

func confirm120() -> void:
	var value:=writing.text
	back()
	accept120(value)

func accept120(value:String) -> void:
	if editor_part==-2:
		note="Книга появилась на полке." if model.receive(value) else "Проверьте код и место на полке."
	elif editor_part==-1: z.draft.title=value.strip_edges().left(40)
	else: z.draft.chapters[editor_part]=value.strip_edges().left(300)

func publication() -> void:
	if not model.publish(z.draft):
		note="Полка заполнена." if z.shelf.size()>=12 else "Добавьте название и текст во все главы."
		return
	z.draft=model.blank()
	push(LIBRARY120,z.shelf.size()-1)

func bookshelf120() -> void:
	if not z.shelf:
		hero("Моя полка",40,"До 12 книг")
		line(450,270,"Напишите первую главу и издайте книгу в городе или введите код друга.",28)
		return
	index=maxi(index,0)
	var b:Dictionary=z.shelf[index]
	hero(b.title,41+b.cover,GENRES120[b.genre]+"  ·  "+S.PEOPLE[b.hero])
	inset(place(57+b.hero),x-206,176,154)
	var autograph:int=z.autograph[index]
	line(446,161,"Отзыв  ·  "+who((index*3+b.hero)%35)+"\n"+REVIEWS[b.genre],24,true)
	button(624,"Открыть книгу",read120)
	button(723,"Встреча с читателем" if not autograph else "Автограф для "+who(autograph-1),push.bind(SIGN120,index),ui.VIOLET)
	button(821,"Поделиться кодом",share120,RUST)
	line(915,58,note if note else "Книга %d / %d" % [index+1,z.shelf.size()],22)
	arrows(z.shelf.size())

func share120() -> void:
	var code:String=model.code(z.shelf[index])
	if ui.browser: ui.browser.api.codes(ui.localize("Код книги"),code)
	else:
		DisplayServer.clipboard_set(code)
		note="Код книги скопирован"

func read120() -> void:
	book_id=index
	push(POSTCARD,0)

func read_chapter() -> void:
	var b:Dictionary=z.shelf[book_id]
	hero(b.title,41+b.art[index],"Глава %d / %d" % [index+1,b.art.size()])
	line(465,h-805,b.chapters[index],28)
	arrows(b.art.size())

func sign120() -> void:
	var i:int=(index*3+z.shelf[index].hero)%35
	hero(who(i),40,"Вечер автографов")
	inset(guest_tex(i),x,166,224)
	line(472,190,"Эту книгу я буду перечитывать. Спасибо!" if z.autograph[index] else "Можно мне на память ваш автограф? Хочу подарить этот экземпляр другу.",28,true)
	if not z.autograph[index]: button(749,"Подписать «"+z.shelf[index].title+"»",sign_for.bind(i))

func sign_for(i:int) -> void:
	z.autograph[index]=i+1
	model.talk_to(i,0)

func holiday120() -> void:
	index=maxi(index,0)
	var p:Array=M.FEASTS[index]
	var title:String=p[0]
	var birthday:bool=index==7
	if birthday: title+="  ·  "+(who(z.birthday) if z.birthday<35 else petname(z.birthday-35))
	hero(title,49+index,"Праздники  ·  %d / 8" % (index+1))
	if birthday:
		if z.birthday<35: inset(guest_tex(z.birthday),x+206,172,174)
		else: ui.ornament(pet_tex(z.birthday-35),Rect2(x+87,92,206,206))
	if result<0:
		line(455,142,p[1],26,true)
		if birthday:
			button(608,"Читатель  ›",next_birthday.bind(false),ui.VIOLET,0)
			button(608,"Питомец  ›",next_birthday.bind(true),ui.VIOLET,1)
		for j in 2: button(723+94*j,p[2+j],celebrate120.bind(j),ui.TEAL if j==0 else ui.VIOLET)
	else:
		line(436,130,p[2+result]+"  ·  "+p[4],25,true)
		tint_node([0,p[6]+25],Rect2(x-90,568,180,180))
		button(762,"В зал  ·  "+p[5],souvenir.bind(p[6]+25))
		button(861,"Праздновать ещё",set.bind("result",-1),ui.VIOLET)
		line(950,45,note,20)
	arrows(8)

func next_birthday(pet:bool) -> void:
	z.birthday=(35 if z.birthday<35 else 35+(z.birthday-34)%7) if pet else (z.birthday+1)%35

func celebrate120(j:int) -> void:
	result=j
	z.events[index]|=1<<j
	if index==7: z.birthday_done[z.birthday]=1
	if s.effects: ui.sound.bell.play()

func travel120() -> void:
	index=maxi(index,0)
	var data:Array=M.JOURNEYS[index]
	hero(data[0],41+index,"За городом  ·  %d / 8" % (index+1))
	if result<0 and screen==TRAVEL:
		line(441,208,data[1],26,true)
		for j in 2: button(663+j*98,data[2+j],arrive120.bind(j),ui.TEAL if j==0 else ui.VIOLET)
		if z.trip[index]: button(858,"Привезённые вещи",push.bind(SOUVENIRS,index),RUST)
	elif not z.trip[index]: button(735,"Поехать сюда",push.bind(TRAVEL,index))
	else:
		var k:int=result if result>=0 else (0 if z.trip[index]&1 else 1)
		line(436,126,data[4+k],25,true)
		tint_node([0,data[8]],Rect2(x-88,558,176,176))
		button(738,"Книга  ·  "+data[6],push.bind(TRIP120,index))
		button(837,"В зал  ·  "+data[7],keep120,ui.VIOLET)
		line(931,56,note,21)
	arrows(8)

func arrive120(j:int) -> void:
	result=j
	z.trip[index]|=1<<j
	z.souvenir=index+1
	if s.effects: ui.sound.steps.play()

func keep120() -> void:
	z.souvenir=index+1
	souvenir(M.JOURNEYS[index][8])

func trip_book() -> void:
	var q:Array=M.JOURNEYS[index]
	hero(q[6],41+index,"Из путешествия  ·  "+q[0])
	line(457,390,["Море сегодня ровное, как лист. Внуки попросили нарисовать остров. Пришлось сначала его найти.","С перевала видно, как облака обтекают вершину. Вчера я ещё считал эту гору концом света. Оказалось, за ней есть чайная.","Духи сушат под грибами шапки. Поутру ищите на шляпках светлые пятна. Это следы от бубенчиков.","На семи берегах я спрашивал, как называется дом. На каждом мне отвечали, подвигая к огню ещё один стул.","Дождь выводил на крыше имена рыцарей. Последним прозвучало имя оруженосца, который отпустил тучу.","На дне моря ещё горят окна. Рыбы читают при их свете старые вывески и учатся говорить на забытом языке.","Два билета на одну полку. Мы так долго по очереди рассказывали сказки, что до утра полка никому не понадобилась.","Остров хранит все оттенки осени. Только зелёный выставляют редко, по одному листочку в год."][index],29,true)

func post120() -> void:
	index=maxi(index,0)
	var m:Array=M.MAIL120[index]
	var n:int=z.mail[index]
	var author:String=m[1] if n<3 or index not in [2,7] else ["Аркадий","Рыжик"][int(index==7)]
	hero(author,39,m[0]+"  ·  Письма %d / 3" % n)
	var current:=mini(n,2) if result<0 else result
	line(440,220,m[2+current],28,true)
	if current>0: line(665,81,"Ваша открытка  ·  "+("Лунная" if (z.answers[index]>>(n-current))&1 else "Солнечная"),23)
	if n<3 and current==n:
		button(760,"Отправить солнечную открытку",model.send.bind(index,0))
		button(857,"Ответить лунной открыткой",model.send.bind(index,1),ui.VIOLET)
	else:
		line(742,97,"Марка «%s»  ·  Конверт «%s»" % [m[5],m[0]],24,true,RUST)
		button(853,"Перечитать  ·  %d / 3" % (current+1),set.bind("result",(current+1)%3),ui.VIOLET)
	arrows(8)
