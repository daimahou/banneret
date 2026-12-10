# The centre of the workstation: tab groups in splits, rebuilt from its layout whenever the layout changes.
# Its panels sit in a layer above the groups and never leave the scene.
class_name Dock
extends MarginContainer

signal maximise_toggled(is_maximised: bool)
signal layout_changed

const GROUP_VIEW_SCENE := preload("res://workstation/dock_group_view.tscn")

var _layout: DockLayout
var _panels: Dictionary[StringName, Control] = {}
var _panel_layer := Control.new()
var _drop_overlay := DockDropOverlay.new()
var _group_views: Array[DockGroupView] = []
var _is_maximised := false
# Null before a layout is shown.
var _root_view: Control


func initialize_panels(panels: Dictionary[StringName, Control]) -> void:
	assert(_panel_layer.get_parent() == null, "The dock's panels are initialized once.")
	_panels = panels.duplicate()
	_panel_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_panel_layer)
	for panel in _panels.values():
		panel.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
		_panel_layer.add_child(panel)
	add_child(_drop_overlay)
	_drop_overlay.find_target = _find_drop_target
	_drop_overlay.tab_dropped.connect(_drop_tab)


func apply_layout(layout: DockLayout) -> void:
	layout.keep_panels(_panels.keys())
	_layout = layout
	_rebuild()


func get_closed_panel_names() -> Array[StringName]:
	var closed_panel_names: Array[StringName] = []
	for panel_name in _panels:
		if not _layout.find_group(panel_name):
			closed_panel_names.append(panel_name)
	return closed_panel_names


func get_open_panel_names() -> Array[StringName]:
	var open_panel_names: Array[StringName] = []
	for panel_name in _panels:
		if _layout.find_group(panel_name):
			open_panel_names.append(panel_name)
	return open_panel_names


func _rebuild() -> void:
	if _root_view:
		remove_child(_root_view)
		_root_view.queue_free()
	_group_views.clear()
	var shown_area: DockArea = _layout.maximised_group if _layout.maximised_group else _layout.root
	_root_view = _add_area_view(shown_area, self)
	move_child(_panel_layer, -1)
	move_child(_drop_overlay, -1)
	var shown_groups := _layout.get_groups()
	if _layout.maximised_group:
		shown_groups.assign([_layout.maximised_group])
	for panel_name in _panels:
		if not shown_groups.any(func(group: DockGroup) -> bool: return panel_name in group.panel_names):
			_panels[panel_name].hide()
	if _is_maximised != (_layout.maximised_group != null):
		_is_maximised = not _is_maximised
		maximise_toggled.emit(_is_maximised)


func _add_area_view(area: DockArea, parent: Control) -> Control:
	if area is DockSplit:
		return _add_split_view(area as DockSplit, parent)
	return _add_group_view(area as DockGroup, parent)


func _add_split_view(split: DockSplit, parent: Control) -> SplitContainer:
	var split_view := SplitContainer.new()
	split_view.vertical = split.is_vertical
	_add_view(split_view, split, parent)
	for child in split.children:
		_add_area_view(child, split_view)
	if not split.split_offsets.is_empty():
		split_view.split_offsets = split.split_offsets
	split_view.drag_ended.connect(_store_split_offsets.bind(split, split_view))
	return split_view


func _add_group_view(group: DockGroup, parent: Control) -> DockGroupView:
	var group_view: DockGroupView = GROUP_VIEW_SCENE.instantiate()
	_add_view(group_view, group, parent)
	group_view.show_group(group, _panels, group == _layout.maximised_group)
	_group_views.append(group_view)
	group_view.add_open_menu_section("Closed panels", get_closed_panel_names())
	group_view.add_open_menu_section("Open panels", get_open_panel_names())
	group_view.panel_opened.connect(_open_panel.bind(group))
	group_view.panel_closed.connect(_close_panel)
	group_view.maximise_toggled.connect(_toggle_maximised.bind(group))
	group_view.tab_switched.connect(layout_changed.emit)
	return group_view


func _add_view(view: Control, area: DockArea, parent: Control) -> void:
	view.size_flags_horizontal = SIZE_EXPAND_FILL
	view.size_flags_vertical = SIZE_EXPAND_FILL
	view.size_flags_stretch_ratio = area.stretch_ratio
	parent.add_child(view)


func _open_panel(panel_name: StringName, group: DockGroup) -> void:
	_layout.open_panel(panel_name, group)
	_rebuild()
	layout_changed.emit()


func _close_panel(panel_name: StringName) -> void:
	_layout.close_panel(panel_name)
	_rebuild()
	layout_changed.emit()


func _toggle_maximised(group: DockGroup) -> void:
	_layout.toggle_maximised(group)
	_rebuild()
	layout_changed.emit()


func _drop_tab(panel_name: StringName, target: DockDropTarget) -> void:
	if target.is_beside:
		_layout.move_panel_beside(panel_name, target.group, target.side)
	else:
		_layout.move_panel_into(panel_name, target.group, target.tab_index)
	_rebuild()
	layout_changed.emit()


# Null over no group.
func _find_drop_target(overlay_point: Vector2) -> DockDropTarget:
	var point := _drop_overlay.get_global_transform() * overlay_point
	for group_view in _group_views:
		var group_rect := group_view.get_global_rect()
		if group_rect.has_point(point):
			var target := _create_drop_target(group_view, group_rect, point)
			target.rect.position -= _drop_overlay.global_position
			return target
	return null


func _create_drop_target(group_view: DockGroupView, group_rect: Rect2, point: Vector2) -> DockDropTarget:
	var target := DockDropTarget.new()
	target.group = group_view.get_group()
	target.rect = group_rect
	var edge_side := DockDropTarget.get_edge_side(group_rect, point)
	if group_view.get_tab_bar_global_rect().has_point(point) or edge_side == -1:
		target.tab_index = group_view.get_tab_index_at(point)
	else:
		target.is_beside = true
		target.side = edge_side as Side
		target.rect = DockDropTarget.get_half(group_rect, target.side)
	return target


func _store_split_offsets(split: DockSplit, split_view: SplitContainer) -> void:
	split.split_offsets = split_view.split_offsets
	layout_changed.emit()
