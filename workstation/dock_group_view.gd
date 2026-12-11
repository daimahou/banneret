# A tab group of the dock: its tabs and buttons over its current panel.
class_name DockGroupView
extends PanelContainer

signal panel_type_chosen(type: StringName)
signal tab_closed(tab: DockTab)
signal maximise_toggled
signal tab_switched
signal rail_collapsed
signal rail_pin_toggled(is_pinned: bool)

enum Option { MAXIMISE, CLOSE }

var _group: DockGroup
var _panels: Dictionary[DockTab, DockPanel] = {}

@onready var _tab_bar: TabBar = $Column/Header/Row/TabBar
@onready var _open_button: MenuButton = $Column/Header/Row/OpenButton
@onready var _options_button: MenuButton = $Column/Header/Row/OptionsButton
@onready var _maximise_button: Button = $Column/Header/Row/MaximiseButton
@onready var _pin_button: Button = $Column/Header/Row/PinButton
@onready var _collapse_button: Button = $Column/Header/Row/CollapseButton
@onready var _slot: DockPanelSlot = $Column/Slot


func show_group(group: DockGroup, panels: Dictionary[DockTab, DockPanel], is_maximised: bool) -> void:
	_group = group
	_panels = panels
	for tab in group.tabs:
		_tab_bar.add_tab(tab.type)
	if not group.tabs.is_empty():
		_tab_bar.current_tab = group.current_tab
	_tab_bar.tab_changed.connect(_switch_tab)
	_tab_bar.set_drag_forwarding(_get_tab_drag_data, Callable(), Callable())
	_tab_bar.tab_close_pressed.connect(_close_tab)
	_show_current_panel()
	_maximise_button.text = "⤡" if is_maximised else "⤢"
	_maximise_button.tooltip_text = "Restore" if is_maximised else "Maximise"
	_maximise_button.pressed.connect(maximise_toggled.emit)
	_open_button.get_popup().index_pressed.connect(_choose_panel_type)
	_add_options(is_maximised)


func show_panel_types(types: Array[StringName]) -> void:
	var popup := _open_button.get_popup()
	for type in types:
		popup.add_item(type)
		popup.set_item_metadata(popup.item_count - 1, type)


func remove_maximise() -> void:
	_maximise_button.hide()
	var popup := _options_button.get_popup()
	popup.remove_item(popup.get_item_index(Option.MAXIMISE))


func show_rail_buttons(collapse_text: String, is_pinned: bool) -> void:
	_collapse_button.text = collapse_text
	_collapse_button.show()
	_collapse_button.pressed.connect(rail_collapsed.emit)
	_pin_button.show()
	show_pinned(is_pinned)
	_pin_button.toggled.connect(_toggle_rail_pin)


func show_pinned(is_pinned: bool) -> void:
	_pin_button.set_pressed_no_signal(is_pinned)
	_show_pin_state(is_pinned)


func _toggle_rail_pin(is_pinned: bool) -> void:
	_show_pin_state(is_pinned)
	rail_pin_toggled.emit(is_pinned)


func _show_pin_state(is_pinned: bool) -> void:
	_pin_button.text = "◉" if is_pinned else "○"
	_pin_button.tooltip_text = "Unpin" if is_pinned else "Pin"


func _add_options(is_maximised: bool) -> void:
	var popup := _options_button.get_popup()
	popup.add_item("Restore" if is_maximised else "Maximise", Option.MAXIMISE)
	popup.add_item("Close", Option.CLOSE)
	popup.set_item_disabled(popup.get_item_index(Option.CLOSE), _group.tabs.is_empty())
	popup.id_pressed.connect(_choose_option)


func _choose_option(option: Option) -> void:
	if option == Option.MAXIMISE:
		maximise_toggled.emit()
	else:
		_close_tab(_group.current_tab)


func _choose_panel_type(item_index: int) -> void:
	panel_type_chosen.emit(_open_button.get_popup().get_item_metadata(item_index))


func _close_tab(tab_index: int) -> void:
	tab_closed.emit(_group.tabs[tab_index])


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
	return _group.tabs.size() if tab_index == -1 else tab_index


func _get_tab_drag_data(at_position: Vector2) -> Variant:
	var tab_index := _tab_bar.get_tab_idx_at_point(at_position)
	if tab_index == -1:
		return null
	var preview := Label.new()
	preview.text = _group.tabs[tab_index].type
	preview.theme_type_variation = &"DockTitle"
	_tab_bar.set_drag_preview(preview)
	return {DockDropOverlay.DRAG_KEY: _group.tabs[tab_index]}


func _show_current_panel() -> void:
	var has_panels := not _group.tabs.is_empty()
	_slot.panel = _panels[_group.tabs[_group.current_tab]] if has_panels else null
	for tab in _group.tabs:
		var panel := _panels[tab]
		panel.visible = panel == _slot.panel
