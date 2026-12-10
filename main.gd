extends Control

const PANEL_NAMES: Array[StringName] = [&"Combat", &"Loadout", &"Shop"]

var layouts_path := "user://layouts.json"
var _layouts: LayoutLibrary

@onready var _dock: Dock = %Dock
@onready var _stats_rail: Rail = %StatsRail
@onready var _inspector_rail: Rail = %InspectorRail
@onready var _stats_rail_button: Button = %StatsRailButton
@onready var _inspector_rail_button: Button = %InspectorRailButton
@onready var _layout_selector: LayoutSelector = %LayoutSelector


func _ready() -> void:
	var panels: Dictionary[StringName, Control] = {}
	for panel_name in PANEL_NAMES:
		var panel := Label.new()
		panel.name = panel_name
		panel.text = panel_name
		panel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		panel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		panels[panel_name] = panel
	_dock.initialize_panels(panels)
	_connect_rail(_stats_rail, _stats_rail_button)
	_connect_rail(_inspector_rail, _inspector_rail_button)
	_layouts = LayoutLibrary.read_file(layouts_path, PANEL_NAMES)
	_dock.apply_layout(_layouts.working)
	_layout_selector.show_library(_layouts)
	_layout_selector.layout_chosen.connect(_dock.apply_layout)
	_layout_selector.library_changed.connect(_write_layouts)
	_dock.layout_changed.connect(_layout_selector.update_modified)
	_dock.layout_changed.connect(_write_layouts)


func _connect_rail(rail: Rail, open_button: Button) -> void:
	open_button.visible = not rail.visible
	rail.visibility_changed.connect(func() -> void: open_button.visible = not rail.visible)
	open_button.pressed.connect(rail.open)
	_dock.maximise_toggled.connect(func(is_maximised: bool) -> void: rail.is_dock_maximised = is_maximised)


func _write_layouts() -> void:
	var error := _layouts.write_file(layouts_path)
	if error != OK:
		push_warning("Could not save dock layouts: %s" % error_string(error))
