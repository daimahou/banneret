class_name CharactersPanel
extends MarginContainer

var _characters: Characters
var _character_to_name: Character
var _row_to_delete: TreeItem

@onready var _tree: Tree = %Tree
@onready var _delete_button: Button = %DeleteButton
@onready var _delete_dialog: ConfirmationDialog = %DeleteDialog


func _ready() -> void:
	_tree.create_item()
	_tree.item_selected.connect(func() -> void: _delete_button.disabled = false)
	_tree.item_activated.connect(_tree.edit_selected.bind(true))
	_tree.item_edited.connect(_rename_edited_character)
	%CreateButton.pressed.connect(_create_character)
	_delete_button.pressed.connect(_ask_to_delete)
	_delete_dialog.confirmed.connect(_delete_row)
	_delete_dialog.get_ok_button().theme_type_variation = &"DialogButton"
	_delete_dialog.get_cancel_button().theme_type_variation = &"DialogButton"


func show_characters(characters: Characters) -> void:
	_characters = characters
	for character in characters.get_all():
		_add_row(character)


func _add_row(character: Character) -> TreeItem:
	var row := _tree.create_item()
	row.set_text(0, character.name)
	row.set_metadata(0, character)
	return row


func _create_character() -> void:
	_character_to_name = _characters.create()
	var row := _add_row(_character_to_name)
	row.select(0)
	_tree.scroll_to_item(row)
	if not get_tree().process_frame.is_connected(_edit_new_character_name):
		get_tree().process_frame.connect(_edit_new_character_name, CONNECT_ONE_SHOT)


func _edit_new_character_name() -> void:
	var row := _tree.get_selected()
	if row and row.get_metadata(0) == _character_to_name and _tree.is_visible_in_tree():
		_tree.edit_selected(true)


func _rename_edited_character() -> void:
	var row := _tree.get_edited()
	var character: Character = row.get_metadata(0)
	_characters.rename(character, row.get_text(0))
	row.set_text(0, character.name)


func _ask_to_delete() -> void:
	_row_to_delete = _tree.get_selected()
	if not _row_to_delete:
		return
	_delete_dialog.dialog_text = "Delete %s?" % _row_to_delete.get_text(0)
	_delete_dialog.popup_centered()


func _delete_row() -> void:
	_characters.delete(_row_to_delete.get_metadata(0))
	_row_to_delete.free()
	_delete_button.disabled = true
