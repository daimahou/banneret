# The dock's arrangement: tab groups in splits at the centre and on each rail, and the centre group maximised over the others.
class_name DockLayout
extends RefCounted

const RAIL_KEYS: Dictionary[Side, String] = {SIDE_LEFT: "left", SIDE_RIGHT: "right"}

var root: DockArea = DockGroup.new()
var rail_roots: Dictionary[Side, DockArea] = {SIDE_LEFT: DockGroup.new(), SIDE_RIGHT: DockGroup.new()}
# Zero for a rail at its minimum width.
var rail_widths: Dictionary[Side, int] = {SIDE_LEFT: 0, SIDE_RIGHT: 0}
# Null when no group is maximised.
var maximised_group: DockGroup


static func create_from_dictionary(data: Dictionary) -> DockLayout:
	var layout := DockLayout.new()
	layout.root = _create_area(data.get("root", {}))
	var rails_data: Dictionary = data.get("rails", {})
	var widths_data: Dictionary = data.get("rail_widths", {})
	for side in RAIL_KEYS:
		layout.rail_roots[side] = _create_area(rails_data.get(RAIL_KEYS[side], {}))
		layout.rail_widths[side] = int(widths_data.get(RAIL_KEYS[side], 0))
	var groups := layout.get_center_groups()
	var maximised_index := int(data.get("maximised", -1))
	if maximised_index >= 0 and maximised_index < groups.size():
		layout.maximised_group = groups[maximised_index]
	layout.normalise()
	return layout


static func _create_area(data: Dictionary) -> DockArea:
	var area: DockArea
	if data.has("children"):
		var split := DockSplit.new()
		split.is_vertical = data.get("vertical", false)
		split.split_offsets = PackedInt32Array(data.get("offsets", []))
		for child_data: Dictionary in data["children"]:
			split.children.append(_create_area(child_data))
		area = split
	else:
		var group := DockGroup.new()
		for panel_name: String in data.get("panels", []):
			group.panel_names.append(StringName(panel_name))
		group.current_tab = int(data.get("current_tab", 0))
		area = group
	area.stretch_ratio = float(data.get("ratio", 1.0))
	return area


static func _get_area_data(area: DockArea, has_current_tabs: bool) -> Dictionary:
	var data := {"ratio": area.stretch_ratio}
	if area is DockSplit:
		var split := area as DockSplit
		data["vertical"] = split.is_vertical
		data["offsets"] = Array(split.split_offsets)
		var children_data: Array[Dictionary] = []
		for child in split.children:
			children_data.append(_get_area_data(child, has_current_tabs))
		data["children"] = children_data
	else:
		var group := area as DockGroup
		data["panels"] = group.panel_names.map(func(panel_name: StringName) -> String: return String(panel_name))
		if has_current_tabs:
			data["current_tab"] = group.current_tab
	return data


static func _normalise(area: DockArea) -> DockArea:
	if area is DockGroup:
		return null if (area as DockGroup).panel_names.is_empty() else area
	var split := area as DockSplit
	var children: Array[DockArea] = []
	for child in split.children:
		var normalised_child := _normalise(child)
		var nested_split := normalised_child as DockSplit
		if nested_split and nested_split.is_vertical == split.is_vertical:
			_scale_children_ratios(nested_split)
			children.append_array(nested_split.children)
		elif normalised_child:
			children.append(normalised_child)
	if children != split.children:
		split.split_offsets = PackedInt32Array()
	split.children = children
	if children.is_empty():
		return null
	if children.size() == 1:
		children[0].stretch_ratio = split.stretch_ratio
		return children[0]
	return split


static func _scale_children_ratios(split: DockSplit) -> void:
	var ratio_sum := 0.0
	for child in split.children:
		ratio_sum += child.stretch_ratio
	for child in split.children:
		child.stretch_ratio *= split.stretch_ratio / ratio_sum


static func _add_groups(area: DockArea, groups: Array[DockGroup]) -> void:
	if area is DockGroup:
		groups.append(area)
	else:
		for child in (area as DockSplit).children:
			_add_groups(child, groups)


func to_dictionary() -> Dictionary:
	var maximised_index := get_center_groups().find(maximised_group)
	return {
		"root": _get_area_data(root, true),
		"rails": _get_rails_data(true),
		"rail_widths": _get_rail_widths_data(),
		"maximised": maximised_index,
	}


# What a saved layout is compared on: its splits and groups, without which tabs are current or which group is maximised.
func get_arrangement() -> Dictionary:
	return {"root": _get_area_data(root, false), "rails": _get_rails_data(false), "rail_widths": _get_rail_widths_data()}


func _get_rail_widths_data() -> Dictionary:
	var data := {}
	for side in RAIL_KEYS:
		data[RAIL_KEYS[side]] = rail_widths[side]
	return data


