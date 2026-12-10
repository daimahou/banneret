# The bottom bar's layout dropdown. A click applies a layout; a right-click offers Duplicate, Rename, Delete, Save and Save as.
class_name LayoutSelector
extends Button

signal layout_chosen(layout: DockLayout)
signal library_changed

enum Action { DUPLICATE, DELETE, SAVE, SAVE_AS, RENAME }

const MODIFIED_COLOR := Color(0.47, 0.62, 1, 1)

var _library: LayoutLibrary
var _menu_layout_name: String
var _name_dialog_action: Action

@onready var _list: PopupPanel = $List
@onready var _rows: VBoxContainer = $List/Rows
@onready var _menu: PopupMenu = $List/Menu
@onready var _name_dialog: ConfirmationDialog = $NameDialog
@onready var _name_edit: LineEdit = $NameDialog/NameEdit


func _ready() -> void:
	pressed.connect(_open_list)
	gui_input.connect(_open_menu_on_right_click.bind(""))
	_menu.id_pressed.connect(_act)
	_name_edit.text_changed.connect(_check_name)
	_name_dialog.confirmed.connect(_apply_name)
	_name_dialog.register_text_enter(_name_edit)
	_name_dialog.get_ok_button().theme_type_variation = &"DialogButton"
	_name_dialog.get_cancel_button().theme_type_variation = &"DialogButton"


func show_library(library: LayoutLibrary) -> void:
	_library = library
	update_modified()


func update_modified() -> void:
	text = _library.current_name + "  ▴"
	_paint_modified(self, _library.is_modified())


func _paint_modified(button: Button, is_modified: bool) -> void:
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		if is_modified:
			button.add_theme_color_override(color_name, MODIFIED_COLOR)
		else:
			button.remove_theme_color_override(color_name)


func _open_list() -> void:
	_fill_list()
	_list.reset_size()
	var list_size := _list.size
	var corner := Vector2i(get_screen_position() + Vector2(size.x, 0.0))
	_list.popup(Rect2i(corner - list_size, list_size))


func _fill_list() -> void:
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for layout_name in _library.get_names():
		var row := Button.new()
		row.text = ("✓  " if layout_name == _library.current_name else "    ") + layout_name
		row.flat = true
		row.theme_type_variation = &"BarButton"
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.focus_mode = FOCUS_NONE
		if layout_name == _library.current_name:
			_paint_modified(row, _library.is_modified())
		row.pressed.connect(_choose.bind(layout_name))
		row.gui_input.connect(_open_menu_on_right_click.bind(layout_name))
		_rows.add_child(row)


# An empty layout name stands for the current layout.
func _open_menu_on_right_click(event: InputEvent, layout_name: String) -> void:
	var mouse_button := event as InputEventMouseButton
	if not mouse_button or not mouse_button.pressed or mouse_button.button_index != MOUSE_BUTTON_RIGHT:
		return
	_menu_layout_name = layout_name if layout_name else _library.current_name
	var is_current := _menu_layout_name == _library.current_name
	var is_saveable := is_current and _library.is_modified()
	_menu.set_item_disabled(_menu.get_item_index(Action.RENAME), _library.is_preset(_menu_layout_name))
	_menu.set_item_disabled(_menu.get_item_index(Action.DELETE), _library.is_preset(_menu_layout_name))
	_menu.set_item_disabled(_menu.get_item_index(Action.SAVE), not is_saveable or _library.is_preset(_menu_layout_name))
	_menu.set_item_disabled(_menu.get_item_index(Action.SAVE_AS), not is_saveable)
	if not _list.visible:
		_open_list()
	_menu.popup(Rect2i(Vector2i(get_tree().root.get_mouse_position()), Vector2i.ZERO))


func _act(action: Action) -> void:
	match action:
		Action.DUPLICATE:
			_choose(_library.duplicate_layout(_menu_layout_name))
		Action.DELETE:
			var was_current := _menu_layout_name == _library.current_name
			_library.delete_layout(_menu_layout_name)
			if was_current:
				layout_chosen.emit(_library.working)
			_update_library()
		Action.SAVE:
			_library.save()
			_update_library()
		Action.SAVE_AS:
			_ask_name(action, "Save layout as", "")
		Action.RENAME:
			_ask_name(action, "Rename layout", _menu_layout_name)


func _ask_name(action: Action, title: String, layout_name: String) -> void:
	_name_dialog_action = action
	_list.hide()
	_name_dialog.title = title
	_name_edit.text = layout_name
	_check_name(layout_name)
	_name_dialog.popup_centered()
	_name_edit.grab_focus()
	_name_edit.select_all()


func _choose(layout_name: String) -> void:
	_library.choose(layout_name)
	layout_chosen.emit(_library.working)
	_list.hide()
	_update_library()


func _check_name(layout_name: String) -> void:
	_name_dialog.get_ok_button().disabled = layout_name.strip_edges().is_empty() or _library.has_layout(layout_name.strip_edges())


func _apply_name() -> void:
	var layout_name := _name_edit.text.strip_edges()
	if _name_dialog_action == Action.RENAME:
		_library.rename_layout(_menu_layout_name, layout_name)
	else:
		_library.save_as(layout_name)
	_update_library()


func _update_library() -> void:
	update_modified()
	if _list.visible:
		_fill_list()
	library_changed.emit()
