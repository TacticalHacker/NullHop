class_name CourseLayout
extends RefCounted
## The course as data: an ordered list of segments, each a kind and a length in tiles.
## Pure data, so CourseValidator can prove the course is passable without running the game.
## Spikes and overhead bars sit on floor; only GAP has no floor.

enum Kind { FLOOR, GAP, SPIKES, OVERHEAD }

## Fixed obstacle geometry in px (see specs/001-player-movement-obstacles/data-model.md).
const SPIKE_HEIGHT_PX: float = 12.0
## Distance from the floor to the underside of an overhead bar.
const OVERHEAD_CLEARANCE_PX: float = 16.0
## Thickness of an overhead bar. Its top is at clearance + thickness.
const OVERHEAD_THICKNESS_PX: float = 36.0

## Each segment is Vector2i(kind, tiles).
var segments: Array[Vector2i] = []


func ground(tiles: int) -> CourseLayout:
	return _add(Kind.FLOOR, tiles)


func gap(tiles: int) -> CourseLayout:
	return _add(Kind.GAP, tiles)


func spikes(tiles: int) -> CourseLayout:
	return _add(Kind.SPIKES, tiles)


func overhead(tiles: int) -> CourseLayout:
	return _add(Kind.OVERHEAD, tiles)


func size() -> int:
	return segments.size()


func kind_at(index: int) -> int:
	return segments[index].x


func tiles_at(index: int) -> int:
	return segments[index].y


func total_tiles() -> int:
	var total: int = 0
	for segment in segments:
		total += segment.y
	return total


## True for the kinds that can end an attempt.
static func is_obstacle(kind: int) -> bool:
	return kind != Kind.FLOOR


## Indices of every obstacle segment, in course order.
func obstacle_indices() -> Array[int]:
	var indices: Array[int] = []
	for i in segments.size():
		if is_obstacle(kind_at(i)):
			indices.append(i)
	return indices


## Floor tiles strictly between two segment indices (a before b).
func floor_tiles_between(a: int, b: int) -> int:
	var total: int = 0
	for i in range(a + 1, b):
		if kind_at(i) == Kind.FLOOR:
			total += tiles_at(i)
	return total


func _add(kind: Kind, tiles: int) -> CourseLayout:
	segments.append(Vector2i(kind, tiles))
	return self


## The course shipped in the game: 13 obstacles that get closer together toward the end.
## CourseValidator must accept it for any change to this layout or to MovementSettings.
static func default_course() -> CourseLayout:
	var course := CourseLayout.new()
	course.ground(10)  # safe start: room to try the controls
	course.spikes(2)
	course.ground(6)
	course.gap(3)
	course.ground(6)
	course.overhead(3)
	course.ground(5)
	course.spikes(2)
	course.ground(5)
	course.gap(5)
	course.ground(4)
	course.overhead(4)
	course.ground(4)
	course.spikes(2)
	course.ground(3)
	course.overhead(3)
	course.ground(3)
	course.gap(7)
	course.ground(3)
	course.spikes(2)
	course.ground(2)
	course.overhead(3)
	course.ground(2)
	course.gap(6)
	course.ground(2)
	course.spikes(2)
	course.ground(6)  # end area
	return course
