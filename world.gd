extends RefCounted

const Catalog = preload("res://catalog.gd")
const Life = preload("res://life.gd")
const Fireside = preload("res://fireside.gd")
const KEYS := ["library", "avatar", "quality", "battery", "seasonal", "fire", "rest_sound", "tales", "mail", "loans", "mistakes",
	"regulars", "returned", "gifts", "tokens", "volumes", "streets", "purchases", "sown", "watered",
	"basket", "vase", "parties", "host_day", "collar", "toy", "find_day", "lost", "chapter",
	"riddle", "choices", "endings", "design", "sizes", "plans"]
var library := "Между полок"
var avatar := 0
var quality := 1
var battery := 0
var seasonal := 0
var fire := 1
var rest_sound := 0
var tales := 0
var mail := 0
var loans := PackedInt32Array()
var regulars := PackedInt32Array()
var mistakes := 0
var returned := -1
var gifts := 0
var tokens := 3
var volumes := 0
var streets := 0
var purchases := 0
var sown := PackedInt32Array([-1,-1,-1,-1,-1,-1])
var watered := 0
var basket := 0
var vase := 0
var parties := 0
var host_day := -1
var collar := 0
var toy := 0
var find_day := -1
var lost := 0
var chapter := 0
var riddle := 0
var choices := 0
var endings := 0
# Шесть значений на зал — стиль, обои, пол, окно, дверь, стеллажи.
var design := PackedInt32Array()
var sizes := PackedInt32Array()
var plans := {}

func _init() -> void:
	loans.resize(21)
	loans.fill(-1)
	regulars.resize(21)
	design.resize(30)
	sizes.resize(30)
	sizes.fill(1)

func snapshot() -> Dictionary:
	var state := {}
	for key in KEYS:
		state[key] = get(key)
	return state.duplicate(true)

func restore(data: Dictionary) -> void:
	for key in KEYS:
		set(key,data[key])

func earn(n := 1) -> void:
	volumes = mini(350,volumes+n)
	tokens += n

func lend(reader: Dictionary, success: bool) -> void:
	var id: int = reader.portrait
	if not success:
		mistakes |= 1 << id
		return
	if loans[id] >= 0:
		take_back(id)
	regulars[id] += 1
	loans[id] = Catalog.BOOKS.keys().find(reader.answer)
	returned = -1
	earn()

func take_back(id: int) -> void:
	if loans[id] < 0: return
	returned = loans[id]
	loans[id] = -1
	if regulars[id] >= 2 and not gifts & (1 << id):
		gifts |= 1 << id
		earn(2)

func solve_place(i: int) -> void:
	if not streets & (1<<i):
		streets |= 1<<i
		earn(2)

func buy(i: int) -> void:
	if i in range(6) and streets & (1<<i) and not purchases & (1<<i) and tokens >= 3:
		purchases |= 1<<i
		tokens -= 3
		if i==3: volumes=mini(350,volumes+5)

func tend(i: int, shifts: int) -> void:
	if i >= 4 and not (purchases & 1): return
	if sown[i] == -1:
		sown[i] = shifts
	elif not watered & (1<<i):
		watered |= 1<<i
		sown[i] = shifts
	elif shifts >= sown[i]+1:
		sown[i] = -1
		watered &= ~(1<<i)
		basket |= 1<<i
		earn()

func arrange() -> void:
	if Life.bits(basket) >= 3:
		vase = basket
		basket = 0

func host(i: int, day: int) -> void:
	if day != host_day:
		host_day = day
		parties |= 1<<i
		earn(2)

func search(day: int) -> void:
	if day != find_day:
		find_day = day
		lost = mini(lost+1,6)
		earn()

func resolve(side: int) -> void:
	if chapter >= 10 or riddle != 2 or side not in [0,1]: return
	choices |= side << chapter
	chapter += 1
	riddle = 0
	if chapter == 10 and not endings & (1 << ending()):
		endings |= 1 << ending()
		earn(3)

func ending() -> int:
	var n := Life.bits(choices)
	return 0 if n < 4 else (1 if n < 7 else 2)

func replay() -> void:
	if chapter == 10:
		chapter = 0
		choices = 0
		riddle = 0

func plan(l,room: int,slot: int,store: bool) -> void:
	var start := room*6
	var key := room*3+slot
	if store:
		plans[key] = [design.slice(start,start+6),sizes.slice(start,start+6),l.layout.slice(start,start+6)]
	elif plans.has(key):
		for i in 6:
			design[start+i] = plans[key][0][i]
			sizes[start+i] = plans[key][1][i]
			l.layout[start+i] = plans[key][2][i]

static func bounded(a, count: int, low: int, high: int) -> bool:
	if not a is PackedInt32Array or a.size() != count: return false
	for i in a:
		if i < low or i > high: return false
	return true

static func valid(d, shifts: int, life: Dictionary) -> bool:
	if not d is Dictionary: return false
	for key in KEYS:
		if key not in ["loans","regulars","design","sizes","plans","sown","library"] and (not d.get(key) is int or d[key] < (-1 if key in ["returned","find_day","host_day"] else 0)):
			return false
	if not d.get("library") is String or d.library.length() > 22 or "\n" in d.library: return false
	var limits := {"mail":(1<<preload("res://window_mail.gd").LETTERS.size())-1,"avatar":5,"quality":1,"battery":1,"seasonal":1,"fire":1,"rest_sound":Fireside.SOUNDS.size()-1,"tales":(1 << (Fireside.TALES.size() * 2)) - 1,"volumes":350,"streets":63,
		"purchases":63,"watered":63,"basket":63,"vase":63,"parties":63,"host_day":shifts,"find_day":shifts,
		"returned":Catalog.BOOKS.size()-1,"collar":3,"toy":2,"lost":6,"chapter":10,"riddle":2,"endings":7,
		"mistakes":2097151,"gifts":2097151}
	for key in limits:
		if d[key] > limits[key]: return false
	if d.choices >= 1<<d.chapter or d.purchases & ~d.streets: return false
	if not bounded(d.get("loans"),21,-1,Catalog.BOOKS.size()-1) or not bounded(d.get("regulars"),21,0,3*(shifts+1)): return false
	if not bounded(d.get("sown"),6,-1,shifts) or not bounded(d.get("design"),30,0,4) or not bounded(d.get("sizes"),30,0,2): return false
	if not d.get("plans") is Dictionary or d.plans.size() > 15: return false
	for key in d.plans:
		var plan = d.plans[key]
		if not key is int or key < 0 or key >= 15 or not plan is Array or plan.size()!=3: return false
		if not bounded(plan[0],6,0,4) or not bounded(plan[1],6,0,2) or not plan[2] is PackedVector2Array or plan[2].size()!=6: return false
		var copy := life.duplicate(true)
		for j in 6: copy.layout[(key/3)*6+j] = plan[2][j]
		if not Life.valid(copy,shifts,shifts): return false
	return true
