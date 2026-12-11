# A panel the dock shows in a tab. Its settings are what its tab saves in the layout and gives back to a new panel.
class_name DockPanel
extends Control

signal settings_changed


func get_settings() -> Dictionary:
	return {}


func apply_settings(_settings: Dictionary) -> void:
	pass
