# The workstation: tab groups in splits at the centre and on a rail each side, rebuilt from its layout whenever the layout changes.
# Each tab's panel sits in a layer above the groups from the moment its tab enters the layout until it leaves.
class_name Dock
extends MarginContainer

signal maximise_toggled(is_maximised: bool)
signal layout_changed

const GROUP_VIEW_SCENE := preload("res://workstation/dock_group_view.tscn")

var _layout: DockLayout
var _panel_factories: Dictionary[StringName, Callable] = {}
var _panels: Dictionary[DockTab, DockPanel] = {}
var _panel_layer := Control.new()
var _drop_overlay := DockDropOverlay.new()
var _group_views: Array[DockGroupView] = []
var _is_maximised := false
# Null before a layout is shown.
var _root_view: Control
var _rail_views: Dictionary[Side, Control] = {}

@onready var _center: MarginContainer = %Center
@onready var _rails: Dictionary[Side, Rail] = {SIDE_LEFT: %LeftRail, SIDE_RIGHT: %RightRail}
@onready var _rail_splits: Dictionary[Side, SplitContainer] = {SIDE_LEFT: %LeftRailSplit, SIDE_RIGHT: %RightRailSplit}


func initialize(panel_factories: Dictionary[StringName, Callable]) -> void:
	assert(_panel_layer.get_parent() == null, "The dock is initialized once.")
	_panel_factories = panel_factories.duplicate()
	_panel_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_panel_layer)
	add_child(_drop_overlay)
	_drop_overlay.find_target = _find_drop_target
	_drop_overlay.tab_dropped.connect(_drop_tab)
	for side in _rails:
		_rails[side].visibility_changed.connect(_show_rail_panels.bind(side))
		_rail_splits[side].drag_ended.connect(_store_rail_width.bind(side))


func apply_layout(layout: DockLayout) -> void:
	layout.keep_types(_panel_factories.keys())
	_layout = layout
	for side in _rail_splits:
		var offset := layout.rail_widths[side] * _get_rail_offset_sign(side)
		_rail_splits[side].split_offsets = PackedInt32Array([offset])
	_rebuild()


func get_rail(side: Side) -> Rail:
	return _rails[side]


func _rebuild() -> void:
	for view: Control in [_root_view] + _rail_views.values():
		if view:
			view.get_parent().remove_child(view)
			view.queue_free()
	_group_views.clear()
	_sync_panels()
	var shown_area: DockArea = _layout.maximised_group if _layout.maximised_group else _layout.root
	_root_view = _add_area_view(shown_area, _center)
	var shown_groups := _layout.get_center_groups()
	if _layout.maximised_group:
		shown_groups.assign([_layout.maximised_group])
	for side in _rails:
		_add_rail_view(side)
		shown_groups.append_array(_layout.get_rail_groups(side))
	for tab in _panels:
		if not shown_groups.any(func(group: DockGroup) -> bool: return tab in group.tabs):
			_panels[tab].hide()
	for side in _rails:
		_show_rail_panels(side)
	if _is_maximised != (_layout.maximised_group != null):
		_is_maximised = not _is_maximised
		maximise_toggled.emit(_is_maximised)


func _sync_panels() -> void:
	var tabs := _layout.get_tabs()
	for tab in _panels.keys():
		if tab not in tabs:
			_remove_panel(tab)
	for tab in tabs:
		if not _panels.has(tab):
			_add_panel(tab)


func _add_panel(tab: DockTab) -> void:
	var panel: DockPanel = _panel_factories[tab.type].call()
	panel.apply_settings(tab.settings)
	panel.settings_changed.connect(_store_settings.bind(tab, panel))
	panel.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	_panels[tab] = panel
	_panel_layer.add_child(panel)


func _store_settings(tab: DockTab, panel: DockPanel) -> void:
	tab.settings = panel.get_settings()
	layout_changed.emit()


func _remove_panel(tab: DockTab) -> void:
	var panel := _panels[tab]
	_panels.erase(tab)
	_panel_layer.remove_child(panel)
	panel.queue_free()


func _add_rail_view(side: Side) -> void:
	var rail := _rails[side]
	var first_group_index := _group_views.size()
	_rail_views[side] = _add_area_view(_layout.rail_roots[side], rail)
	for group_view in _group_views.slice(first_group_index):
		group_view.remove_maximise()
	var first_group_view := _group_views[first_group_index]
	first_group_view.show_rail_buttons(rail.collapse_text, rail.is_pinned)
	first_group_view.rail_collapsed.connect(rail.collapse)
	first_group_view.rail_pin_toggled.connect(rail.set_pinned)
	rail.pinned_changed.connect(first_group_view.show_pinned)


func _show_rail_panels(side: Side) -> void:
	for group in _layout.get_rail_groups(side):
		for tab_index in group.tabs.size():
			var is_current_tab := tab_index == group.current_tab
			_panels[group.tabs[tab_index]].visible = _rails[side].visible and is_current_tab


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
	group_view.show_panel_types(_panel_factories.keys())
	group_view.panel_type_chosen.connect(_add_tab.bind(group))
	group_view.tab_closed.connect(_close_tab)
	group_view.maximise_toggled.connect(_toggle_maximised.bind(group))
	group_view.tab_switched.connect(layout_changed.emit)
	return group_view


func _add_view(view: Control, area: DockArea, parent: Control) -> void:
	view.size_flags_horizontal = SIZE_EXPAND_FILL
	view.size_flags_vertical = SIZE_EXPAND_FILL
	view.size_flags_stretch_ratio = area.stretch_ratio
	parent.add_child(view)


func _add_tab(type: StringName, group: DockGroup) -> void:
	_layout.add_tab(type, group)
	_rebuild()
	layout_changed.emit()


func _close_tab(tab: DockTab) -> void:
	_layout.close_tab(tab)
	_rebuild()
	layout_changed.emit()


func _toggle_maximised(group: DockGroup) -> void:
	_layout.toggle_maximised(group)
	_rebuild()
	layout_changed.emit()


func _drop_tab(tab: DockTab, target: DockDropTarget) -> void:
	if target.is_beside:
		_layout.move_tab_beside(tab, target.group, target.side)
	else:
		_layout.move_tab_into(tab, target.group, target.tab_index)
	_rebuild()
	layout_changed.emit()


# Null over no group.
func _find_drop_target(overlay_point: Vector2) -> DockDropTarget:
	var point := _drop_overlay.get_global_transform() * overlay_point
	for group_view in _group_views:
		var group_rect := group_view.get_global_rect()
		if group_view.is_visible_in_tree() and group_rect.has_point(point):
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


func _get_rail_offset_sign(side: Side) -> int:
	return 1 if side == SIDE_LEFT else -1


func _store_rail_width(side: Side) -> void:
	var offset := _rail_splits[side].split_offsets[0]
	_layout.rail_widths[side] = maxi(0, offset * _get_rail_offset_sign(side))
	layout_changed.emit()


func _store_split_offsets(split: DockSplit, split_view: SplitContainer) -> void:
	split.split_offsets = split_view.split_offsets
	layout_changed.emit()
