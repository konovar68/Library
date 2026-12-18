extends RefCounted

const Story = preload("res://story.gd")
var base := ""
var active := 0
var protected_file := false

func path(i:int) -> String:
	return base if i==0 else base+".%d" % (i+1)

func open(ui) -> void:
	base = ui.save_path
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
			ui.save_warning = "Файл повреждён. Выберите другой профиль"
			if ui.save_path == name: protected_file = true
			return
	active = i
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
	config.save(base+".profiles")
	if recovered:
		if fresh.save(name)==OK: ui.save_warning = "Восстановлено из копии"
		else: protected_file = true
	else: save(ui)

func save(ui) -> void:
	if protected_file: return
	var target: String = ui.save_path
	if FileAccess.file_exists(target):
		var tmp := ProjectSettings.globalize_path(target+".auto.tmp")
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(target),tmp)==OK:
			DirAccess.rename_absolute(tmp,ProjectSettings.globalize_path(target+".auto"))
	ui.save_warning = "" if ui.story.save(target)==OK else "Не удалось сохранить игру"

func backup(ui) -> String:
	return "Копия сохранена" if ui.story.save(ui.save_path+".copy")==OK else "Ошибка записи"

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
