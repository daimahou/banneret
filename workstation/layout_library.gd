# The layouts to choose from: read-only presets and saved ones, the one in use, and its working copy with any unsaved changes.
class_name LayoutLibrary
extends RefCounted

const COPY_SUFFIX := " copy"

var current_name := DockPresets.DEFAULT_NAME
var working: DockLayout
var _panel_names: Array[StringName]
var _presets: Dictionary[String, Dictionary] = {DockPresets.DEFAULT_NAME: DockPresets.create_default().to_dictionary()}
var _saved: Dictionary[String, Dictionary] = {}


static func read_file(path: String, panel_names: Array[StringName]) -> LayoutLibrary:
	var library := LayoutLibrary.new(panel_names)
	if not FileAccess.file_exists(path):
		return library
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return library
	var saved: Variant = data.get("saved")
	if saved is Dictionary:
		for layout_name: String in saved:
			if library._can_use_name(layout_name) and _is_layout_data(saved[layout_name]):
				library._saved[layout_name] = saved[layout_name]
	var current: Variant = data.get("current")
	if current is String and library.has_layout(current):
		library.choose(current)
		if _is_layout_data(data.get("working")):
			library.working = library._decode_layout(data["working"])
	return library


func _init(panel_names: Array[StringName]) -> void:
	_panel_names = panel_names.duplicate()
	choose(DockPresets.DEFAULT_NAME)


func write_file(path: String) -> Error:
	return JsonFile.write(path, {"saved": _saved, "current": current_name, "working": working.to_dictionary()})


func get_names() -> Array[String]:
	var names: Array[String] = []
	names.append_array(_presets.keys())
	names.append_array(_saved.keys())
	return names


func has_layout(layout_name: String) -> bool:
	return _presets.has(layout_name) or _saved.has(layout_name)


func is_preset(layout_name: String) -> bool:
	return _presets.has(layout_name)


func is_modified() -> bool:
	return working.get_arrangement() != _create_layout(current_name).get_arrangement()


func choose(layout_name: String) -> void:
	current_name = layout_name
	working = _create_layout(layout_name)


func save() -> void:
	if not is_preset(current_name):
		_saved[current_name] = working.to_dictionary()


func save_as(layout_name: String) -> void:
	if not _can_use_name(layout_name):
		return
	_saved[layout_name] = working.to_dictionary()
	current_name = layout_name


func duplicate_layout(layout_name: String) -> String:
	var copy_name := layout_name + COPY_SUFFIX
	var copy_number := 2
	while has_layout(copy_name):
		copy_name = "%s%s %d" % [layout_name, COPY_SUFFIX, copy_number]
		copy_number += 1
	_saved[copy_name] = _get_layout_data(layout_name)
	return copy_name


func rename_layout(layout_name: String, new_name: String) -> void:
	if not _saved.has(layout_name) or not _can_use_name(new_name):
		return
	var renamed: Dictionary[String, Dictionary] = {}
	for saved_name in _saved:
		renamed[new_name if saved_name == layout_name else saved_name] = _saved[saved_name]
	_saved = renamed
	if current_name == layout_name:
		current_name = new_name


func delete_layout(layout_name: String) -> void:
	if is_preset(layout_name):
		return
	_saved.erase(layout_name)
	if layout_name == current_name:
		choose(DockPresets.DEFAULT_NAME)


func _create_layout(layout_name: String) -> DockLayout:
	return _decode_layout(_get_layout_data(layout_name))


func _decode_layout(data: Dictionary) -> DockLayout:
	var layout := DockLayout.create_from_dictionary(data)
	layout.keep_panels(_panel_names)
	return layout


func _get_layout_data(layout_name: String) -> Dictionary:
	return _presets[layout_name] if is_preset(layout_name) else _saved[layout_name]


func _can_use_name(layout_name: String) -> bool:
	return not layout_name.strip_edges().is_empty() and not has_layout(layout_name)


static func _is_layout_data(data: Variant) -> bool:
	if not data is Dictionary or not _is_integer(data.get("maximised", -1)):
		return false
	var seen_panels: Dictionary[String, bool] = {}
	var has_valid_rails := _is_rails_data(data.get("rails", {}), seen_panels) and _is_rail_widths_data(data.get("rail_widths", {}))
	return _is_area_data(data.get("root"), seen_panels) and has_valid_rails


static func _is_rails_data(rails: Variant, seen_panels: Dictionary[String, bool]) -> bool:
	if not rails is Dictionary:
		return false
	for rail_key: Variant in rails:
		if rail_key not in DockLayout.RAIL_KEYS.values() or not _is_area_data(rails[rail_key], seen_panels):
			return false
	return true


static func _is_rail_widths_data(widths: Variant) -> bool:
	if not widths is Dictionary:
		return false
	for rail_key: Variant in widths:
		var width: Variant = widths[rail_key]
		if rail_key not in DockLayout.RAIL_KEYS.values() or not _is_integer(width) or width < 0:
			return false
	return true


static func _is_area_data(area: Variant, seen_panels: Dictionary[String, bool]) -> bool:
	if not area is Dictionary:
		return false
	var ratio: Variant = area.get("ratio", 1.0)
	if not (ratio is int or ratio is float) or not is_finite(ratio) or ratio <= 0.0:
		return false
	if area.has("children"):
		var children: Variant = area["children"]
		var offsets: Variant = area.get("offsets", [])
		if not children is Array or children.size() < 2 or not offsets is Array or not area.get("vertical", false) is bool:
			return false
		if not offsets.is_empty() and offsets.size() != children.size() - 1:
			return false
		return offsets.all(_is_integer) and children.all(func(child: Variant) -> bool: return _is_area_data(child, seen_panels))
	var panels: Variant = area.get("panels")
	var current_tab: Variant = area.get("current_tab", 0)
	if not panels is Array or not _is_integer(current_tab) or current_tab < 0 or current_tab >= maxi(1, panels.size()):
		return false
	for panel_name: Variant in panels:
		if not panel_name is String or panel_name.is_empty() or seen_panels.has(panel_name):
			return false
		seen_panels[panel_name] = true
	return true


static func _is_integer(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and value == floor(value))
