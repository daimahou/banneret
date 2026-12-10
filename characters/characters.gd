# Every character, in order, and the file they are kept in.
class_name Characters
extends RefCounted

signal changed

const NEW_NAME := "New character"

var _characters: Array[Character] = []


static func read_file(path: String) -> Characters:
	var characters := Characters.new()
	if not FileAccess.file_exists(path):
		return characters
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.get("characters") is Array:
		return characters
	for entry: Variant in data["characters"]:
		if entry is Dictionary and entry.get("name") is String:
			var character := Character.new()
			character.name = entry["name"]
			characters._characters.append(character)
	return characters


func write_file(path: String) -> Error:
	var entries := _characters.map(func(character: Character) -> Dictionary: return {"name": character.name})
	return JsonFile.write(path, {"characters": entries})


func get_all() -> Array[Character]:
	return _characters.duplicate()


func create() -> Character:
	var character := Character.new()
	character.name = NEW_NAME
	_characters.append(character)
	changed.emit()
	return character


func delete(character: Character) -> void:
	_characters.erase(character)
	changed.emit()


func rename(character: Character, new_name: String) -> void:
	if new_name.strip_edges().is_empty():
		return
	character.name = new_name
	changed.emit()
