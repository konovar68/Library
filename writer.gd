extends RefCounted

const Life = preload("res://life.gd")
const N = Life.News
const TITLES := ["Яблоня сказок", "Седьмая запятая", "Переулок ветра"]
const COLORS := [Color("#8e3746"),Color("#235664"),Color("#563959")]
const MOTIFS := ["fox","stars","ship"]

func turn(l: Life, field: String, n: int) -> void:
	l.set(field,(l.get(field)+1)%n)

func print_title(label: Label,title: String,genre: int) -> void:
	var name := title.strip_edges()
	label.text = name if name else TITLES[genre]
	label.add_theme_font_size_override("font_size", 15 if label.text.length() > 15 else 19)

func rename(text: String,ui,label: Label) -> void:
	ui.story.life.draft = text.left(Life.LIMIT)
	print_title(label,ui.story.life.draft,ui.story.life.genre)
	ui.persist()

func issue(ui,p) -> void:
	var l: Life = ui.story.life
	if l.draft.strip_edges().is_empty(): l.draft = TITLES[l.genre]
	l.publish(ui.story.shifts)
	p.select(l.books.size()-1)
	if ui.story.effects: ui.sound.bell.play()

static func story(entry: Dictionary) -> String:
	return N.STARTS[entry.genre] + " " + N.FINISHES[entry.genre][entry.finish]

func draw(ui,p,index: int,cx: float,cy: float) -> void:
	var l: Life = ui.story.life
	if index == -1:
		if l.books.size() < 6:
			ui.action_button(cx-278,cy-272,556,"Написать книгу",p.select.bind(6))
		else: p.line(ui,cx,cy-267,76,"Все шесть книг изданы",true)
		if l.books.is_empty():
			p.line(ui,cx,cy-112,277,"Придумайте название, выберите жанр, обложку и концовку.\n\nПосле следующей смены читатели пришлют первый отзыв.")
		for i in l.books.size():
			var b: Dictionary = l.books[i]
			var r := Rect2(cx-300+(i%2)*304,cy-155+(i/2)*151,295,142)
			p.button(ui,r,b.title,p.select.bind(i),COLORS[b.cover],22)
		return
	if index == 6:
		var input := LineEdit.new()
		input.name = "BookTitle"
		input.size = Vector2(580,89)
		input.position = Vector2(cx-290,cy-268)
		input.placeholder_text = TITLES[l.genre]
		input.text = l.draft
		input.max_length = Life.LIMIT
		input.alignment = HORIZONTAL_ALIGNMENT_CENTER
		input.add_theme_font_size_override("font_size",29)
		input.add_theme_color_override("font_placeholder_color",Color("#ecd5ac"))
		ui.page.add_child(input)
		var style := StyleBoxFlat.new()
		style.bg_color = COLORS[l.cover]
		style.set_corner_radius_all(16)
		style.set_border_width_all(3)
		style.border_color = ui.HONEY
		input.add_theme_stylebox_override("normal",style)
		input.add_theme_color_override("font_color",ui.PAPER)
		input.add_theme_color_override("caret_color",ui.PAPER)
		p.line(ui,cx,cy-173,57,"Введите название или оставьте образец",false,23)
		var r := Rect2(cx-287,cy-99,178,248)
		ui.box(ui.page,r.grow(4),ui.INK,7,ui.HONEY,6)
		ui.picture(ui.Catalog.BOOKS[MOTIFS[l.cover]].cover,r)
		var label: Label = ui.caption(ui.page,Rect2(cx-271,cy-81,148,82),"",18,ui.PAPER,true)
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		print_title(label,l.draft,l.genre)
		ui.touch(ui.page,r,"Сменить обложку",turn.bind(l,"cover",3))
		input.text_changed.connect(rename.bind(ui,label))
		input.text_submitted.connect(func(_value): input.release_focus())
		var labels := ["Жанр · "+str(N.GENRES[l.genre]),"Обложка · %d/3" % (l.cover+1),"Финал · "+("Рыжик" if l.finish else "Чудо")]
		for i in 3:
			p.button(ui,Rect2(cx-94,cy-109+i*92,393,83),labels[i],turn.bind(l,["genre","cover","finish"][i],2 if i==2 else 3),COLORS[l.cover],23)
		ui.action_button(cx-280,cy+189,560,"Издать книгу",issue.bind(ui,p))
		return
	var b: Dictionary = l.books[index]
	p.line(ui,cx,cy-279,109,b.title,true,24)
	p.line(ui,cx,cy-164,228,story(b),false,26)
	var review: Array = N.REVIEWS[b.genre]
	var reply := "%s · %s" % [review[0],review[1]] if ui.story.shifts > b.shift else "Завершите смену, чтобы получить отзыв."
	ui.box(ui.page,Rect2(cx-298,cy+92,596,182),COLORS[b.cover],21,ui.HONEY,4)
	ui.caption(ui.page,Rect2(cx-278,cy+97,556,172),reply,24,ui.PAPER)
