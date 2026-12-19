extends RefCounted

# A mood is deliberately never part of a profile, a transfer code or a backup.
const SINGLE={
 "theme":2,"clock":1,"hour":23,"weather":7,"outfit":3,"company":35,"sleep":1,"room":4,
 "meal":2,"wash":1,"favorite":6,"toy":3,"cloth":4,"plate":40,"pattern":3,"season":4,
 "party":7,"birthday":41,"present":8,"post":7,"seals":75,"choice":2,"final":10,"ends":1023,
 "volume":29,"secret":1,"intro":1,"prompt":1,"ride":7,"place":7,"gift":35,"souvenir":8
}
const SERIES={
 "talk":[35,99],"reply":[35,2],"pal":[35,35],"token":[35,1],"spot":[35,4],
 "toybox":[7,3],"bed":[7,3],"play":[7,99],"dishes":[40,99],"orders":[35,99],
 "trip":[8,3],"events":[8,3],"birthday_done":[42,1],"mail":[8,3],"answers":[8,7],
 "autograph":[12,35],"books":[30,1],"seen":[30,1],"stars":[25,2],"cards":[8,7]
}
var f:Dictionary={}
func _init() -> void:
	for k in SINGLE: f[k]=0
	for k in SERIES:
		var list:=PackedInt32Array()
		list.resize(SERIES[k][0])
		f[k]=list
	f.hour=17
	f.prompt=1
	f.draft=blank()
	f.shelf=[]
	for i in 35: f.spot[i]=(i*3+i/4)%5

static func blank() -> Dictionary:
	return {"title":"","genre":0,"hero":0,"cover":0,"chapters":[""],"art":[0]}

func snapshot() -> Dictionary:
	return f.duplicate(true)

static func good_book(b,complete:bool) -> bool:
	if not b is Dictionary or b.size()!=6: return false
	if not b.get("title") is String or b.title.length()>40: return false
	if complete and b.title.strip_edges().is_empty(): return false
	for k in ["genre","hero","cover"]:
		if not b.get(k) is int or b[k]<0 or b[k]>{"genre":4,"hero":14,"cover":7}[k]: return false
	if not b.get("chapters") is Array or not b.get("art") is Array: return false
	if b.chapters.size()!=b.art.size() or b.art.size() not in range(1,7): return false
	for i in b.art.size():
		if not b.chapters[i] is String or b.chapters[i].length()>300: return false
		if complete and b.chapters[i].strip_edges().is_empty(): return false
		if not b.art[i] is int or b.art[i]<0 or b.art[i]>15: return false
	return true

static func valid(p) -> bool:
	if not p is Dictionary or p.size()!=SINGLE.size()+SERIES.size()+2: return false
	for k in SINGLE:
		if not p.get(k) is int or p[k]<0 or p[k]>SINGLE[k]: return false
	for k in SERIES:
		if not p.get(k) is PackedInt32Array or p[k].size()!=SERIES[k][0]: return false
		for val in p[k]:
			if val<0 or val>SERIES[k][1]: return false
	if not good_book(p.get("draft"),false) or not p.get("shelf") is Array or p.shelf.size()>12: return false
	for entry in p.shelf:
		if not good_book(entry,true): return false
	if p.final and (p.seals!=75 or not p.ends&(1<<(p.final-1))): return false
	return true

func publish(b:Dictionary) -> bool:
	if f.shelf.size()>=12 or not good_book(b,true): return false
	f.shelf.append(b.duplicate(true))
	return true

static func code(b:Dictionary) -> String:
	if not good_book(b,true): return ""
	var raw:=JSON.stringify(b).to_utf8_buffer()
	var payload:=Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	return "B20.%d.%s.%s" % [raw.size(),payload.sha256_text().left(16),payload]

func receive(book_code:String) -> bool:
	if book_code.length()>15000: return false
	var parts:=book_code.strip_edges().split(".",true,3)
	if parts.size()!=4 or parts[0]!="B20" or not parts[1].is_valid_int(): return false
	var n:=parts[1].to_int()
	if n<1 or n>13000 or parts[2]!=parts[3].sha256_text().left(16): return false
	var raw:=Marshalls.base64_to_raw(parts[3]).decompress(n,FileAccess.COMPRESSION_DEFLATE)
	if raw.size()!=n: return false
	var obj=JSON.parse_string(raw.get_string_from_utf8())
	if not obj is Dictionary or not obj.get("art") is Array or obj.art.size()>6: return false
	for k in ["hero","genre","cover"]:
		if not obj.get(k) is float or obj[k]!=floor(obj[k]): return false
		obj[k]=int(obj[k])
	for i in obj.art.size():
		if not obj.art[i] is float or obj.art[i]!=floor(obj.art[i]): return false
		obj.art[i]=int(obj.art[i])
	return publish(obj)

func talk_to(i:int,j:int) -> void:
	f.talk[i]=mini(f.talk[i]+1,99)
	f.reply[i]=j+1
	if f.talk[i]>=2 and not f.token[i]:
		f.token[i]=1
		f.gift=i+1

func introduce(i:int,j:int) -> void:
	if i==j: return
	for k in [i,j]:
		if f.pal[k]: f.pal[f.pal[k]-1]=0
	f.pal[i]=j+1
	f.pal[j]=i+1

func send(i:int,response:int) -> void:
	if f.mail[i]==3: return
	f.answers[i]=2*f.answers[i]+response
	f.mail[i]+=1
	f.cards[i]|=1<<(f.mail[i]-1)

func unlock(star:int) -> void:
	f.books[star]=1
	if star<5: f.books[25+star]=1

func solve(ok:bool,kind:int) -> void:
	if not ok or f.seals>=75: return
	if f.seals%3==2:
		var i:int=f.seals/3
		f.stars[i]=kind+1
		unlock(i)
	f.seals+=1

func finish(j:int) -> void:
	if f.seals!=75 or j not in range(10) or (j==9 and not f.secret): return
	f.final=j+1
	f.ends|=1<<j

func hour() -> float:
	if not f.clock: return f.hour
	var stamp:=Time.get_time_dict_from_system()
	return stamp.hour+stamp.minute/60.0
