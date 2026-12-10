extends Control

const PANEL_NAMES: Array[StringName] = [&"Combat", &"Loadout", &"Shop"]

@onready var _dock: Dock = %Dock
@onready var _stats_rail: Rail = %StatsRail
@onready var _inspector_rail: Rail = %InspectorRail
@onready var _stats_rail_button: Button = %StatsRailButton
@onready var _inspector_rail_button: Button = %InspectorRailButton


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
	_dock.apply_layout(DockLayout.create_from_dictionary({
		"root": {
			"children": [
				{"panels": ["Combat"]},
				{"panels": ["Loadout", "Shop"]},
			],
		},
	}))


func _connect_rail(rail: Rail, open_button: Button) -> void:
	open_button.visible = not rail.visible
	rail.visibility_changed.connect(func() -> void: open_button.visible = not rail.visible)
	open_button.pressed.connect(rail.open)
	_dock.maximise_toggled.connect(func(is_maximised: bool) -> void: rail.is_dock_maximised = is_maximised)
