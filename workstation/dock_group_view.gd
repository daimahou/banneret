# A tab group of the dock: its tabs and buttons over its current panel.
class_name DockGroupView
extends PanelContainer

signal panel_opened(panel_name: StringName)
signal panel_closed(panel_name: StringName)
signal maximise_toggled
signal tab_switched

enum Option { MAXIMISE, CLOSE }

var _group: DockGroup
var _panels: Dictionary[StringName, Control] = {}

@onready var _tab_bar: TabBar = $Column/Header/Row/TabBar
@onready var _open_button: MenuButton = $Column/Header/Row/OpenButton
@onready var _options_button: MenuButton = $Column/Header/Row/OptionsButton
@onready var _maximise_button: Button = $Column/Header/Row/MaximiseButton
@onready var _slot: DockPanelSlot = $Column/Slot


func show_group(group: DockGroup, panels: Dictionary[StringName, Control], is_maximised: bool) -> void:
	_group = group
	_panels = panels
	for panel_name in group.panel_names:
		_tab_bar.add_tab(panel_name)
	if not group.panel_names.is_empty():
		_tab_bar.current_tab = group.current_tab
	_tab_bar.tab_changed.connect(_switch_tab)
	_tab_bar.set_drag_forwarding(_get_tab_drag_data, Callable(), Callable())
	_tab_bar.tab_close_pressed.connect(_close_tab)
	_show_current_panel()
	_maximise_button.text = "⤡" if is_maximised else "⤢"
	_maximise_button.tooltip_text = "Restore" if is_maximised else "Maximise"
	_maximise_button.pressed.connect(maximise_toggled.emit)
	_open_button.get_popup().index_pressed.connect(_open_menu_item)
	_add_options(is_maximised)


func add_open_menu_section(title: String, panel_names: Array[StringName]) -> void:
	if panel_names.is_empty():
		return
	var popup := _open_button.get_popup()
	popup.add_separator(title)
	for panel_name in panel_names:
		popup.add_item(panel_name)
		popup.set_item_metadata(popup.item_count - 1, panel_name)


func _add_options(is_maximised: bool) -> void:
	var popup := _options_button.get_popup()
	popup.add_item("Restore" if is_maximised else "Maximise", Option.MAXIMISE)
	popup.add_item("Close", Option.CLOSE)
	popup.set_item_disabled(popup.get_item_index(Option.CLOSE), _group.panel_names.is_empty())
	popup.id_pressed.connect(_choose_option)


func _choose_option(option: Option) -> void:
	if option == Option.MAXIMISE:
		maximise_toggled.emit()
	else:
		_close_tab(_group.current_tab)


func _open_menu_item(item_index: int) -> void:
	panel_opened.emit(_open_button.get_popup().get_item_metadata(item_index))


func _close_tab(tab_index: int) -> void:
	panel_closed.emit(_group.panel_names[tab_index])


func _switch_tab(tab_index: int) -> void:
	_group.current_tab = tab_index
	_show_current_panel()
	tab_switched.emit()


func get_group() -> DockGroup:
	return _group


func get_tab_bar_global_rect() -> Rect2:
	return _tab_bar.get_global_rect()


# The group's tab count for a point past its last tab.
func get_tab_index_at(global_point: Vector2) -> int:
	var tab_index := _tab_bar.get_tab_idx_at_point(_tab_bar.get_global_transform().affine_inverse() * global_point)
	return _group.panel_names.size() if tab_index == -1 else tab_index


func _get_tab_drag_data(at_position: Vector2) -> Variant:
	var tab_index := _tab_bar.get_tab_idx_at_point(at_position)
	if tab_index == -1:
		return null
	var preview := Label.new()
	preview.text = _group.panel_names[tab_index]
	preview.theme_type_variation = &"DockTitle"
	_tab_bar.set_drag_preview(preview)
	return {DockDropOverlay.DRAG_KEY: _group.panel_names[tab_index]}


func _show_current_panel() -> void:
	for tab_index in _group.panel_names.size():
		if tab_index != _group.current_tab:
			DockPanelSlot.park(_panels[_group.panel_names[tab_index]])
	var has_panels := not _group.panel_names.is_empty()
	_slot.panel = _panels[_group.panel_names[_group.current_tab]] if has_panels else null
