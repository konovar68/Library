extends RefCounted

# Контуры нижней части мебели и Рыжика в двух иллюстрациях 768 × 512
# из shift.png. Эти участки исходного рисунка остаются поверх ковра.
const LAMP := [
	Vector2(377, 353), Vector2(379, 374), Vector2(367, 391), Vector2(354, 394),
	Vector2(353, 399), Vector2(341, 401), Vector2(336, 407), Vector2(334, 421),
	Vector2(344, 425), Vector2(367, 429), Vector2(411, 429), Vector2(440, 424),
	Vector2(449, 420), Vector2(445, 407), Vector2(437, 401), Vector2(428, 399),
	Vector2(427, 393), Vector2(413, 390), Vector2(403, 373), Vector2(405, 353),
]
const CAT := [
	Vector2(448, 415), Vector2(460, 416), Vector2(470, 419), Vector2(483, 414),
	Vector2(498, 397), Vector2(504, 403), Vector2(525, 395), Vector2(546, 393),
	Vector2(565, 399), Vector2(579, 409), Vector2(588, 423), Vector2(593, 441),
	Vector2(588, 452), Vector2(570, 460), Vector2(537, 463), Vector2(493, 461),
	Vector2(459, 458), Vector2(455, 452), Vector2(457, 438),
]
const CHAIR := [
	Vector2(270, 350), Vector2(271, 395), Vector2(277, 401), Vector2(273, 410),
	Vector2(277, 427), Vector2(272, 436), Vector2(283, 439), Vector2(290, 436),
	Vector2(291, 413), Vector2(302, 420), Vector2(303, 431), Vector2(310, 445),
	Vector2(310, 453), Vector2(303, 461), Vector2(304, 468), Vector2(319, 470),
	Vector2(325, 464), Vector2(329, 444), Vector2(340, 423), Vector2(398, 423),
	Vector2(439, 421), Vector2(441, 430), Vector2(455, 430), Vector2(456, 420),
	Vector2(495, 415), Vector2(507, 427), Vector2(514, 448), Vector2(518, 456),
	Vector2(529, 457), Vector2(532, 451), Vector2(526, 444), Vector2(534, 419),
	Vector2(529, 412), Vector2(538, 407), Vector2(538, 350),
]

static func lay(ui, art: AtlasTexture, scene: AtlasTexture, frame: Rect2, lamp: bool) -> void:
	var scale := frame.size / scene.get_size()
	var origin := frame.position - Vector2(3, 3) * scale
	ui.ornament(art, Rect2(origin + Vector2(74, 372) * scale, Vector2(640, 150) * scale), true)
	# Мягкая тень на новом ворсе под основанием торшера, лапами и ножками кресла.
	var shadows := [Rect2(314, 401, 157, 45), Rect2(428, 433, 197, 50)] if lamp else [Rect2(228, 353, 345, 141)]
	for rect in shadows:
		ui.ornament(shadow(), Rect2(origin + rect.position * scale, rect.size * scale), true)
	for outline in [LAMP, CAT] if lamp else [CHAIR]:
		var layer := Polygon2D.new()
		layer.texture = scene.atlas
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		layer.polygon = PackedVector2Array(outline)
		var uv := PackedVector2Array()
		for point in outline:
			uv.append(scene.region.position - Vector2(3, 3) + point)
		layer.uv = uv
		layer.position = origin
		layer.scale = scale
		ui.page.add_child(layer)

static var shade: GradientTexture2D

static func shadow() -> GradientTexture2D:
	if not shade:
		shade = GradientTexture2D.new()
		shade.fill = GradientTexture2D.FILL_RADIAL
		shade.fill_from = Vector2(0.5, 0.5)
		shade.fill_to = Vector2(1, 0.5)
		shade.gradient = Gradient.new()
		shade.gradient.colors = PackedColorArray([Color("#270f0abf"), Color("#270f0a00")])
	return shade
