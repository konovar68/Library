extends RefCounted

var words:Dictionary
var phrases:=RegEx.create_from_string("[А-Яа-яЁё]+(?:[ -][А-Яа-яЁё]+)*")
func translate_line(value:String) -> String:
	if value=="Русский" or not phrases.search(value): return value
	if words.is_empty(): words=load("res://en_gb.gd").TEXT
	if words.has(value): return words[value]
	var lines:=value.split("\n")
	for i in lines.size():
		var part:=lines[i]
		if words.has(part):
			lines[i]=words[part]
			continue
		var spans:=phrases.search_all(part)
		spans.reverse()
		for span in spans:
			var key:String=span.get_string()
			var en:String=words.get(key,"")
			if not en:
				var bits:=key.split(" ")
				for j in bits.size(): bits[j]=words.get(bits[j],bits[j])
				en=" ".join(bits)
			part=part.left(span.get_start())+en+part.substr(span.get_end())
		lines[i]=part
	return "\n".join(lines)
