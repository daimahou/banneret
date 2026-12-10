# Every character, in order, and the file they are kept in.
class_name Characters
extends RefCounted

signal changed
signal added(character: Character)
signal removed(character: Character)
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
	var has_new_uids := false
	for entry: Variant in data["characters"]:
		if entry is Dictionary and entry.get("name") is String:
			var character := Character.new()
			character.name = entry["name"]
			character.uid = characters._read_uid(entry)
			has_new_uids = has_new_uids or ResourceUID.id_to_text(character.uid) != entry.get("uid")
			characters._characters.append(character)
	if has_new_uids:
		characters._write_new_uids(path)
	return characters


func write_file(path: String) -> Error:
	var entries := _characters.map(_get_entry)
	return JsonFile.write(path, {"characters": entries})


func get_all() -> Array[Character]:
	return _characters.duplicate()


func create() -> Character:
	var character := Character.new()
	character.uid = ResourceUID.create_id()
	character.name = NEW_NAME
	_characters.append(character)
	added.emit(character)
	changed.emit()
	return character


func delete(character: Character) -> void:
	if character not in _characters:
		return
	_characters.erase(character)
	removed.emit(character)
	changed.emit()


func rename(character: Character, new_name: String) -> void:
	if new_name.strip_edges().is_empty():
		return
	character.name = new_name
	renamed.emit(character)
	changed.emit()


func _read_uid(entry: Dictionary) -> int:
	var uid := ResourceUID.text_to_id(entry["uid"]) if entry.get("uid") is String else ResourceUID.INVALID_ID
	var is_taken := _characters.any(func(character: Character) -> bool: return character.uid == uid)
	return ResourceUID.create_id() if uid == ResourceUID.INVALID_ID or is_taken else uid


func _write_new_uids(path: String) -> void:
	var error := write_file(path)
	if error != OK:
		push_warning("Could not save new character UIDs: %s" % error_string(error))


static func _get_entry(character: Character) -> Dictionary:
	return {"uid": ResourceUID.id_to_text(character.uid), "name": character.name}
