class_name DockPresets

const DEFAULT_NAME := "Default"


static func create_default() -> DockLayout:
	return DockLayout.create_from_dictionary({
		"root": {"panels": ["Characters"]},
	})
