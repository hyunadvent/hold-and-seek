class_name Dialogue
## 대화 데이터 읽기. 대화는 `data/dialogue/` 아래 JSON 파일로 쓴다.
##
## 파일 형식: 대사 목록. 한 줄마다 누가(speaker) 무엇을(text) 말하는지 적는다.
##   [
##     {"speaker": "merlin", "text": "첫 대사"},
##     {"speaker": "chris", "text": "대답"},
##     {"speaker": "마을 사람", "text": "NPC는 이름을 그대로 적는다"}
##   ]
## speaker가 영웅 파일 이름(`data/heroes/<speaker>.tres`)이면 그 영웅의 이름과 얼굴이 보이고,
## 아니면 적은 글자를 이름으로 보인다.

const HERO_PATH: String = "res://data/heroes/%s.tres"


## 대사 목록을 읽는다. 각 줄: {"name": 이름, "hero": HeroData 또는 null, "text": 대사}.
static func load_lines(path: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("대화 파일을 열 수 없습니다: %s" % path)
		return lines
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Array):
		push_error("대화 파일 형식이 잘못되었습니다 (대사 목록이어야 합니다): %s" % path)
		return lines
	for entry: Variant in parsed:
		if not (entry is Dictionary):
			continue
		var speaker: String = str((entry as Dictionary).get("speaker", ""))
		var hero: HeroData = null
		var hero_path: String = HERO_PATH % speaker
		if speaker != "" and ResourceLoader.exists(hero_path):
			hero = load(hero_path) as HeroData
		lines.append({
			"name": hero.display_name if hero != null else speaker,
			"hero": hero,
			"text": str((entry as Dictionary).get("text", "")),
		})
	return lines
