extends RefCounted

const Hearthbook=preload("res://hearthbook.gd")
var hearthbook:=Hearthbook.new()
const Skyline=preload("res://skyline.gd")
var skyline:=Skyline.new()
const Harbor=preload("res://harbor.gd")
var harbor:=Harbor.new()
const Festival = preload("res://festival.gd")
var festival := Festival.new()
const District = preload("res://district.gd")
var district := District.new()
const Hearth=preload("res://hearth.gd")
var hearth:=Hearth.new()
const Era = preload("res://era.gd")
var era:=Era.new()
const Legacy = preload("res://legacy.gd")
var legacy := Legacy.new()
const World = preload("res://world.gd")
var world := World.new()
const Life = preload("res://life.gd")
const Catalog = preload("res://catalog.gd")
const Schedule = preload("res://schedule.gd")
const Night = preload("res://night.gd")
const Weather = preload("res://weather.gd")
const Friends = preload("res://friends.gd")
const Rooms = preload("res://rooms.gd")
const Letters = preload("res://letters.gd")
const Seasons = preload("res://seasons.gd")
const Readings = preload("res://readings.gd")
const Cafe = preload("res://cafe.gd")
const Garden = preload("res://garden.gd")
const Restoration = preload("res://restoration.gd")
const Afterword = preload("res://afterword.gd")
const Mystery = preload("res://mystery.gd")
const Apartment = preload("res://apartment.gd")
const City = preload("res://city.gd")
const Staff = preload("res://staff.gd")
const Achievements = preload("res://achievements.gd")
const PRICE := 3
const DAYS := Schedule.DAYS
enum Stage { REQUEST, THANKS, SHOP, HALL, MORNING, MEMORY, FINAL, GALLERY }
const PAID := [Stage.HALL, Stage.MORNING, Stage.MEMORY, Stage.FINAL, Stage.GALLERY]
enum Mood { HAPPY, SURPRISED, DISAPPOINTED }
enum Line { REQUEST, HINT, FEEDBACK }

enum Lesson { NEW, ACTIVE, DONE }
var lesson := Lesson.NEW
var simple_menu := 0
var idle_tips := 1
var pet_day := 0
var calendar_day: int:
	get: return (week - 1) * DAYS + day

func pet() -> void:
	pet_day = calendar_day

var life := Life.new()
var order := Schedule.generate()
var restoration := Restoration.new()
var afterword := Afterword.new()
var mystery := Mystery.new()
var home := Apartment.new()
var city := City.new()
var staff := Staff.new()
var garden := Garden.new()
var rooms := Rooms.new()
var shifts: int:
	get: return (week - 1) * DAYS + day - 1 + int(stage in PAID)
var extra_funds: int:
	get: return staff.earnings + legacy.gold - Apartment.cost(home.purchases) - Life.spent(life.floors)
var savings: int:
	get: return Rooms.balance(shifts, rooms.progress) + extra_funds
var weather := Weather.new()
var sky: int:
	get: return weather.forecast[day - 1]
var week := 1
var seasons := Seasons.new()
var season: int:
	get: return Seasons.current(week)
# Неделя, с которой расписание включает Асю, Марка и Зою.
var debut := 2
var wave: int:
	get: return maxi(0, week - debut + 1)
var day := 1
var track := 0
# Семь портретов и семь историй за повторные встречи.
var album := 0
var readings := 0
const FULL_ALBUM := (1 << 14) - 1

const BOOKMARKS := 7
var bookmarks := 0
var hiding_place := -1
# Один бит на смену. 0 — левый предмет, 1 — правый.
var choices := 0
var music_level := 5
var effects_level := 5
var music := 1
var effects := 1
var stage := Stage.REQUEST
var visitor := 0
var line := Line.REQUEST
var selected := -1
var last_try := -1
var decor := -1
var framed := -1
var letters := 0
var recipes := 0
var statuette := -1

static func report(data: Dictionary) -> Achievements:
	var completed: int = (data.day - 1) * Schedule.PER_DAY + data.visitor + int(data.stage != Stage.REQUEST)
	var paid: int = (data.week - 1) * DAYS + data.day - 1 + int(data.stage in PAID)
	return Achievements.new(data, completed, paid)

func achievements() -> Achievements:
	return report(snapshot())

