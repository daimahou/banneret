extends Control

const PANEL_SCENES: Dictionary[StringName, PackedScene] = {
	&"Characters": preload("res://characters/characters_panel.tscn"),
}

var layouts_path := "user://layouts.json"
var characters_path := "user://characters.json"
var _layouts: LayoutLibrary
var _characters: Characters

@onready var _dock: Dock = %Dock
@onready var _left_rail_button: Button = %LeftRailButton
@onready var _right_rail_button: Button = %RightRailButton
@onready var _layout_selector: LayoutSelector = %LayoutSelector


func _ready() -> void:
	_characters = Characters.read_file(characters_path)
	if _characters.replace_invalid_uids():
		_write_characters()
	_characters.changed.connect(_write_characters)
	_dock.initialize_panel_types(PANEL_SCENES)
	_dock.panel_added.connect(_connect_panel)
	_connect_rail(_dock.get_rail(SIDE_LEFT), _left_rail_button)
	_connect_rail(_dock.get_rail(SIDE_RIGHT), _right_rail_button)
	_layouts = LayoutLibrary.read_file(layouts_path, PANEL_SCENES.keys())
	_dock.apply_layout(_layouts.working)
	_layout_selector.show_library(_layouts)
	_layout_selector.layout_chosen.connect(_dock.apply_layout)
	_layout_selector.library_changed.connect(_write_layouts)
	_dock.layout_changed.connect(_layout_selector.update_modified)
	_dock.layout_changed.connect(_write_layouts)


func _connect_panel(panel: Control) -> void:
	if panel is CharactersPanel:
		_connect_characters_panel(panel)


func _connect_characters_panel(panel: CharactersPanel) -> void:
	panel.show_characters(_characters)
	panel.create_requested.connect(_characters.create)
	panel.rename_requested.connect(_characters.rename)
	panel.delete_requested.connect(_characters.delete)


func _connect_rail(rail: Rail, open_button: Button) -> void:
	open_button.visible = not rail.visible
	rail.visibility_changed.connect(func() -> void: open_button.visible = not rail.visible)
	open_button.pressed.connect(rail.open)
	_dock.maximise_toggled.connect(func(is_maximised: bool) -> void: rail.is_dock_maximised = is_maximised)


func _write_layouts() -> void:
	var error := _layouts.write_file(layouts_path)
	if error != OK:
		push_warning("Could not save dock layouts: %s" % error_string(error))


func _write_characters() -> void:
	var error := _characters.write_file(characters_path)
	if error != OK:
		push_warning("Could not save characters: %s" % error_string(error))
