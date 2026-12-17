extends RefCounted

enum Step { CLEAN, PUZZLE, SEW, DONE }
const TITLES := ["Маяк для кита", "Сад за калиткой", "Трамвай над городом"]
const COLORS := [Color("#164f69"), Color("#215b48"), Color("#53386b")]
const GRIDS := [Vector2i(3, 2), Vector2i(4, 2), Vector2i(4, 3)]
const START := [
	[4, 3, 0, 5, 2, 1],
	[7, 5, 4, 1, 0, 6, 3, 2],
	[6, 3, 9, 8, 11, 0, 7, 4, 2, 10, 5, 1],
]
# Номера отверстий на двух краях корешка. У каждого тома свой шов.
const PATHS := [
	[0, 5, 6, 1, 2, 7, 8, 3, 4, 9],
	[5, 0, 6, 1, 7, 2, 8, 3, 9, 4],
	[0, 6, 2, 8, 4, 9, 3, 7, 1, 5],
]
const SIGNATURES := ["Илья, смотритель маяка", "Лида, садовница", "Егор, вагоновожатый"]
const NOTES := [
	"Лида, я нашёл в лодке ключ от нашего сада. Завтра пришлю его с первой почтой. А пока спрятал на рисунке, чтобы ты не забыла, какой он.",
	"Егор, калитка открылась! Лис спал прямо на дорожке. Под яблоней стоит старый сундук. Поможешь отвезти его в город?",
	"Илья, сегодня вёз в трамвае целую библиотеку. В каждом окне кто-нибудь читал. Даже лис проехал с нами три остановки.",
]
const EPILOGUE := "На обороте трёх записок сложился адрес вашей библиотеки. В старом каталоге под первым номером записано «Сундук книг из сада. Приняли у трёх друзей и одного лиса»."
const SPOTS := 6
const CLEAN_MASK := (1 << SPOTS) - 1

var cleaned := PackedInt32Array([0, 0, 0])
var sewn := PackedInt32Array([0, 0, 0])
var pieces: Array = []

func _init() -> void:
	for order in START:
		pieces.append(PackedInt32Array(order))

func correct(id: int) -> int:
	var total := 0
	for i in pieces[id].size():
		total += int(pieces[id][i] == i)
	return total

func step(id: int) -> Step:
	if cleaned[id] != CLEAN_MASK:
		return Step.CLEAN
	if correct(id) != pieces[id].size():
		return Step.PUZZLE
	if sewn[id] < PATHS[id].size():
		return Step.SEW
	return Step.DONE

func finished() -> int:
	var total := 0
	for id in TITLES.size():
		total += int(step(id) == Step.DONE)
	return total

func brush(id: int, spot: int) -> void:
	if id >= 0 and id < TITLES.size() and spot >= 0 and spot < SPOTS:
		cleaned[id] |= 1 << spot

func swap(id: int, a: int, b: int) -> void:
	if id < 0 or id >= TITLES.size() or step(id) != Step.PUZZLE:
		return
	var order: PackedInt32Array = pieces[id]
	if a < 0 or b < 0 or a >= order.size() or b >= order.size():
		return
	var temp := order[a]
	order[a] = order[b]
	order[b] = temp

func stitch(id: int, hole: int) -> bool:
	if id < 0 or id >= TITLES.size() or step(id) != Step.SEW or PATHS[id][sewn[id]] != hole:
		return false
	sewn[id] += 1
	return true

func snapshot() -> Dictionary:
	var orders := []
	for order in pieces:
		orders.append(order.duplicate())
	return {"cleaned": cleaned.duplicate(), "sewn": sewn.duplicate(), "pieces": orders}

func restore(data: Dictionary) -> void:
	cleaned = data.cleaned
	sewn = data.sewn
	pieces = data.pieces

static func valid(data) -> bool:
	if not data is Dictionary or not data.get("pieces") is Array or data.pieces.size() != TITLES.size():
		return false
	for field in ["cleaned", "sewn"]:
		if not data.get(field) is PackedInt32Array or data[field].size() != TITLES.size():
			return false
	for id in TITLES.size():
		if data.cleaned[id] < 0 or data.cleaned[id] > CLEAN_MASK:
			return false
		if data.sewn[id] < 0 or data.sewn[id] > PATHS[id].size():
			return false
		var tiles = data.pieces[id]
		if not tiles is PackedInt32Array or tiles.size() != START[id].size():
			return false
		if data.cleaned[id] != CLEAN_MASK and tiles != PackedInt32Array(START[id]):
			return false
		for i in tiles.size():
			if not tiles.has(i) or (data.sewn[id] > 0 and tiles[i] != i):
				return false
	return true