func display_reward(id: int) -> void:
	if achievements().unlocked(id):
		statuette = -1 if statuette == id else id

func serve(guest: int, base: int, extra: int) -> bool:
	if rooms.progress[Cafe.ROOM] < 0 or guest < 0 or guest >= Cafe.ORDERS.size() or visits(guest) == 0:
		return false
	if base < 0 or base >= Cafe.BASES.size() or extra < 0 or extra >= Cafe.EXTRAS.size():
		return false
	if base * Cafe.EXTRAS.size() + extra != Cafe.ORDERS[guest][0]:
		return false
	recipes |= 1 << guest
	return true

func can_read() -> bool:
	return week >= 3 and album == FULL_ALBUM

func record_reading(chapter: int, ending: int) -> bool:
	if not can_read() or chapter < 0 or chapter >= Readings.TALES.size() or ending not in [0, 1]:
		return false
	readings |= 1 << (chapter * 2 + ending)
	return true

func letter_progress(index: int) -> int:
	return Letters.progress(index, week, order, (day - 1) * Schedule.PER_DAY + issued)

func write_letter(index: int, choice: int) -> void:
	if index < 0 or index >= Letters.MAIL.size() or choice not in [0, 1]:
		return
	if letter_progress(index) > 0 and Letters.choice(letters, index) < 0:
		letters |= (choice + 1) << (index * 2)

func postcard_count() -> int:
	var total := 0
	for i in Letters.MAIL.size():
		if Letters.choice(letters, i) >= 0 and letter_progress(i) == 2:
			total += 1
	return total

func visits(index: int) -> int:
	return Friends.visits(index, week, order, (day - 1) * Schedule.PER_DAY + issued, debut)

func hang(index: int) -> void:
	if index >= 0 and index < Friends.PORTRAITS.size() and visits(index) >= Friends.MILESTONES[-1]:
		framed = -1 if index == framed else index

var reader: Dictionary:
	get: return visit(visitor)

func visit(index: int) -> Dictionary:
	var pos := (day - 1) * Schedule.PER_DAY + index
	return Schedule.person(order[pos]) if week == 1 else Night.person(order[pos], week, pos, wave)

var guest_id: int:
	get:
		var id: int = reader.portrait - Night.FIRST_PORTRAIT
		return id if id >= 0 and id < Night.GUESTS.size() else -1

func has_portrait(id: int) -> bool:
	return (album & (1 << id)) != 0

func has_secret(id: int) -> bool:
	return (album & (1 << (id + Night.GUESTS.size()))) != 0

func portrait_count() -> int:
	var count := 0
	for i in Night.GUESTS.size():
		count += int(has_portrait(i))
	return count

func next_week() -> void:
	if stage not in [Stage.FINAL, Stage.GALLERY]:
		return
	district.close_week(week)
	week += 1
	hearth.new_day()
	harbor.grow(calendar_day)
	day = 1
	order = Night.generate(wave)
	weather.new_week()
	rooms.today = 0
	visitor = 0
	line = Line.REQUEST
	stage = Stage.REQUEST
	selected = -1
	last_try = -1
	decor = -1

var mood: Mood:
	get:
		if stage != Stage.REQUEST or line != Line.FEEDBACK or selected >= 0:
			return Mood.HAPPY
		return Mood.SURPRISED if reader.options[last_try] == reader.surprise else Mood.DISAPPOINTED

var speech: String:
	get:
		match line:
			Line.HINT: return reader.hint
			Line.FEEDBACK: return reader.replies[last_try]
			_: return reader.request

# Выдачи идут строго по порядку. Повторное открытие экрана не меняет баланс.
var issued: int:
	get: return visitor + int(stage != Stage.REQUEST)

var stars: int:
	get: return issued - (PRICE if stage in PAID else 0)

func book(index: int) -> Dictionary:
	return Catalog.BOOKS[reader.options[index]]

func ask() -> void:
	if stage == Stage.REQUEST and hiding_place == -1:
		line = Line.REQUEST if line == Line.HINT else Line.HINT

func choose(index: int) -> void:
	if stage == Stage.REQUEST and hiding_place == -1 and index >= 0 and index < reader.options.size():
		selected = -1 if selected == index else index

