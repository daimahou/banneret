# Every character, in order, and the file they are kept in.
class_name Characters
extends RefCounted

signal changed
signal created(character: Character)
signal deleted(character: Character)
signal renamed(character: Character)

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
			character.uid = ResourceUID.text_to_id(str(entry.get("uid", "")))
			character.name = entry["name"]
			characters._characters.append(character)
	return characters


func write_file(path: String) -> Error:
	var entries := _characters.map(_get_entry)
	return JsonFile.write(path, {"characters": entries})


func get_all() -> Array[Character]:
	return _characters.duplicate()


# Null when no character has that UID.
func find(uid: int) -> Character:
	for character in _characters:
		if character.uid == uid:
			return character
	return null


func replace_invalid_uids() -> bool:
	var valid_uids: Array[int] = []
	var is_any_replaced := false
	for character in _characters:
		if character.uid == ResourceUID.INVALID_ID or character.uid in valid_uids:
			character.uid = ResourceUID.create_id()
			is_any_replaced = true
		valid_uids.append(character.uid)
	return is_any_replaced


func create() -> Character:
	var character := Character.new()
	character.uid = ResourceUID.create_id()
	character.name = NEW_NAME
	_characters.append(character)
	created.emit(character)
	changed.emit()
	return character


func delete(character: Character) -> void:
	if character not in _characters:
		return
	_characters.erase(character)
	deleted.emit(character)
	changed.emit()


func rename(character: Character, new_name: String) -> void:
	if character not in _characters or new_name.strip_edges().is_empty():
		return
	character.name = new_name
	renamed.emit(character)
	changed.emit()


static func _get_entry(character: Character) -> Dictionary:
	return {"uid": ResourceUID.id_to_text(character.uid), "name": character.name}
