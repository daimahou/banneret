class_name DockSplit
extends DockArea

var is_vertical := false
var children: Array[DockArea] = []
# Empty for the dividers' default places, set by the children's stretch ratios.
var split_offsets := PackedInt32Array()
