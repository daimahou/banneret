class_name CharactersPanel
extends MarginContainer

signal create_requested
signal rename_requested(character: Character, new_name: String)
signal delete_requested(character: Character)

const SCENE := preload("res://characters/characters_panel.tscn")

var _characters: Characters
var _rows: Dictionary[Character, TreeItem] = {}
var _is_creating := false
var _character_to_name: Character
var _character_to_delete: Character

@onready var _tree: Tree = %Tree
@onready var _delete_button: Button = %DeleteButton
@onready var _delete_dialog: ConfirmationDialog = %DeleteDialog


func _ready() -> void:
	_tree.create_item()
	_tree.item_selected.connect(func() -> void: _delete_button.disabled = false)
	_tree.item_activated.connect(_tree.edit_selected.bind(true))
	_tree.item_edited.connect(_request_rename)
	%CreateButton.pressed.connect(_request_create)
	_delete_button.pressed.connect(_confirm_delete)
	_delete_dialog.confirmed.connect(_request_delete)
	_delete_dialog.get_ok_button().theme_type_variation = &"DialogButton"
	_delete_dialog.get_cancel_button().theme_type_variation = &"DialogButton"
	for character in _characters.get_all():
		_show_character(character)
	_characters.created.connect(_on_character_created)
	_characters.deleted.connect(_on_character_deleted)
	_characters.renamed.connect(_refresh_name)


static func create(characters: Characters) -> CharactersPanel:
	var panel: CharactersPanel = SCENE.instantiate()
	panel._characters = characters
	return panel


func _show_character(character: Character) -> TreeItem:
	var row := _tree.create_item()
	row.set_metadata(0, character)
	_rows[character] = row
	_refresh_name(character)
	return row


func _refresh_name(character: Character) -> void:
	_rows[character].set_text(0, character.name)


func _on_character_deleted(character: Character) -> void:
	var row: TreeItem = _rows[character]
	_rows.erase(character)
	if row == _tree.get_selected():
		_delete_button.disabled = true
	row.free()


func _request_create() -> void:
	_is_creating = true
	create_requested.emit()
	_is_creating = false


func _on_character_created(character: Character) -> void:
	var row := _show_character(character)
	if not _is_creating:
		return
	_character_to_name = character
	row.select(0)
	_tree.scroll_to_item(row)
	if not _tree.draw.is_connected(_edit_new_character_name):
		_tree.draw.connect(_edit_new_character_name, CONNECT_DEFERRED)


func _edit_new_character_name() -> void:
	var row := _tree.get_selected()
	var can_edit: bool = row != null and row.get_metadata(0) == _character_to_name and _tree.is_visible_in_tree()
	if can_edit and not _is_row_shown(row):
		return
	_tree.draw.disconnect(_edit_new_character_name)
	if can_edit:
		_tree.edit_selected(true)


func _is_row_shown(row: TreeItem) -> bool:
	return Rect2(Vector2.ZERO, _tree.size).encloses(_tree.get_item_area_rect(row, 0))


func _request_rename() -> void:
	var character: Character = _tree.get_edited().get_metadata(0)
	rename_requested.emit(character, _tree.get_edited().get_text(0))
	_refresh_name(character)


func _confirm_delete() -> void:
	var row := _tree.get_selected()
	if not row:
		return
	_character_to_delete = row.get_metadata(0)
	_delete_dialog.dialog_text = "Delete %s?" % _character_to_delete.name
	_delete_dialog.popup_centered()


func _request_delete() -> void:
	delete_requested.emit(_character_to_delete)
