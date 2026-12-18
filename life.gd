extends RefCounted

const News = preload("res://gazette.gd")
const FLOORS := ["Второй этаж", "Подвал", "Мансарда", "Балкон", "Оранжерея"]
const COST := [0, 3, 5, 6, 8]
const PETS := ["Рыжик", "Уголёк", "Снежок"]
const ITEMS := ["Кресло", "Лежанка", "Ковёр", "Дерево", "Свечи", "Пионы"]
const MILESTONES := [0, 4, 10, 20]
const LIMIT := 24

var day_event := -1
var decision := -1
var seen := 0
var people := PackedInt32Array([-1,-1,-1,-1,-1,-1])
var care_day := -1
var care := 0
var hearts := 0
var festivals := 0
var garland := -1
var floors := 1
# Одна нормированная точка привязки на каждый предмет в каждом зале.
var layout := PackedVector2Array()
var routes := PackedInt32Array([0,0,0])
var magic := 0
var deliveries := 0
var parcel_day := -1
var books: Array = []
var draft := ""
var cover := 0
var genre := 0
var finish := 0

func _init() -> void:
	layout.resize(FLOORS.size() * ITEMS.size())
	layout.fill(Vector2.ZERO)

static func bits(n: int) -> int:
	var total := 0
	while n > 0:
		total += n & 1
		n >>= 1
	return total

func points() -> int:
	return bits(seen) + people.count(-2) + bits(festivals) + routes.count(3) + bits(magic) + deliveries + books.size() + mini(hearts / 3, 3)

func level() -> int:
	var n := 0
	while n < 3 and points() >= MILESTONES[n + 1]:
		n += 1
	return n

# Один перемешанный круг в неделю. При загрузке и просмотре меню очередь не меняется.
static func event_id(s) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.order, s.week])
	var order := range(News.EVENTS.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var prev = order[i]
		order[i] = order[j]
		order[j] = prev
	return order[s.day - 1]

static func day(s) -> int:
	return (s.week - 1) * 7 + s.day - 1

func decide(s, option: int) -> void:
	if option in [0, 1] and day_event != day(s):
		day_event = day(s)
		decision = option
		seen |= 1 << event_id(s)

func visit(i: int, shifts: int) -> void:
	if i >= 0 and i < people.size() and people[i] >= 0 and shifts >= people[i] + 2:
		people[i] = -2

func adoptable(i: int) -> bool:
	return i >= 0 and i < PETS.size() and hearts >= i * 3

func pamper(s, pet: int, action: int) -> void:
	if not adoptable(pet) or action not in [0,1,2]:
		return
	if care_day != day(s):
		care = 0
		care_day = day(s)
	var flag := 1 << (pet * 3 + action)
	if not (care & flag):
		care |= flag
		hearts += 1

func wear(id: int) -> void:
	if id >= 0 and id < 4 and festivals & (1 << id):
		garland = -1 if garland == id else id

func unlock(i: int, available: int) -> void:
	if i >= 0 and i < FLOORS.size() and available >= COST[i]:
		floors |= 1 << i

static func spent(mask: int) -> int:
	var total := 0
	for i in COST.size():
		if mask & (1 << i):
			total += COST[i]
	return total

func place(room: int, item: int, pos: Vector2) -> void:
	if room >= 0 and room < FLOORS.size() and floors & (1 << room) and item >= 0 and item < level() + 3:
		layout[room * ITEMS.size() + item] = Vector2.ZERO if pos == Vector2.ZERO else pos.clamp(Vector2(0.16,0.65), Vector2(0.84,0.97))

func spell(world: int, option: int) -> void:
	if world >= 0 and world < 3 and routes[world] == 3 and option in [0, 1]:
		magic |= 1 << (world * 2 + option)

func publish(shifts: int) -> void:
	var title := draft.strip_edges()
	if title.is_empty() or title.length() > LIMIT or books.size() >= 6:
		return
	books.append({"title": title, "cover":cover, "genre":genre, "finish":finish, "shift":shifts})
	draft = ""

func snapshot() -> Dictionary:
	return {
		"day_event":day_event, "decision":decision, "seen":seen, "people":people.duplicate(),
		"care_day":care_day, "care":care, "hearts":hearts, "festivals":festivals, "garland":garland,
		"floors":floors, "layout":layout.duplicate(), "routes":routes.duplicate(), "magic":magic,
		"deliveries":deliveries, "parcel_day":parcel_day, "books":books.duplicate(true),
		"draft":draft, "cover":cover, "genre":genre, "finish":finish,
	}

func restore(data: Dictionary) -> void:
	for key in snapshot():
		set(key, data[key])

static func valid(data, today: int, shifts: int) -> bool:
	if not data is Dictionary:
		return false
	var blank = new()
	var template: Dictionary = blank.snapshot()
	for key in template:
		if typeof(data.get(key)) != typeof(template[key]):
			return false
	if data.people.size() != 6 or data.routes.size() != 3 or data.layout.size() != 30:
		return false
	for i in data.people:
		if i < -2 or i > shifts or (i == -2 and shifts < 2):
			return false
	for key in ["day_event","care_day","parcel_day"]:
		if data[key] < -1 or data[key] > today:
			return false
	if data.decision not in [-1,0,1] or (data.day_event == -1) != (data.decision == -1) or data.seen < 0 or data.seen > 127:
		return false
	if data.care < 0 or data.care > 511 or data.hearts < bits(data.care) or data.hearts > 9 * (today + 1):
		return false
	if data.festivals < 0 or data.festivals > 15 or data.garland < -1 or data.garland > 3 or (data.garland >= 0 and not (data.festivals & (1 << data.garland))):
		return false
	if data.magic < 0 or data.magic > 63 or data.floors < 1 or data.floors > 31 or not (data.floors & 1):
		return false
	for i in 3:
		if data.routes[i] < 0 or data.routes[i] > 3 or (data.routes[i] < 3 and data.magic & (3 << (2*i))):
			return false
	if data.deliveries < 0 or data.deliveries > 6 or data.deliveries > today + 1 or (data.deliveries == 0) != (data.parcel_day == -1):
		return false
	if data.books.size() > 6 or data.draft.length() > LIMIT or "\n" in data.draft:
		return false
	for i in range(-1,data.books.size()):
		var entry = data if i < 0 else data.books[i]
		if not entry is Dictionary:
			return false
		for field in ["cover","genre","finish"]:
			if not entry.get(field) is int or entry[field] < 0 or entry[field] > (1 if field == "finish" else 2):
				return false
		if i >= 0 and (not entry.get("title") is String or entry.title.strip_edges().is_empty() or entry.title.length() > LIMIT or not entry.get("shift") is int or entry.shift < 0 or entry.shift > shifts):
			return false
	blank.restore(data)
	for j in 30:
		var pos: Vector2 = data.layout[j]
		if pos != Vector2.ZERO and (not pos.is_finite() or pos.x < 0.1599 or pos.x > 0.8401 or pos.y < 0.6499 or pos.y > 0.9701 or not (data.floors & (1 << (j / 6))) or j % 6 >= 3 + blank.level()):
			return false
	return true