func give() -> void:
	if stage != Stage.REQUEST or selected == -1:
		return
	last_try = selected
	selected = -1
	line = Line.FEEDBACK
	world.lend(reader,reader.options[last_try] == reader.answer)
	if reader.options[last_try] == reader.answer:
		hearthbook.remember(reader.portrait,last_try%2,calendar_day)
		hearthbook.begin_day(calendar_day)
		legacy.issue(self)
		hearth.issue(self,reader.portrait,world.loans[reader.portrait])
		era.lend(Era.SIZE+world.loans[reader.portrait],reader.portrait,self)
		if guest_id >= 0:
			var offset := Night.GUESTS.size() if has_portrait(guest_id) else 0
			album |= 1 << (guest_id + offset)
		stage = Stage.THANKS

func advance() -> void:
	if stage == Stage.HALL and day == DAYS:
		stage = Stage.FINAL
	elif stage == Stage.HALL and day == 1 and week == 1:
		stage = Stage.MORNING
		rooms.today = 0
	elif stage in [Stage.HALL, Stage.MORNING, Stage.MEMORY]:
		if stage == Stage.HALL:
			rooms.today = 0
		day += 1
		hearth.new_day()
		harbor.grow(calendar_day)
		weather.new_day()
		visitor = 0
		last_try = -1
		line = Line.REQUEST
		stage = Stage.REQUEST
		decor = -1
	elif stage == Stage.THANKS:
		if issued == Catalog.READERS.size():
			stage = Stage.SHOP
		else:
			visitor += 1
			stage = Stage.REQUEST
			last_try = -1
			line = Line.REQUEST
			# Расписание определяет одну из двух пауз за день.
			var first := order[(day - 1) * Schedule.PER_DAY]
			if bookmarks < BOOKMARKS and visitor == 1 + first % 2:
				hiding_place = randi_range(0, 2)

func search(place: int) -> bool:
	if hiding_place == -1 or place != hiding_place:
		return false
	bookmarks += 1
	hiding_place = -1
	return true

func skip_search() -> void:
	hiding_place = -1

func preview(index: int) -> void:
	if stage == Stage.SHOP and index >= 0 and index < 2:
		decor = index

func buy() -> void:
	if stage == Stage.SHOP and decor >= 0 and stars >= PRICE:
		choices = (choices & ~(1 << (day - 1))) | (decor << (day - 1))
		stage = Stage.HALL
		if lesson == Lesson.ACTIVE: lesson = Lesson.DONE
		staff.finish(self)
		legacy.close_day(self)

func item_index(number: int) -> int:
	var side := (choices >> (number - 1)) & 1
	if number == day and stage == Stage.SHOP and decor >= 0:
		side = decor
	return (number - 1) * 2 + side

func toggle_hall() -> void:
	if stage == Stage.FINAL:
		stage = Stage.GALLERY
	elif stage == Stage.GALLERY:
		stage = Stage.FINAL
	if stage == Stage.MORNING:
		stage = Stage.MEMORY
	elif stage == Stage.MEMORY:
		stage = Stage.MORNING

func snapshot() -> Dictionary:
	return {"version": 34, "hearthbook":hearthbook.snapshot(), "skyline":skyline.snapshot(), "harbor":harbor.snapshot(), "festival":festival.snapshot(), "district":district.snapshot(), "lesson":lesson, "simple_menu":simple_menu, "idle_tips":idle_tips, "pet_day":pet_day,
		"hearth":hearth.snapshot(), "era":era.snapshot(), "legacy": legacy.snapshot(), "world": world.snapshot(), "life": life.snapshot(), "afterword": afterword.snapshot(), "music_level": music_level, "effects_level": effects_level, "mystery": mystery.snapshot(), "home": home.snapshot(), "city": city.progress.duplicate(), "staff": staff.snapshot(), "statuette": statuette, "restoration": restoration.snapshot(), "garden": garden.snapshot(), "recipes": recipes, "readings": readings, "seasons": seasons.snapshot(), "letters": letters, "debut": debut, "rooms": rooms.snapshot(), "framed": framed, "weather": weather.snapshot(), "week": week, "album": album, "track": track,
		"bookmarks": bookmarks, "hiding_place": hiding_place,
		"order": order, "day": day, "choices": choices,
		"music": music, "effects": effects, "visitor": visitor, "stage": stage, "line": line,
		"selected": selected, "last_try": last_try, "decor": decor}

