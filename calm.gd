extends Node

const FILES=["","rain.ogg","storm110.ogg","snow.ogg","grove110.ogg","fireplace.ogg","purr.wav","page.wav","glass110.ogg"]
const SOUNDS=["Мелодия","Дождь","Гроза","Метель","Лес","Камин","Мурчание","Страницы","Капли на стекле"]
const SONGS=["Тихая бухта","Тени яблонь","Сон Рыжика","Фонари в тумане","Письмо из лета","Круги на воде","Первый луч","За занавеской","Облако","Тёплый плед","Утренний чай","Сады луны"]
var players:Array[AudioStreamPlayer]=[]
var active:=false
var deadline:=0
var minutes:=0
var expired:=false
var shade:ColorRect
var clock:Label
var settings:Dictionary
var until:={}
var started:=0

func _ready() -> void:
	set_process(false)
	for i in FILES.size():
		var p:=AudioStreamPlayer.new()
		players.append(p)
		add_child(p)
		if i in [6,7]: p.finished.connect(rest.bind(i))

func rest(i:int) -> void:
	until[i]=Time.get_ticks_msec()+randi_range(4000,16000)

func timer(n:int) -> void:
	minutes=n
	started=Time.get_ticks_msec()
	deadline=started+n*60000 if n else 0
	expired=false

func sync(ui,on:bool,preset:Dictionary={}) -> void:
	if not active and not on: return
	ui.sound.music.stream_paused=on
	if not on:
		for p in players: p.stop()
		set_process(false)
		active=false
		timer(0)
		until.clear()
		return
	if not active: timer(0)
	active=true
	settings=preset if preset else ui.story.harbor.f
	set_process(true)
	for i in players.size():
		if not settings.volumes[i]:
			players[i].stop()
			continue
		var path:String=FILES[i] if i else ("song%d_120.ogg" % settings.song if preset else "song%d_110.ogg" % settings.song)
		if settings.has("files"): path=settings.files[i]
		if not players[i].stream or not players[i].stream.resource_path.ends_with("/"+path):
			players[i].stream=load("res://assets/"+path)
			players[i].volume_db=-48.0
	_process(0)

func _process(_delta:float) -> void:
	var now:=Time.get_ticks_msec()
	var remain:=maxi(0,deadline-now)
	if deadline and not remain: expired=true
	var gain:=minf(1.0,remain/30000.0) if deadline else 1.0
	if is_instance_valid(shade):
		shade.color=Color(0,0,0,maxf(settings.dim*0.24,minf(0.94,(now-started)/60000.0*0.7)+(1-gain)*0.06))
	if is_instance_valid(clock):
		clock.text="%02d:%02d" % [remain/60000,remain/1000%60] if deadline else "∞"
	for i in players.size():
		var p:=players[i]
		if expired or not settings.volumes[i]:
			if p.playing: p.stop()
			continue
		var target:float=-12+linear_to_db(maxf(0.0001,settings.volumes[i]*gain/5.0))
		p.volume_db=move_toward(p.volume_db,target,65*_delta) if settings.has("files") else target
		if not p.playing and now>=until.get(i,0): p.play()
