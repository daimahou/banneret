class_name StatsPanel
extends DockPanel

const SCENE := preload("res://characters/stats_panel.tscn")
const NO_CHARACTER := "No character"

var _characters: Characters
# Null while no character is chosen.
var _character: Character

@onready var _character_button: OptionButton = %CharacterButton


static func create(characters: Characters) -> StatsPanel:
	var panel: StatsPanel = SCENE.instantiate()
	panel._characters = characters
	return panel


func get_settings() -> Dictionary:
	return {"character": ResourceUID.id_to_text(_character.uid)} if _character else {}


func apply_settings(settings: Dictionary) -> void:
	var uid_text: Variant = settings.get("character")
	_character = _characters.find(ResourceUID.text_to_id(uid_text)) if uid_text is String else null


func _ready() -> void:
	_character_button.add_item(NO_CHARACTER)
	for character in _characters.get_all():
		_show_character(character)
	_select_chosen_character()
	_character_button.item_selected.connect(_choose_character)
	_characters.created.connect(_show_character)
	_characters.renamed.connect(_refresh_name)
	_characters.deleted.connect(_on_character_deleted)


func _show_character(character: Character) -> void:
	_character_button.add_item(character.name)
	_character_button.set_item_metadata(_character_button.item_count - 1, character)


func _refresh_name(character: Character) -> void:
	_character_button.set_item_text(_find_item(character), character.name)


func _on_character_deleted(character: Character) -> void:
	_character_button.remove_item(_find_item(character))
	if character == _character:
		_character = null
	_select_chosen_character()


func _choose_character(item_index: int) -> void:
	_character = _character_button.get_item_metadata(item_index)
	settings_changed.emit()


func _select_chosen_character() -> void:
	_character_button.select(_find_item(_character))


func _find_item(character: Character) -> int:
	for item_index in _character_button.item_count:
		if _character_button.get_item_metadata(item_index) == character:
			return item_index
	return -1
