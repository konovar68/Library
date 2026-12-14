extends RefCounted

const Catalog = preload("res://catalog.gd")
const DAYS := 7
const PER_DAY := 3
const COUNT := PER_DAY * DAYS
# В каждой паре дней все шестеро приходят по одному разу.
const ROUND_SIZE := 2 * PER_DAY

static func generate(keep_days := 0) -> PackedInt32Array:
	var result := PackedInt32Array()
	for first in range(0, COUNT, ROUND_SIZE):
		var end := mini(first + ROUND_SIZE, COUNT)
		var fixed := clampi(keep_days * PER_DAY, first, end)
		result.append_array(PackedInt32Array(range(first, fixed)))
		var pool := range(fixed, end)
		if pool.is_empty():
			continue
		pool.shuffle()
		if fixed == 0:
			# До утреннего подарка Соня должна получить свою первую книгу.
			var sonya := pool.find(0)
			if sonya >= PER_DAY:
				var pos := randi_range(0, PER_DAY - 1)
				pool[sonya] = pool[pos]
				pool[pos] = 0
		elif person(result[-1]).portrait == person(pool[0]).portrait:
			var pos := randi_range(1, pool.size() - 1)
			var tmp: int = pool[0]
			pool[0] = pool[pos]
			pool[pos] = tmp
		result.append_array(PackedInt32Array(pool))
	return result

static func person(id: int) -> Dictionary:
	return Catalog.READERS[id] if id < PER_DAY else Catalog.LATER_VISITS[id - PER_DAY]

static func valid(order: PackedInt32Array) -> bool:
	if order.size() != COUNT or not order.slice(0, PER_DAY).has(0):
		return false
	var seen := {}
	var last := -1
	for pos in COUNT:
		var id := order[pos]
		@warning_ignore("integer_division")
		if id < 0 or id >= COUNT or id / ROUND_SIZE != pos / ROUND_SIZE or seen.has(id):
			return false
		seen[id] = true
		var portrait: int = person(id).portrait
		if portrait == last:
			return false
		last = portrait
	return true
