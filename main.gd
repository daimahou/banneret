extends Control

const PANEL_NAMES: Array[StringName] = [&"Combat", &"Loadout", &"Shop"]

@onready var _dock: Dock = $Dock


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
	_dock.apply_layout(DockLayout.create_from_dictionary({
		"root": {
			"children": [
				{"panels": ["Combat"]},
				{"panels": ["Loadout", "Shop"]},
			],
		},
	}))
