class_name MapEditorSaver
extends RefCounted
## 맵 에디터의 맵 .tres 저장. ResourceSaver는 파일 전체를 다시 써서(순서·모양이 바뀜) 쓰지 않고, 원래 글을 고쳐 쓴다.
## - 영웅·NPC·근원지·팻말(ExploreEntity)과 숨은 무리(ExploreEncounter)는 [sub_resource] 구역 하나씩이다.
##   있던 구역은 바뀐 속성 줄만 고치고(없던 속성은 끝에 더한다), 지운 물건의 구역은 빼고, 새 물건은 구역을 새로 쓴다.
## - [resource] 구역은 맵 에디터가 다루는 줄(칸 좌표, 물건 목록)만 고친다. 다른 줄은 그대로다.
## - 새로 가리키는 데이터 파일(영웅, 전투, 아이템 …)은 [ext_resource]를 더하고, 아무도 가리키지 않게 된 것은 뺀다.
## - 줄 끝 문자(CRLF/LF)는 원래대로 둔다.

const ENTITY_SCRIPT: String = "res://scripts/explore_entity.gd"
const ENCOUNTER_SCRIPT: String = "res://scripts/explore_encounter.gd"
const ITEM_SCRIPT: String = "res://scripts/item_data.gd"
const MAIN_POINTS: Array[String] = ["tutorial_start", "travel_stop", "retreat_stop", "first_wall_back", "first_wall", "last_wall"]

var _sections: Array[String] = []  # "[" 로 시작하는 줄부터 다음 "[" 줄 앞까지
var _ext_ids: Dictionary = {}  # 경로 → id
var _ext_new: Array[String] = []  # 새로 더할 [ext_resource] 줄
var _next_ext: int = 1


## 맵을 path에 저장한다. 문제가 있으면 그 내용을 돌려준다 (없으면 "").
static func save(map: ExploreMapData, path: String) -> String:
	var original: String = FileAccess.get_file_as_string(path)
	if original.is_empty():
		return "맵 파일을 읽지 못했습니다: " + path
	var crlf: bool = original.contains("\r\n")
	var saver: MapEditorSaver = MapEditorSaver.new()
	var text: String = saver._build(map, original.replace("\r\n", "\n"))
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return "맵 파일을 쓰지 못했습니다: " + path
	file.store_string(text.replace("\n", "\r\n") if crlf else text)
	file.close()
	return ""


func _build(map: ExploreMapData, text: String) -> String:
	_split(text)
	var entity_script: String = _ext_id(ENTITY_SCRIPT, "Script")
	var encounter_script: String = _ext_id(ENCOUNTER_SCRIPT, "Script")
	# 지금 맵에 있는 물건: 구역 이름 → 물건 (이름이 없으면 새로 지어 준다)
	var objects: Dictionary = {}
	var order: Array[Resource] = []
	for entity: ExploreEntity in map.entities:
		order.append(entity)
	for encounter: ExploreEncounter in map.encounters:
		order.append(encounter)
	for resource: Resource in order:
		if resource.resource_scene_unique_id == "" or objects.has(resource.resource_scene_unique_id):
			resource.resource_scene_unique_id = _new_sub_id(objects, "Entity_new" if resource is ExploreEntity else "Encounter_new")
		objects[resource.resource_scene_unique_id] = resource
	var out: Array[String] = []
	var written: Dictionary = {}
	var main: String = ""
	var last_sub: int = -1
	for section: String in _sections:
		if section.begins_with("[sub_resource"):
			var id: String = _attr(section, "id")
			var script_line: String = _value_of(section, "script")
			var ours: bool = script_line == 'ExtResource("%s")' % entity_script or script_line == 'ExtResource("%s")' % encounter_script
			if objects.has(id):
				out.append(_patch_block(section, objects[id]))
				written[id] = true
				last_sub = out.size() - 1
			elif not ours:
				out.append(section)  # 에디터가 모르는 구역은 그대로
				last_sub = out.size() - 1
			# ours이고 지금 맵에 없으면 지운 물건: 뺀다
		elif section.begins_with("[resource]"):
			main = section
		else:
			out.append(section)
	# 새 물건의 구역은 마지막 구역 뒤에
	var fresh: Array[String] = []
	for resource: Resource in order:
		if not written.has(resource.resource_scene_unique_id):
			fresh.append(_new_block(resource, entity_script if resource is ExploreEntity else encounter_script))
	if not fresh.is_empty():
		var at: int = last_sub + 1 if last_sub >= 0 else out.size()
		for i: int in fresh.size():
			out.insert(at + i, fresh[i])
	main = _patch_main(main, map, entity_script, encounter_script)
	# 새 [ext_resource]는 마지막 [ext_resource] 다음에 넣는다.
	var body: String = "".join(out) + main
	return _finish_ext(body)