func save(path: String) -> Error:
	var file := ConfigFile.new()
	file.set_value("game", "shift", snapshot())
	var error := file.save(path + ".tmp")
	if error != OK:
		return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"),
		ProjectSettings.globalize_path(path))

func restore(path: String) -> bool:
	var file := ConfigFile.new()
	if not FileAccess.file_exists(path) or file.load(path) != OK:
		return false
	var data = file.get_value("game", "shift", {})
	if not data is Dictionary:
		return false
	if data.get("version") == 1:
		if data.get("stage") not in [Stage.REQUEST, Stage.THANKS, Stage.SHOP, Stage.HALL, Stage.MORNING, Stage.MEMORY]:
			return false
		data.version = 2
		data.day = 1
		data.choices = int(data.stage >= Stage.HALL and data.get("decor") == 1)
		data.music = 1
		data.effects = 1
	if data.get("version") == 2:
		if not data.get("day") is int or data.day < 1 or data.day > DAYS:
			return false
		data.order = Schedule.generate(data.day)
		data.version = 3
	if data.get("version") == 3:
		data.version = 4
		data.week = 1
		data.album = 0
		data.track = 0
	if data.get("version") == 4:
		data.version = 5
		data.bookmarks = 0
		data.hiding_place = -1
	if data.get("version") == 5:
		data.version = 6
		data.weather = Weather.new().snapshot()
	if data.get("version") == 6:
		data.version = 7
		data.framed = -1
	if data.get("version") == 7:
		data.version = 8
		data.rooms = Rooms.new().snapshot()
	if data.get("version") == 8:
		if not data.get("week") is int:
			return false
		data.version = 9
		data.debut = data.week + 1
	if data.get("version") == 9:
		data.version = 10
		data.letters = 0
	if data.get("version") == 10:
		data.version = 11
		data.seasons = Seasons.new().snapshot()
	if data.get("version") == 11:
		data.version = 12
		data.readings = 0
	if data.get("version") == 12:
		data.version = 13
		data.recipes = 0
	if data.get("version") == 13:
		data.version = 14
		data.garden = Garden.new().snapshot()
	if data.get("version") == 14:
		data.version = 15
		data.restoration = Restoration.new().snapshot()
	if data.get("version") == 15:
		data.version = 16
		data.statuette = -1
	if data.get("version") == 16:
		data.version = 17
		data.staff = Staff.new().snapshot()
	if data.get("version") == 17:
		data.version = 18
		data.city = City.new().progress
	if data.get("version") == 18:
		data.version = 19
		data.home = Apartment.new().snapshot()
	if data.get("version") == 19:
		data.version = 20
		data.mystery = Mystery.new().snapshot()
	if data.get("version") == 20:
		data.version = 21
		data.music_level = 5
		data.effects_level = 5
		data.afterword = Afterword.new().snapshot()
	if data.get("version") == 21:
		data.version = 22
		data.life = Life.new().snapshot()
	if data.get("version") == 22:
		data.version = 23
		if not data.has("world"): data.world = World.new().snapshot()
	if data.get("version") == 23:
		data.version = 24
		if not data.has("legacy"): data.legacy = Legacy.new().snapshot()
	if data.get("version")==24:
		if not data.get("legacy") is Dictionary or not data.get("world") is Dictionary: return false
		data.version=25
		if not data.has("era"):
			var era_old:=Era.new()
			var loans=data.world.get("loans")
			if not loans is PackedInt32Array or loans.size()!=21: return false
			for i in 21:
				if loans[i]>=0: era_old.record(Era.SIZE+loans[i],i,0)
			data.era=era_old.snapshot()
		if not data.legacy.has("later"):
			data.legacy.later=0
			data.legacy.pinned=-1
			if data.legacy.get("deck") is int and data.get("order") is PackedInt32Array and data.get("day") is int and data.get("week") is int and data.day>0 and data.week>0:
				var previous:=Legacy.new()
				previous.deck=data.legacy.deck
				data.legacy.pinned=previous.shuffled(data,32)
	if data.get("version")==25:
		data.version=26
		if not data.has("hearth"): data.hearth=Hearth.new().snapshot()
	if data.get("version")==26 and data.get("world") is Dictionary:
		data.version=27
		data.world.merge({"rest_sound":0, "tales":0})
	if data.get("version")==27 and data.get("world") is Dictionary:
		data.version=28
		data.world.mail=0
	if data.get("version")==28:
		# Старые профили сохраняют полное меню, без повторного приглашения.
		data.version=29
		data.merge({"lesson":Lesson.DONE, "simple_menu":0, "idle_tips":1, "pet_day":0})
	if data.get("version")==29:
		data.version=30
		data.merge({"district":District.new().snapshot()})
	if data.get("version")==30:
		data.version=31
		data.merge({"festival":Festival.new().snapshot()})
	if data.get("version")==31:
		data.version=32
		data.merge({"harbor":Harbor.new().snapshot()})
		if data.harbor is Dictionary and data.get("festival") is Dictionary: data.harbor.free=data.festival.get("free",0)
	if data.get("version")==32:
		data.version=33
		data.merge({"skyline":Skyline.new().snapshot()})
	if data.get("version")==33:
		data.version=34
		if data.get("harbor") is Dictionary and data.harbor.get("seen") is PackedInt32Array and data.harbor.seen.size()==100:
			data.harbor.seen.resize(200)
		data.merge({"hearthbook":Hearthbook.new().snapshot()})
	if not valid(data):
		return false
	hearthbook.f=data.hearthbook
	skyline.f=data.skyline
	harbor.f=data.harbor
	festival.data = data.festival
	district.state = data.district
	lesson = data.lesson
	simple_menu = data.simple_menu
	idle_tips = data.idle_tips
	pet_day = data.pet_day
	seasons.progress = data.seasons.progress
	seasons.layout = data.seasons.layout
	seasons.hanging = data.seasons.hanging
	letters = data.letters
	rooms.progress = data.rooms.progress
	rooms.today = data.rooms.today
	hearth.restore(data.hearth)
	era.restore(data.era)
	legacy.restore(data.legacy)
	world.restore(data.world)
	life.restore(data.life)
	mystery.restore(data.mystery)
	afterword.restore(data.afterword)
	music_level = data.music_level
	effects_level = data.effects_level
	home.restore(data.home)
	city.progress = data.city
	staff.restore(data.staff)
	statuette = data.statuette
	framed = data.framed
	weather.restore(data.weather)
	bookmarks = data.bookmarks
	hiding_place = data.hiding_place
	week = data.week
	debut = data.debut
	album = data.album
	restoration.restore(data.restoration)
	garden.restore(data.garden)
	recipes = data.recipes
	readings = data.readings
	track = data.track
	order = data.order
	day = data.day
	choices = data.choices
	music = data.music
	effects = data.effects
	visitor = data.visitor
	stage = data.stage
	line = data.line
	selected = data.selected
	last_try = data.last_try
	decor = data.decor
	return true

