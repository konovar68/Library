extends RefCounted

const Story=preload("res://story.gd")
const LIMIT:=262144

# Переносится ровно один профиль. Декодирование без разрешения объектов.
static func encode(s) -> String:
	var raw:=var_to_bytes(s.snapshot())
	var payload:=Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	return "S70.%d.%s.%s" % [raw.size(),payload.sha256_text(),payload]

static func decode(code:String):
	if code.length()>LIMIT: return null
	var parts:=code.strip_edges().split(".",true,3)
	if parts.size()!=4 or parts[0] not in ["S50","S60","S70"] or not parts[1].is_valid_int(): return null
	var n:=parts[1].to_int()
	if n<1 or n>LIMIT or parts[3].sha256_text()!=parts[2]: return null
	var raw:=Marshalls.base64_to_raw(parts[3]).decompress(n,FileAccess.COMPRESSION_DEFLATE)
	if raw.size()!=n: return null
	var data=bytes_to_var(raw)
	if not data is Dictionary or data.get("version") not in [24,25,26,27,28,29,30,31,32,33,34]: return null
	var candidate:=Story.new()
	if data.version==34 and not candidate.valid(data): return null
	# Применяем ту же проверку и загрузку, что и при обычном запуске игры.
	var cfg:=ConfigFile.new()
	cfg.set_value("game","shift",data)
	var path:="user://incoming-%d.cfg" % OS.get_process_id()
	if cfg.save(path)!=OK: return null
	var ok:=candidate.restore(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return candidate if ok else null

static func install(ui,s) -> bool:
	if not s or not s.valid(s.snapshot()): return false
	if not ui.profiles.protected_file and ui.story.save(ui.save_path+".before-import")!=OK: return false
	if s.save(ui.save_path)!=OK: return false
	ui.profiles.mirror(ui, ui.save_path)
	ui.story=s
	ui.profiles.protected_file=false
	ui.save_warning=""
	ui.arrival.stop()
	ui.close_panel()
	ui.confirming_reset=false
	ui.found=-1
	return true

static func image_to_gallery(frame:Image) -> String:
	if OS.has_feature("web"):
		JavaScriptBridge.get_interface("Library").picture(Marshalls.raw_to_base64(frame.save_png_to_buffer()))
		return "Снимок готов"
	var folder:="user://photos"
	var name:="Library-%d-%d.png" % [int(Time.get_unix_time_from_system()),Time.get_ticks_msec()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	if frame.save_png(folder+"/"+name)!=OK: return "Не удалось записать снимок"
	var local:="PNG сохранён в папке игры"
	if OS.get_name()!="Android" or not Engine.has_singleton("AndroidRuntime"): return local
	if not Engine.has_singleton("JavaClassWrapper"): return local
	var java=Engine.get_singleton("JavaClassWrapper")
	var sdk=java.wrap("android.os.Build$VERSION")
	if sdk.SDK_INT<29: return local
	var activity=Engine.get_singleton("AndroidRuntime").getActivity()
	if activity==null: return local
	var resolver=activity.getContentResolver()
	var fields=java.wrap("android.content.ContentValues").new()
	fields.put("_display_name",name)
	fields.put("mime_type","image/png")
	fields.put("relative_path","Pictures/BetweenShelves")
	var target=java.wrap("android.net.Uri").parse("content://media/external/images/media")
	var uri=resolver.insert(target,fields)
	if uri==null: return local
	var stream=resolver.openOutputStream(uri)
	if stream==null: return local
	stream.write(frame.save_png_to_buffer())
	stream.close()
	return "Снимок в альбоме BetweenShelves"