## 글을 "[" 로 시작하는 줄마다 구역으로 나누고, [ext_resource]의 경로와 id를 모은다.
func _split(text: String) -> void:
	_sections.clear()
	var lines: PackedStringArray = text.split("\n")
	var current: String = ""
	for i: int in lines.size():
		var line: String = lines[i]
		if line.begins_with("[") and current != "":
			_sections.append(current)
			current = ""
		current += line + ("\n" if i < lines.size() - 1 else "")
	if current != "":
		_sections.append(current)
	for section: String in _sections:
		if section.begins_with("[ext_resource"):
			var id: String = _attr(section, "id")
			_ext_ids[_attr(section, "path")] = id
			var number: int = int(id.get_slice("_", 0))
			_next_ext = maxi(_next_ext, number + 1)


func _attr(section: String, name: String) -> String:
	var found: RegExMatch = RegEx.create_from_string('%s="([^"]*)"' % name).search(section.get_slice("\n", 0))
	return found.get_string(1) if found != null else ""


func _value_of(block: String, key: String) -> String:
	var found: RegExMatch = RegEx.create_from_string("(?m)^%s = (.*)$" % key).search(block)
	return found.get_string(1) if found != null else ""


## 그 경로의 [ext_resource] id. 없으면 새로 만든다.
func _ext_id(path: String, type: String) -> String:
	if _ext_ids.has(path):
		return _ext_ids[path]
	var id: String = "%d_%s" % [_next_ext, path.get_file().get_basename()]
	_next_ext += 1
	_ext_ids[path] = id
	_ext_new.append('[ext_resource type="%s" path="%s" id="%s"]\n' % [type, path, id])
	return id


func _new_sub_id(used: Dictionary, prefix: String) -> String:
	var n: int = 1
	while used.has("%s_%d" % [prefix, n]) or _sections_have_id("%s_%d" % [prefix, n]):
		n += 1
	return "%s_%d" % [prefix, n]


func _sections_have_id(id: String) -> bool:
	for section: String in _sections:
		if section.begins_with("[sub_resource") and _attr(section, "id") == id:
			return true
	return false