func _get_rails_data(has_current_tabs: bool) -> Dictionary:
	var data := {}
	for side in RAIL_KEYS:
		data[RAIL_KEYS[side]] = _get_area_data(rail_roots[side], has_current_tabs)
	return data


func get_groups() -> Array[DockGroup]:
	var groups := get_center_groups()
	for side in RAIL_KEYS:
		_add_groups(rail_roots[side], groups)
	return groups


func get_center_groups() -> Array[DockGroup]:
	var groups: Array[DockGroup] = []
	_add_groups(root, groups)
	return groups


func get_rail_groups(side: Side) -> Array[DockGroup]:
	var groups: Array[DockGroup] = []
	_add_groups(rail_roots[side], groups)
	return groups


# Null for a closed panel.
func find_group(panel_name: StringName) -> DockGroup:
	for group in get_groups():
		if panel_name in group.panel_names:
			return group
	return null


func open_panel(panel_name: StringName, group: DockGroup) -> void:
	var open_group := find_group(panel_name)
	if open_group == group:
		group.current_tab = group.panel_names.find(panel_name)
	elif open_group:
		move_panel_into(panel_name, group, group.panel_names.size())
	else:
		group.panel_names.append(panel_name)
		group.current_tab = group.panel_names.size() - 1


func close_panel(panel_name: StringName) -> void:
	var group := find_group(panel_name)
	_remove_tab(group, group.panel_names.find(panel_name))
	normalise()


func move_panel_into(panel_name: StringName, group: DockGroup, tab_index: int) -> void:
	var source := find_group(panel_name)
	var source_tab := source.panel_names.find(panel_name)
	_remove_tab(source, source_tab)
	if source == group and source_tab < tab_index:
		tab_index -= 1
	group.panel_names.insert(clampi(tab_index, 0, group.panel_names.size()), panel_name)
	group.current_tab = group.panel_names.find(panel_name)
	normalise()


func move_panel_beside(panel_name: StringName, group: DockGroup, side: Side) -> void:
	var source := find_group(panel_name)
	if source == group and group.panel_names.size() == 1:
		return
	_remove_tab(source, source.panel_names.find(panel_name))
	var new_group := DockGroup.new()
	new_group.panel_names = [panel_name]
	var is_vertical := side == SIDE_TOP or side == SIDE_BOTTOM
	var is_before := side == SIDE_LEFT or side == SIDE_TOP
	var parent := _find_parent(group)
	if parent and parent.is_vertical == is_vertical:
		group.stretch_ratio /= 2.0
		new_group.stretch_ratio = group.stretch_ratio
		parent.children.insert(parent.children.find(group) + (0 if is_before else 1), new_group)
		parent.split_offsets = PackedInt32Array()
	else:
		var split := DockSplit.new()
		split.is_vertical = is_vertical
		split.stretch_ratio = group.stretch_ratio
		group.stretch_ratio = 1.0
		split.children.assign([new_group, group] if is_before else [group, new_group])
		_replace(group, split, parent)
	maximised_group = null
	normalise()


func keep_panels(panel_names: Array[StringName]) -> void:
	for group in get_groups():
		for panel_name in group.panel_names.duplicate():
			if panel_name not in panel_names:
				_remove_tab(group, group.panel_names.find(panel_name))
	normalise()


func toggle_maximised(group: DockGroup) -> void:
	maximised_group = null if group == maximised_group else group


func normalise() -> void:
	root = _normalise_root(root)
	for side in RAIL_KEYS:
		rail_roots[side] = _normalise_root(rail_roots[side])
	if maximised_group not in get_center_groups():
		maximised_group = null


static func _normalise_root(area: DockArea) -> DockArea:
	var normalised := _normalise(area)
	return normalised if normalised else DockGroup.new()


func _remove_tab(group: DockGroup, tab_index: int) -> void:
	group.panel_names.remove_at(tab_index)
	if tab_index < group.current_tab:
		group.current_tab -= 1
	group.current_tab = clampi(group.current_tab, 0, maxi(group.panel_names.size() - 1, 0))


# Null for a root.
func _find_parent(area: DockArea) -> DockSplit:
	var pending: Array[DockArea] = [root]
	pending.append_array(rail_roots.values())
	while not pending.is_empty():
		var split := pending.pop_back() as DockSplit
		if split and area in split.children:
			return split
		if split:
			pending.append_array(split.children)
	return null


func _replace(area: DockArea, replacement: DockArea, parent: DockSplit) -> void:
	if not parent:
		_replace_root(area, replacement)
		return
	parent.children[parent.children.find(area)] = replacement
	parent.split_offsets = PackedInt32Array()


func _replace_root(area: DockArea, replacement: DockArea) -> void:
	if area == root:
		root = replacement
		return
	for side in RAIL_KEYS:
		if rail_roots[side] == area:
			rail_roots[side] = replacement
