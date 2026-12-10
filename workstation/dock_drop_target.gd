# Where a dragged tab would land: into a group, or beside it on one side.
class_name DockDropTarget
extends RefCounted

const EDGE_ZONE := 0.25

var group: DockGroup
var is_beside := false
var side: Side
var tab_index: int
var rect: Rect2


# -1 for a point in the centre of the rect.
static func get_edge_side(area: Rect2, point: Vector2) -> int:
	var relative := (point - area.position) / area.size
	var distances: Dictionary[Side, float] = {
		SIDE_LEFT: relative.x, SIDE_RIGHT: 1.0 - relative.x, SIDE_TOP: relative.y, SIDE_BOTTOM: 1.0 - relative.y,
	}
	var nearest_side := SIDE_LEFT
	for edge_side: Side in distances:
		if distances[edge_side] < distances[nearest_side]:
			nearest_side = edge_side
	return nearest_side if distances[nearest_side] < EDGE_ZONE else -1


static func get_half(area: Rect2, half_side: Side) -> Rect2:
	var half := area
	if half_side == SIDE_LEFT or half_side == SIDE_RIGHT:
		half.size.x /= 2.0
	else:
		half.size.y /= 2.0
	if half_side == SIDE_RIGHT:
		half.position.x += half.size.x
	elif half_side == SIDE_BOTTOM:
		half.position.y += half.size.y
	return half
