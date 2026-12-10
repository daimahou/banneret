class_name CharactersPanel
extends MarginContainer

var _characters: Characters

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
	_delete_dialog.confirmed.connect(_delete_selected_character)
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
	var character := _characters.create()
	var row := _add_row(character)
	row.select(0)
	_tree.scroll_to_item(row)
	get_tree().process_frame.connect(_edit_name_if_selected.bind(character), CONNECT_ONE_SHOT)


func _edit_name_if_selected(character: Character) -> void:
	var row := _tree.get_selected()
	if row and row.get_metadata(0) == character:
		_tree.edit_selected(true)


func _rename_edited_character() -> void:
	var row := _tree.get_edited()
	var character: Character = row.get_metadata(0)
	_characters.rename(character, row.get_text(0))
	row.set_text(0, character.name)


func _ask_to_delete() -> void:
	var row := _tree.get_selected()
	if not row:
		return
	_delete_dialog.dialog_text = "Delete %s?" % row.get_text(0)
	_delete_dialog.popup_centered()


func _delete_selected_character() -> void:
	var row := _tree.get_selected()
	_characters.delete(row.get_metadata(0))
	row.free()
	_delete_button.disabled = true
