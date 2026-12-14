extends Node

var music := AudioStreamPlayer.new()
var pages := AudioStreamPlayer.new()

func _ready() -> void:
	music.stream = preload("res://assets/reading.ogg")
	music.volume_db = -10
	pages.stream = preload("res://assets/page.wav")
	pages.volume_db = -9
	add_child(music)
	add_child(pages)

func update(story, turn_page := false) -> void:
	if story.music and not music.playing:
		music.play()
	elif not story.music:
		music.stop()
	if not story.effects:
		pages.stop()
	elif turn_page:
		pages.pitch_scale = randf_range(0.94, 1.06)
		pages.play()
