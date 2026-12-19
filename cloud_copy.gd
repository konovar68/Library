extends RefCounted

const Save=preload("res://keepsake.gd")
var url:=""
var login:=""
var password:=""
var status:=""
var remote
var tag:=""
var req:HTTPRequest
var editing:=[]
var pending:=false
var checked:=false

func clear() -> void:
	if is_instance_valid(req):
		req.cancel_request()
		req.queue_free()
	req=null
	pending=false
	editing.clear()
	remote=null
	url=""
	login=""
	password=""
	status=""
	tag=""
	checked=false

static func valid_url(value:String) -> bool:
	return value.begins_with("https://") and value.length()<2048 and value.length()>10 and value.find("/",8)>8 and not value.ends_with("/") and not "@" in value.split("/")[2] and not "#" in value and not "\n" in value and not "\r" in value

func draw(view) -> void:
	var ui=view.ui
	view.hero("Личное облако",7,"Только по запросу  ·  WebDAV")
	view.line(431,150,"Укажите HTTPS-адрес файла сохранения в своём хранилище. Логин и пароль приложения необязательны. При выходе поля очищаются.",23)
	editing.clear()
	for i in 3:
		var field:=LineEdit.new()
		field.placeholder_text=["https://…/library.sav","Логин","Пароль приложения"][i]
		field.text=[url,login,password][i]
		field.secret=i==2
		field.editable=not pending and not checked
		field.position=Vector2(view.x-295,588+76*i)
		field.size=Vector2(590,66)
		field.add_theme_font_size_override("font_size",24)
		ui.page.add_child(field)
		editing.append(field)
	view.line(817,85,status if status else "В браузере хранилище должно разрешать CORS.",21,true)
	if pending: return
	if not checked:
		view.button(934,"Проверить файл",read_file.bind(view))
	else:
		if tag: view.button(901,"Записать в облако",request.bind(view,true),ui.TEAL,0,20)
		if remote: view.button(901,"Заменить местный",apply.bind(view),ui.VIOLET,1,20)
		view.button(1000,"Забыть адрес",clear,ui.VIOLET)

func read_file(view) -> void:
	url=editing[0].text.strip_edges()
	login=editing[1].text
	password=editing[2].text
	if not valid_url(url):
		status="Нужен адрес конкретного файла по HTTPS."
		return
	request(view,false)

func request(view,put:bool) -> void:
	if pending or not valid_url(url) or (put and not tag): return
	var headers:=PackedStringArray()
	if login: headers.append("Authorization: Basic "+Marshalls.raw_to_base64((login+":"+password).to_utf8_buffer()))
	if put:
		headers.append("Content-Type: text/plain")
		headers.append("If-None-Match: *" if tag=="*" else "If-Match: "+tag)
	req=HTTPRequest.new()
	req.max_redirects=0
	req.timeout=18
	req.body_size_limit=Save.LIMIT
	view.ui.add_child(req)
	req.request_completed.connect(done.bind(view,put),CONNECT_ONE_SHOT)
	pending=true
	status="Подождите…"
	var err:=req.request(url,headers,HTTPClient.METHOD_PUT if put else HTTPClient.METHOD_GET,Save.encode(view.s) if put else "")
	if err!=OK: done(-1,0,[],PackedByteArray(),view,put)

func done(outcome:int,code:int,headers,body:PackedByteArray,view,put:bool) -> void:
	if is_instance_valid(req): req.queue_free()
	req=null
	pending=false
	tag=""
	remote=null
	checked=false
	status="Нет соединения. Проверьте адрес и права доступа."
	if outcome==HTTPRequest.RESULT_SUCCESS:
		if put and code in [200,201,204]: status="Копия сохранена."
		elif not put and code==404:
			tag="*"
			checked=true
			status="Файла пока нет. Создать новый?"
		elif not put and code==200:
			remote=Save.decode(body.get_string_from_utf8())
			if not remote: status="Это не сохранение игры. Файл оставлен без изменений."
			else:
				checked=true
				for head in headers:
					if head.to_lower().begins_with("etag:"):
						var val:String=head.substr(5).strip_edges()
						if val.begins_with('"') and val.ends_with('"'): tag=val
				status="В облаке день %d, здесь %d. Выберите, что заменить." % [remote.calendar_day,view.s.calendar_day] if tag else "Облако не даёт ETag. Можно только загрузить день %d." % remote.calendar_day
		elif code==412: status="Файл изменился. Проверьте заново."
		else: status="Хранилище вернуло код %d." % code
	view.ui.render()

func apply(view) -> void:
	if remote and Save.install(view.ui,remote):
		view.ui.atlas.go(view.ui.atlas.Page.TITLE)
		view.trail.clear()
		view.back()
	else: status="Не удалось записать профиль."
