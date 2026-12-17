extends RefCounted

const Garden = preload("res://garden.gd")
const Books = preload("res://restoration.gd")
const Cafe = preload("res://cafe.gd")
const Friends = preload("res://friends.gd")
enum Worker { GARDENER, BINDER, BARISTA }
const NAMES := ["Федя", "Агата", "Ника"]
const ROLES := ["Садовник", "Переплётчица", "Бариста"]
const RANKS := ["Новичок", "Знаток", "Мастер"]
const SALES := ["Букеты", "Блокноты", "Какао"]
const INTRO := [
	"Первую ромашку я вырастил в старой кружке. Теперь со мной целая стайка садовников!",
	"Слышите, как шуршит бумага? По звуку я узнаю, где у книги болит корешок.",
	"Я рисую на пенке героев любимых книг. Рыжик каждый раз просит свой портрет.",
]
const SALE := -1
const NONE := -2
# Число поручений после найма. До найма значение равно -1.
var jobs := PackedInt32Array([-1, -1, -1])
var assigned := -1
var target := NONE
var earnings := 0
var last := -1
var result := NONE

static func skill(n: int) -> int:
	return 3 if n >= 5 else (2 if n >= 2 else 1)

func can_hire(i: int, story) -> bool:
	match i:
		Worker.GARDENER: return true
		Worker.BINDER: return story.shifts >= 1
		Worker.BARISTA: return story.rooms.progress[Cafe.ROOM] >= 0
	return false

func hire(i: int, story) -> void:
	if can_hire(i, story) and jobs[i] < 0:
		jobs[i] = 0

# Запоминаем конкретную цель. Если игрок успеет сам, не трогаем следующую.
func pending(i: int, task: int, story) -> bool:
	if task == SALE:
		return true
	if task < 0 or task >= 9:
		return false
	match i:
		Worker.GARDENER:
			if task < 3:
				return story.garden.beds[task] <= 0
			return task < 6 and (story.garden.birds & (1 << (task - 3))) == 0
		Worker.BINDER:
			return story.restoration.step(floori(task / 3.0)) == task % 3
		Worker.BARISTA:
			return story.visits(task) > 0 and (story.recipes & (1 << task)) == 0
	return false

func next_task(i: int, story) -> int:
	for task in 9:
		if pending(i, task, story):
			return task
	return NONE

func assign(i: int, task: int, story) -> void:
	if i >= 0 and i < jobs.size() and jobs[i] >= 0 and pending(i, task, story):
		assigned = i
		target = task

func cancel() -> void:
	assigned = -1
	target = NONE

static func description(i: int, task: int) -> String:
	if task == SALE:
		return SALES[i]
	match i:
		Worker.GARDENER:
			return "Клумба · " + Garden.FLOWERS[task] if task < 3 else "Кормушка · " + Garden.BIRDS[task - 3]
		Worker.BINDER:
			return ["Очистка", "Рисунок", "Переплёт"][task % 3] + " · «" + Books.TITLES[floori(task / 3.0)] + "»"
		Worker.BARISTA:
			return Friends.person(task).name + " · «" + Cafe.ORDERS[task][1] + "»"
	return ""

func report() -> String:
	var reward := ""
	if result == SALE:
		var amount := skill(jobs[last] - 1)
		reward = " · +%d в копилку" % amount
	var message: String = ["Мне подарили пакетик семян!", "На обложках — лапки Рыжика.", "Даже у Рыжика молочные усы!"][last]
	if result != SALE:
		match last:
			Worker.GARDENER:
				message = "Уже можно собирать гербарий!" if result < 3 else "Слышите? Это нам поют."
			Worker.BINDER:
				message = ["Ни пылинки!", "Все кусочки на месте!", "Загляните под переплёт!"][result % 3]
			Worker.BARISTA:
				message = "Рецепт уже в нашей книге!"
	if jobs[last] in [2, 5]:
		message = "Новый ранг «%s»!" % RANKS[skill(jobs[last]) - 1]
	return description(last, result) + reward + "\n" + message

# Вызывается ровно при переходе из магазина в зал, когда смена уже учтена.
func finish(story) -> void:
	last = assigned
	result = target
	cancel()
	if last < 0:
		return
	if not pending(last, result, story):
		result = SALE
	if result == SALE:
		earnings += skill(jobs[last])
	elif last == Worker.GARDENER:
		if result < 3:
			story.garden.beds[result] = story.shifts
		else:
			var bird := result - 3
			story.garden.feed(bird, Garden.FAVORITES[bird])
	elif last == Worker.BINDER:
		var id := floori(result / 3.0)
		var book: Books = story.restoration
		match result % 3:
			Books.Step.CLEAN:
				for spot in Books.SPOTS:
					book.brush(id, spot)
			Books.Step.PUZZLE:
				for pos in book.pieces[id].size():
					book.swap(id, pos, book.pieces[id].find(pos))
			Books.Step.SEW:
				for hole in range(book.sewn[id], Books.PATHS[id].size()):
					book.stitch(id, Books.PATHS[id][hole])
	else:
		var dish: int = Cafe.ORDERS[result][0]
		story.serve(result, floori(dish / 3.0), dish % 3)
	jobs[last] += 1

func snapshot() -> Dictionary:
	return {"jobs": jobs.duplicate(), "assigned": assigned, "target": target,
		"earnings": earnings, "last": last, "result": result}

func restore(data: Dictionary) -> void:
	jobs = data.jobs
	assigned = data.assigned
	target = data.target
	earnings = data.earnings
	last = data.last
	result = data.result

static func valid_task(i: int, task: int, jobs: PackedInt32Array) -> bool:
	if i == -1:
		return task == NONE
	return i >= 0 and i < jobs.size() and jobs[i] >= 0 and task >= SALE and task < (6 if i == Worker.GARDENER else 9)

static func valid(data, shifts: int) -> bool:
	if not data is Dictionary or not data.get("jobs") is PackedInt32Array or data.jobs.size() != NAMES.size():
		return false
	for key in ["assigned", "target", "earnings", "last", "result"]:
		if not data.get(key) is int:
			return false
	var count := 0
	var limit := 0
	for n in data.jobs:
		if n < -1 or n > shifts:
			return false
		count += maxi(n, 0)
		limit += maxi(n, 0) + maxi(n - 2, 0) + maxi(n - 5, 0)
	if count > shifts or data.earnings < 0 or data.earnings > limit:
		return false
	if data.jobs[Worker.BINDER] >= shifts:
		return false
	if not valid_task(data.assigned, data.target, data.jobs) or not valid_task(data.last, data.result, data.jobs):
		return false
	return data.last < 0 or data.jobs[data.last] > 0
