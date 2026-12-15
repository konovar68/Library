extends Node
const TRACKS = [preload("res://assets/twilight.ogg"), preload("res://assets/reading.ogg")]
const TITLES = ["Тихий дождь", "Между полок"]

var music := AudioStreamPlayer.new()
var pages := AudioStreamPlayer.new()
var purr := AudioStreamPlayer.new()

func _ready() -> void:
	music.stream = TRACKS[0]
	music.volume_db = -10
	pages.stream = preload("res://assets/page.wav")
	pages.volume_db = -9
	add_child(music)
	add_child(pages)
	purr.stream = preload("res://assets/purr.wav")
	purr.volume_db = -6
	add_child(purr)

func pet() -> void:
	if not purr.playing:
		purr.pitch_scale = randf_range(0.94, 1.05)
		purr.play()

func update(story, turn_page := false) -> void:
	if music.stream != TRACKS[story.track]:
		music.stop()
		music.stream = TRACKS[story.track]
	if story.music and not music.playing:
		music.play()
	elif not story.music:
		music.stop()
	if not story.effects:
		pages.stop()
		purr.stop()
	elif turn_page:
		pages.pitch_scale = randf_range(0.94, 1.06)
		pages.play()