## 물건의 저장하는 속성 이름 (스크립트에 적힌 순서).
func _props_of(resource: Resource) -> Array[String]:
	var names: Array[String] = []
	for prop: Dictionary in resource.get_property_list():
		var usage: int = prop["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE and usage & PROPERTY_USAGE_STORAGE:
			names.append(String(prop["name"]))
	return names


## 값을 .tres 글로 (데이터 파일은 ExtResource로).
func _text_of(value: Variant) -> String:
	if value is Resource:
		var resource: Resource = value
		if resource.resource_path == "" or resource.resource_path.contains("::"):
			push_warning("맵 에디터: 파일이 없는 데이터는 저장하지 못합니다")
			return "null"
		return 'ExtResource("%s")' % _ext_id(resource.resource_path, "Resource")
	if value == null:
		return "null"
	return var_to_str(value)


## 있던 구역: 값이 바뀐 줄만 고치고, 줄이 없는데 기본값이 아닌 속성은 끝에 더한다.
func _patch_block(block: String, resource: Resource) -> String:
	var defaults: Resource = (resource.get_script() as Script).new()
	var tail: String = ""
	var head: String = block
	while head.ends_with("\n\n"):
		head = head.substr(0, head.length() - 1)
		tail += "\n"
	for name: String in _props_of(resource):
		var value: Variant = resource.get(name)
		var regex: RegEx = RegEx.create_from_string("(?m)^%s = .*$" % name)
		var found: RegExMatch = regex.search(head)
		if found != null:
			var line: String = "%s = %s" % [name, _text_of(value)]
			if found.get_string() != line and not _same_value(found.get_string().get_slice(" = ", 1), value):
				head = head.substr(0, found.get_start()) + line + head.substr(found.get_end())
		elif not _same(value, defaults.get(name)):
			head = head.rstrip("\n") + "\n%s = %s\n" % [name, _text_of(value)]
	return head + tail


## 글로 적힌 값과 지금 값이 같은지 (글 모양만 다른 경우 줄을 바꾸지 않으려고).
func _same_value(written: String, value: Variant) -> bool:
	if written.begins_with("ExtResource("):
		if not value is Resource:
			return false
		var id: String = written.trim_prefix('ExtResource("').trim_suffix('")')
		return _ext_ids.get((value as Resource).resource_path, "") == id
	if value is Resource:
		return false
	var parsed: Variant = str_to_var(written)
	return _same(parsed, value)


func _same(a: Variant, b: Variant) -> bool:
	if typeof(a) != typeof(b):
		# 0과 0.0, null과 비어 있는 데이터처럼 종류만 다른 경우
		if (a == null or a is Object) and (b == null or b is Object):
			return a == b
		if (typeof(a) == TYPE_INT or typeof(a) == TYPE_FLOAT) and (typeof(b) == TYPE_INT or typeof(b) == TYPE_FLOAT):
			return float(a) == float(b)
		return false
	return a == b


## 새 물건의 구역: script 줄과 기본값이 아닌 속성 (영웅 등의 kind는 늘 쓴다).
func _new_block(resource: Resource, script_id: String) -> String:
	var defaults: Resource = (resource.get_script() as Script).new()
	var text: String = '[sub_resource type="Resource" id="%s"]\nscript = ExtResource("%s")\n' % [resource.resource_scene_unique_id, script_id]
	for name: String in _props_of(resource):
		var value: Variant = resource.get(name)
		if name == "kind" or not _same(value, defaults.get(name)):
			text += "%s = %s\n" % [name, _text_of(value)]
	return text + "\n"


## [resource] 구역에서 에디터가 다루는 줄을 고친다.
func _patch_main(main: String, map: ExploreMapData, entity_script: String, encounter_script: String) -> String:
	for prop: String in MAIN_POINTS:
		main = _set_line(main, prop, _text_of(map.get(prop)))
	main = _set_line(main, "retreat_waypoints", _v2i_array(map.retreat_waypoints))
	main = _set_line(main, "retreat_dropoffs", _v2i_array(map.retreat_dropoffs))
	main = _set_line(main, "placed_item_cells", _v2i_array(map.placed_item_cells))
	var entities: PackedStringArray = PackedStringArray()
	for entity: ExploreEntity in map.entities:
		entities.append('SubResource("%s")' % entity.resource_scene_unique_id)
	main = _set_line(main, "entities", 'Array[ExtResource("%s")]([%s])' % [entity_script, ", ".join(entities)])
	var encounters: PackedStringArray = PackedStringArray()
	for encounter: ExploreEncounter in map.encounters:
		encounters.append('SubResource("%s")' % encounter.resource_scene_unique_id)
	main = _set_line(main, "encounters", 'Array[ExtResource("%s")]([%s])' % [encounter_script, ", ".join(encounters)])
	var items: PackedStringArray = PackedStringArray()
	for item: ItemData in map.placed_items:
		items.append(_text_of(item))
	main = _set_line(main, "placed_items", 'Array[ExtResource("%s")]([%s])' % [_ext_id(ITEM_SCRIPT, "Script"), ", ".join(items)])
	return main


func _set_line(block: String, key: String, value: String) -> String:
	var line: String = "%s = %s" % [key, value]
	var found: RegExMatch = RegEx.create_from_string("(?m)^%s = .*$" % key).search(block)
	if found != null:
		return block.substr(0, found.get_start()) + line + block.substr(found.get_end())
	return block.rstrip("\n") + "\n" + line + "\n"


func _v2i_array(values: Array[Vector2i]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for value: Vector2i in values:
		parts.append(var_to_str(value))
	return "Array[Vector2i]([%s])" % ", ".join(parts)


## 새 [ext_resource]를 넣고, 아무도 가리키지 않는 [ext_resource]를 뺀다.
func _finish_ext(body: String) -> String:
	if not _ext_new.is_empty():
		var at: int = body.rfind("\n[ext_resource")
		if at >= 0:
			var end: int = body.find("\n", at + 1) + 1
			body = body.substr(0, end) + "".join(_ext_new) + body.substr(end)
		else:
			var first: int = body.find("\n") + 1
			body = body.substr(0, first) + "\n" + "".join(_ext_new) + body.substr(first)
	var lines: PackedStringArray = body.split("\n")
	var kept: PackedStringArray = PackedStringArray()
	for line: String in lines:
		if line.begins_with("[ext_resource"):
			var id: String = _attr(line, "id")
			if not body.contains('ExtResource("%s")' % id):
				continue
		kept.append(line)
	return "\n".join(kept)
