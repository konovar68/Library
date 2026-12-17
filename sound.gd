extends Node
const TRACKS = [preload("res://assets/twilight.ogg"), preload("res://assets/reading.ogg"), preload("res://assets/waltz.ogg")]
const TITLES = ["Тихий дождь", "Между полок", "Звёздный вальс"]
const BIRDS = [preload("res://assets/sparrow.wav"), preload("res://assets/tit.wav"), preload("res://assets/bullfinch.wav")]
const AMBIENCE = [preload("res://assets/rain.ogg"), preload("res://assets/leaves.ogg"), preload("res://assets/snow.ogg")]

var outside := AudioStreamPlayer.new()
var fade: Tween
var active_sky := -1
var music := AudioStreamPlayer.new()
var pages := AudioStreamPlayer.new()
var song := AudioStreamPlayer.new()
var bell := AudioStreamPlayer.new()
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
	bell.stream = preload("res://assets/bell.wav")
	bell.volume_db = -13
	add_child(bell)
	song.volume_db = -13
	add_child(song)
	add_child(outside)

func listen(sky: int) -> void:
	if active_sky == sky:
		return
	active_sky = sky
	if fade:
		fade.kill()
	fade = create_tween()
	if sky < 0:
		fade.tween_property(outside, "volume_db", -55, 0.28)
		fade.tween_callback(outside.stop)
	else:
		outside.stream = AMBIENCE[sky]
		outside.volume_db = -52
		outside.play()
		fade.tween_property(outside, "volume_db", -17, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func chirp(id: int) -> void:
	song.stream = BIRDS[id]
	song.play()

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
		bell.stop()
		song.stop()
	elif turn_page:
		pages.pitch_scale = randf_range(0.94, 1.06)
		pages.play()
