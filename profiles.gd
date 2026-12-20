extends RefCounted

const Story = preload("res://story.gd")
var base := ""
var active := 0
var last_day:=0
const HISTORY=[".day0",".day1",".day2",".undo"]
var protected_file := false

func path(i:int) -> String:
	return base if i==0 else base+".%d" % (i+1)

func open(ui) -> void:
	base = ui.save_path
	if ui.browser:
		for i in 3:
			for suffix in ["", ".copy", ".auto"]+HISTORY:
				restore_browser(ui, path(i) + suffix)
		restore_browser(ui, base + ".profiles")
	var config := ConfigFile.new()
	if FileAccess.file_exists(base+".profiles") and config.load(base+".profiles")==OK:
		var id = config.get_value("game","slot",0)
		if id is int and id in [0,1,2]: active=id
	load_slot(ui,active)

func load_slot(ui,i:int) -> void:
	var fresh := Story.new()
	var name := path(i)
	var recovered := false
	if FileAccess.file_exists(name) and not fresh.restore(name):
		recovered = fresh.restore(name+".auto") or fresh.restore(name+".copy")
		if not recovered:
			var newest:=0
			for ext in HISTORY.slice(0,3):
				var candidate:=Story.new()
				if candidate.restore(name+ext) and candidate.calendar_day>newest:
					newest=candidate.calendar_day
					fresh=candidate
					recovered=true
		if not recovered:
			ui.save_warning = "Файл повреждён. Выберите другой профиль"
			if ui.save_path == name: protected_file = true
			return
	active = i
	last_day=fresh.calendar_day
	ui.arrival.stop()
	ui.save_path = name
	ui.story = fresh
	ui.found = -1
	ui.confirming_reset = false
	ui.close_panel()
	ui.settings = false
	protected_file = false
	var config := ConfigFile.new()
	config.set_value("game","slot",active)
	if config.save(base+".profiles") == OK:
		mirror(ui, base+".profiles")
	if recovered:
		if fresh.save(name)==OK:
			mirror(ui, name)
			ui.save_warning = "Восстановлено из копии"
		else: protected_file = true
	else: save(ui)

func save(ui) -> void:
	if protected_file: return
	var target: String = ui.save_path
	if last_day>0 and ui.story.calendar_day>last_day:
		var old:=Story.new()
		if old.restore(target) and old.calendar_day==last_day:
			var slot:String=target+HISTORY[last_day%3]
			if old.save(slot)==OK: mirror(ui,slot)
	if FileAccess.file_exists(target):
		var tmp := ProjectSettings.globalize_path(target+".auto.tmp")
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(target),tmp)==OK:
			DirAccess.rename_absolute(tmp,ProjectSettings.globalize_path(target+".auto"))
			mirror(ui,target+".auto")
	ui.save_warning = "" if ui.story.save(target)==OK else "Не удалось сохранить игру"

	if ui.save_warning.is_empty():
		last_day=ui.story.calendar_day
		mirror(ui, target)

func mirror(ui, target: String) -> void:
	if not ui.browser: return
	if not ui.browser.api.write(target, FileAccess.get_file_as_string(target)) and not OS.is_userfs_persistent():
		ui.save_warning = "Сохранения недоступны в этом браузере"

func restore_browser(ui, target: String) -> void:
	var text: String = ui.browser.api.read(target)
	if text.is_empty(): return
	var file := FileAccess.open(target, FileAccess.WRITE)
	if file:
		file.store_string(text)
		file.close()

func backup(ui) -> String:
	if ui.story.save(ui.save_path+".copy") != OK: return "Ошибка записи"
	mirror(ui, ui.save_path+".copy")
	return "Копия сохранена"

func recover(ui) -> String:
	var fresh := Story.new()
	if not fresh.restore(ui.save_path+".copy"): return "Нет читаемой копии"
	ui.story = fresh
	ui.arrival.stop()
	protected_file = false
	save(ui)
	return "Прогресс восстановлен" if ui.save_warning.is_empty() else ui.save_warning

func label(i:int) -> String:
	var s := Story.new()
	if not FileAccess.file_exists(path(i)): return "Новая библиотека"
	if not s.restore(path(i)): return "Восстановление"
	return s.world.library.left(17)+" · "+str(s.shifts)+" см."

func rewind(ui, suffix:String) -> String:
	var old:=Story.new()
	if suffix not in HISTORY or not old.restore(ui.save_path+suffix): return "Нет читаемой копии"
	if protected_file or ui.story.save(ui.save_path+".undo")!=OK: return "Не удалось создать копию перед возвратом"
	mirror(ui,ui.save_path+".undo")
	if old.save(ui.save_path)!=OK: return "Не удалось записать профиль"
	ui.story=old
	last_day=old.calendar_day
	ui.arrival.stop()
	ui.found=-1
	ui.confirming_reset=false
	ui.atlas.nav.reset()
	mirror(ui,ui.save_path)
	return "Восстановлен день %d" % last_day
