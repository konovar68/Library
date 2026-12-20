extends Node
const TRACKS = [preload("res://assets/twilight.ogg"), preload("res://assets/reading.ogg"), preload("res://assets/waltz.ogg")]
const TITLES = ["Тихий дождь", "Между полок", "Звёздный вальс"]
const BIRDS = [preload("res://assets/sparrow.wav"), preload("res://assets/tit.wav"), preload("res://assets/bullfinch.wav")]
const MELODIES := [
	[0, 7, 12, 9, 7, 4, 2, 4, 7, 0],
	[4, 7, 9, 12, 9, 4, 2, 7, 4, 0],
	[12, 9, 7, 2, 4, 7, 9, 14, 9, 12],
]
const AMBIENCE = [preload("res://assets/rain.ogg"), preload("res://assets/leaves.ogg"), preload("res://assets/snow.ogg")]

var effects_gain := 0.0
var outside := AudioStreamPlayer.new()
var fade: Tween
var active_sky := -1
var music := AudioStreamPlayer.new()
var pages := AudioStreamPlayer.new()
var thread := AudioStreamPlayer.new()
var song := AudioStreamPlayer.new()
var bell := AudioStreamPlayer.new()
var purr := AudioStreamPlayer.new()

var steps:=AudioStreamPlayer.new()
var pour:=AudioStreamPlayer.new()
var wind:=AudioStreamPlayer.new()
const EXTRA=[preload("res://assets/bells60.ogg"),preload("res://assets/river60.ogg"),preload("res://assets/ink60.ogg"),preload("res://assets/petals60.ogg"),preload("res://assets/lawn60.ogg"),preload("res://assets/market60.ogg"),preload("res://assets/lights60.ogg"),preload("res://assets/paws60.ogg"),preload("res://assets/snowfall60.ogg")]
var crowd:=AudioStreamPlayer.new()
var custom:=-1

func special(story,h,room:=-1) -> void:
	var next:=room
	if h.opened:
		if h.screen==h.DAYS:
			var celebration:int=story.era.party(story) if h.index<0 else h.index
			next=0 if celebration==6 else 3+celebration
		if h.screen in [h.WORLDS,h.LIFE,h.YEARS]: next=1
		if h.screen in [h.STORY,h.CAT]: next=2
	if next!=custom:
		custom=next
		update(story)
	crowd.volume_db=-31+effects_gain
	if story.effects and room in [9,11]:
		if not crowd.playing: crowd.play()
	else: crowd.stop()
	steps.volume_db=-18+effects_gain
	wind.volume_db=-29+effects_gain
	if h.opened and story.effects and h.screen==h.CITY:
		if not wind.playing: wind.play()
	else: wind.stop()
	if not story.effects: steps.stop()

func _ready() -> void:
	pour.stream=preload("res://assets/tea120.ogg")
	add_child(pour)
	crowd.stream=preload("res://assets/crowd100.ogg")
	add_child(crowd)
	steps.stream=preload("res://assets/boards120.ogg")
	wind.stream=preload("res://assets/wind60.ogg")
	add_child(steps)
	add_child(wind)
	music.stream = TRACKS[0]
	music.volume_db = -10
	pages.stream = preload("res://assets/leaf120.ogg")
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
	thread.stream = preload("res://assets/thread.wav")
	thread.volume_db = -11
	thread.max_polyphony = 3
	add_child(thread)
	add_child(outside)
	fire.stream = preload("res://assets/fireplace.ogg")
	plank.stream = preload("res://assets/plank.ogg")
	add_child(fire)
	add_child(plank)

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
		fade.tween_property(outside, "volume_db", -17 + effects_gain, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func pluck(book: int, n: int) -> void:
	thread.pitch_scale = pow(2.0, MELODIES[book][n] / 12.0)
	thread.play()

func chirp(id: int) -> void:
	song.stream = BIRDS[id]
	song.play()

func pet() -> void:
	if not purr.playing:
		purr.pitch_scale = randf_range(0.94, 1.05)
		purr.play()

func update(story, turn_page := false) -> void:
	music.volume_db = -10 + linear_to_db(story.music_level / 5.0)
	effects_gain = linear_to_db(story.effects_level / 5.0)
	pages.volume_db = -9 + effects_gain
	pour.volume_db = -10 + effects_gain
	purr.volume_db = -6 + effects_gain
	bell.volume_db = -13 + effects_gain
	song.volume_db = -13 + effects_gain
	thread.volume_db = -11 + effects_gain
	var track = SEASONAL[story.season] if story.world.seasonal else TRACKS[story.track]
	if custom>=42: track=load("res://assets/vinyl%d_130.ogg" % (custom-42))
	elif custom>=31: track=load("res://assets/song%d_120.ogg" % (custom-31))
	elif custom>=18: track=load("res://assets/song%d_110.ogg" % (custom-18))
	elif custom>=EXTRA.size():
		track=load("res://assets/"+["quay","nocturne","lanterns","king100","sky100","deep100","oak100","spell100","rail100"][custom-EXTRA.size()]+".ogg")
	elif custom>=0: track=EXTRA[custom]
	if music.stream != track:
		music.stop()
		music.stream = track
	if story.music and not music.playing:
		music.play()
	elif not story.music:
		music.stop()
	if not story.effects:
		pages.stop()
		pour.stop()
		purr.stop()
		bell.stop()
		song.stop()
		thread.stop()
	elif turn_page:
		pages.pitch_scale = randf_range(0.94, 1.06)
		pages.play()

const SEASONAL = [preload("res://assets/april.ogg"),preload("res://assets/july.ogg"),preload("res://assets/october.ogg"),preload("res://assets/january.ogg")]
var fire := AudioStreamPlayer.new()
var plank := AudioStreamPlayer.new()

func ambience(story, resting: bool) -> void:
	fire.volume_db = -20 + effects_gain
	plank.volume_db = -28 + effects_gain
	if resting and story.effects and story.world.fire:
		if not fire.playing: fire.play()
	else: fire.stop()
	if not story.effects: plank.stop()