func valid(data: Dictionary) -> bool:
	if not data.get("order") is PackedInt32Array:
		return false
	for field in snapshot():
		if field not in ["hearthbook","skyline","harbor","festival","district","hearth","era","legacy","world", "life", "afterword", "mystery", "home", "city", "staff", "order", "weather", "rooms", "seasons", "garden", "restoration"] and not data.get(field) is int:
			return false
	if data.week < 1 or data.track not in [0, 1, 2] or data.album < 0 or data.album > FULL_ALBUM:
		return false
	if data.readings < 0 or data.readings >= (1 << (Readings.TALES.size() * 2)):
		return false
	if data.readings and (data.week < 3 or data.album != FULL_ALBUM):
		return false
	if not Restoration.valid(data.get("restoration")):
		return false
	if not Seasons.valid(data.get("seasons"), data.week):
		return false
	if data.debut < 2 or data.debut > data.week + 1:
		return false
	var saved_wave: int = maxi(0, data.week - data.debut + 1)
	if data.week == 1:
		if data.album != 0 or not Schedule.valid(data.order):
			return false
	elif not Night.valid(data.order, saved_wave):
		return false
	if data.lesson not in [Lesson.NEW,Lesson.ACTIVE,Lesson.DONE] or data.simple_menu not in [0,1] or data.idle_tips not in [0,1]:
		return false
	if data.pet_day < 0 or data.pet_day > (data.week-1)*DAYS+data.day:
		return false
	if not District.valid(data.get("district"),data.week): return false
	if not Festival.valid(data.get("festival"),data.district,(data.week-1)*7+data.day): return false
	if data.version != 34 or not Hearthbook.valid(data.get("hearthbook")) or not Skyline.valid(data.get("skyline")) or not Harbor.valid(data.get("harbor")) or not Mystery.valid(data.get("mystery")) or not City.valid(data.get("city")) or data.visitor < 0 or data.visitor >= Catalog.READERS.size():
		return false
	if not Afterword.valid(data.get("afterword"), data.mystery.endings):
		return false
	if data.music_level < 1 or data.music_level > 5 or data.effects_level < 1 or data.effects_level > 5:
		return false
	if data.bookmarks < 0 or data.bookmarks > BOOKMARKS or data.hiding_place not in [-1, 0, 1, 2]:
		return false
	if data.hiding_place >= 0 and (data.bookmarks == BOOKMARKS or data.visitor == 0 or
			data.stage != Stage.REQUEST or data.line != Line.REQUEST or data.selected != -1 or data.last_try != -1):
		return false
	if data.stage not in Stage.values() or data.line not in Line.values():
		return false
	if data.day < 1 or data.day > DAYS or data.music not in [0, 1] or data.effects not in [0, 1]:
		return false
	if not Weather.valid(data.get("weather"), data.day):
		return false
	if data.stage in [Stage.MORNING, Stage.MEMORY] and (data.day != 1 or data.week != 1):
		return false
	if data.stage in [Stage.FINAL, Stage.GALLERY] and data.day != DAYS:
		return false
	var paid: bool = data.stage in PAID
	var completed_shifts: int = (data.week - 1) * DAYS + data.day - 1 + int(paid)
	if not Staff.valid(data.get("staff"), completed_shifts):
		return false
	if not Apartment.valid(data.get("home")):
		return false
	if not Life.valid(data.get("life"), (data.week - 1) * DAYS + data.day - 1, completed_shifts):
		return false
	if not Hearth.valid(data.get("hearth"),completed_shifts): return false
	if not Era.valid(data.get("era"),completed_shifts): return false
	if not Legacy.valid(data.get("legacy"),completed_shifts,data.week):
		return false
	if not World.valid(data.get("world"),completed_shifts,data.life):
		return false
	if data.world.mail >= 1<<preload("res://window_mail.gd").count(data.week): return false
	var extra: int = data.staff.earnings + data.legacy.gold - Apartment.cost(data.home.purchases) - Life.spent(data.life.floors)
	if not Rooms.valid(data.get("rooms"), completed_shifts, extra) or not Garden.valid(data.get("garden"), completed_shifts):
		return false
	if data.staff.jobs[Staff.Worker.BARISTA] >= 0 and data.rooms.progress[Cafe.ROOM] < 0:
		return false
	var available: int = DAYS if data.week > 1 else data.day - 1 + int(paid)
	if data.decor not in [-1, 0, 1] or data.choices < 0 or data.choices >= (1 << available):
		return false
	if paid and data.decor != ((data.choices >> (data.day - 1)) & 1):
		return false
	if data.stage in [Stage.REQUEST, Stage.THANKS] and data.decor != -1:
		return false
	var pos: int = (data.day - 1) * Schedule.PER_DAY + data.visitor
	if data.framed < -1 or data.framed >= Friends.PORTRAITS.size():
		return false
	var completed := pos + int(data.stage != Stage.REQUEST)
	if not Cafe.valid(data.recipes, data, completed):
		return false
	if not Letters.valid(data.letters, data.week, data.order, completed):
		return false
	if data.statuette != -1 and not Achievements.new(data, completed, completed_shifts).unlocked(data.statuette):
		return false
	if data.framed >= 0:
		if Friends.visits(data.framed, data.week, data.order, completed, data.debut) < Friends.MILESTONES[-1]:
			return false
	var id: int = data.order[pos]
	var person := Schedule.person(id) if data.week == 1 else Night.person(id, data.week, pos, saved_wave)
	for index in [data.selected, data.last_try]:
		if index < -1 or index >= person.options.size():
			return false
	if data.line == Line.FEEDBACK and data.last_try == -1:
		return false
	var correct: bool = data.last_try >= 0 and person.options[data.last_try] == person.answer
	if data.stage == Stage.REQUEST:
		return not correct
	if data.stage != Stage.THANKS and data.visitor != Catalog.READERS.size() - 1:
		return false
	return correct and data.selected == -1 and data.line == Line.FEEDBACK
