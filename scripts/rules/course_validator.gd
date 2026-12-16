class_name CourseValidator
extends RefCounted
## Proves a CourseLayout can be passed with the character's real abilities (FR-015) and that
## it gets harder toward the end (FR-016). Each check returns a list of problems; empty means
## the check passed. The checks are described in specs/001-player-movement-obstacles/data-model.md.

## Gaps and spikes may use at most this share of the theoretical reach, leaving room for timing.
const REACH_MARGIN: float = 0.9
const MIN_START_TILES: int = 8
const MIN_END_TILES: int = 4
## Floor tiles needed between two obstacles so the player can land and react.
const MIN_SPACING_TILES: int = 2
const MIN_OVERHEAD_TILES: int = 2
const MIN_OBSTACLES: int = 12


## Runs every check. Empty when the course is valid.
static func validate(layout: CourseLayout, s: MovementSettings) -> Array[String]:
	var errors: Array[String] = []
	errors.append_array(check_start_and_end(layout))
	errors.append_array(check_gaps(layout, s))
	errors.append_array(check_spikes(layout, s))
	errors.append_array(check_overheads(layout, s))
	errors.append_array(check_spacing(layout))
	errors.append_array(check_variety(layout))
	errors.append_array(check_ramp(layout))
	return errors


## Check 1: a hazard-free start, a floor to finish on, and no zero-length segments.
static func check_start_and_end(layout: CourseLayout) -> Array[String]:
	var errors: Array[String] = []
	if layout.size() == 0:
		errors.append("the course is empty")
		return errors
	for i in layout.size():
		if layout.tiles_at(i) < 1:
			errors.append("segment %d has no length" % i)
	if layout.kind_at(0) != CourseLayout.Kind.FLOOR or layout.tiles_at(0) < MIN_START_TILES:
		errors.append("the course must start with at least %d tiles of floor" % MIN_START_TILES)
	var last: int = layout.size() - 1
	if layout.kind_at(last) != CourseLayout.Kind.FLOOR or layout.tiles_at(last) < MIN_END_TILES:
		errors.append("the course must end with at least %d tiles of floor" % MIN_END_TILES)
	return errors


## Check 2: every gap is between floor and can be crossed with a double jump.
static func check_gaps(layout: CourseLayout, s: MovementSettings) -> Array[String]:
	var errors: Array[String] = []
	var limit_px: float = REACH_MARGIN * JumpReach.double_jump_reach(s)
	var last: int = layout.size() - 1
	for i in layout.size():
		if layout.kind_at(i) != CourseLayout.Kind.GAP:
			continue
		var at_edge: bool = i == 0 or i == last
		if at_edge or layout.kind_at(i - 1) == CourseLayout.Kind.GAP or layout.kind_at(i + 1) == CourseLayout.Kind.GAP:
			errors.append("gap at segment %d must have floor on both sides" % i)
		var width_px: float = float(layout.tiles_at(i) * s.tile_size)
		if width_px > limit_px:
			errors.append("gap at segment %d is %.0f px wide but a double jump safely reaches %.0f px" % [i, width_px, limit_px])
	return errors


## Check 3: every spike strip, plus the body width, fits inside what one jump clears.
static func check_spikes(layout: CourseLayout, s: MovementSettings) -> Array[String]:
	var errors: Array[String] = []
	var limit_px: float = REACH_MARGIN * JumpReach.clear_length_over(s, CourseLayout.SPIKE_HEIGHT_PX)
	for i in layout.size():
		if layout.kind_at(i) != CourseLayout.Kind.SPIKES:
			continue
		var needed_px: float = float(layout.tiles_at(i) * s.tile_size) + s.body_width
		if needed_px > limit_px:
			errors.append("spikes at segment %d need %.0f px of clear jump but only %.0f px is safe" % [i, needed_px, limit_px])
	return errors


## Check 4: overhead bars can only be passed by ducking.
static func check_overheads(layout: CourseLayout, s: MovementSettings) -> Array[String]:
	var errors: Array[String] = []
	var has_bar: bool = false
	for i in layout.size():
		if layout.kind_at(i) != CourseLayout.Kind.OVERHEAD:
			continue
		has_bar = true
		if layout.tiles_at(i) < MIN_OVERHEAD_TILES:
			errors.append("overhead bar at segment %d must be at least %d tiles long" % [i, MIN_OVERHEAD_TILES])
	if not has_bar:
		return errors
	var clearance: float = CourseLayout.OVERHEAD_CLEARANCE_PX
	if s.ducking_height >= clearance:
		errors.append("a ducked body (%.0f px) would hit bars that start %.0f px above the floor" % [s.ducking_height, clearance])
	if s.standing_height <= clearance:
		errors.append("a standing body (%.0f px) fits under the bars, so ducking would not be needed" % s.standing_height)
	if clearance + CourseLayout.OVERHEAD_THICKNESS_PX <= JumpReach.apex_height(s):
		errors.append("a single jump goes over the bars, so ducking would not be needed")
	return errors


## Check 5: enough floor between obstacles to land and react.
static func check_spacing(layout: CourseLayout) -> Array[String]:
	var errors: Array[String] = []
	var floor_since_obstacle: int = -1  # -1 until the first obstacle
	for i in layout.size():
		if CourseLayout.is_obstacle(layout.kind_at(i)):
			if floor_since_obstacle >= 0 and floor_since_obstacle < MIN_SPACING_TILES:
				errors.append("obstacle at segment %d has only %d floor tiles before it, needs %d" % [i, floor_since_obstacle, MIN_SPACING_TILES])
			floor_since_obstacle = 0
		elif floor_since_obstacle >= 0:
			floor_since_obstacle += layout.tiles_at(i)
	return errors


## Check 6: all three obstacle kinds appear and there are enough obstacles to be a challenge.
static func check_variety(layout: CourseLayout) -> Array[String]:
	var errors: Array[String] = []
	var indices: Array[int] = layout.obstacle_indices()
	if indices.size() < MIN_OBSTACLES:
		errors.append("the course has %d obstacles, needs at least %d" % [indices.size(), MIN_OBSTACLES])
	for kind in [CourseLayout.Kind.GAP, CourseLayout.Kind.SPIKES, CourseLayout.Kind.OVERHEAD]:
		if not _kinds_in(layout, indices).has(kind):
			errors.append("the course has no %s obstacle" % CourseLayout.Kind.keys()[kind].to_lower())
	return errors


## Check 7: the last third is tighter and more mixed than the first third.
static func check_ramp(layout: CourseLayout) -> Array[String]:
	var errors: Array[String] = []
	var indices: Array[int] = layout.obstacle_indices()
	var third: int = floori(indices.size() / 3.0)
	if third < 2:
		errors.append("the course has too few obstacles to judge its difficulty ramp")
		return errors
	var first: Array[int] = _take(indices, 0, third)
	var last: Array[int] = _take(indices, indices.size() - third, indices.size())
	var first_spacing: float = _mean_spacing(layout, first)
	var last_spacing: float = _mean_spacing(layout, last)
	if last_spacing >= first_spacing:
		errors.append("the last third (%.1f floor tiles between obstacles) is not tighter than the first third (%.1f)" % [last_spacing, first_spacing])
	if _kinds_in(layout, last).size() < 2:
		errors.append("the last third has fewer than 2 kinds of obstacle")
	return errors


## Items from index `from` up to (not including) `to`, keeping the Array[int] type.
static func _take(indices: Array[int], from: int, to: int) -> Array[int]:
	var taken: Array[int] = []
	for n in range(from, to):
		taken.append(indices[n])
	return taken


## Distinct obstacle kinds among the given segment indices.
static func _kinds_in(layout: CourseLayout, indices: Array[int]) -> Array[int]:
	var kinds: Array[int] = []
	for i in indices:
		var kind: int = layout.kind_at(i)
		if not kinds.has(kind):
			kinds.append(kind)
	return kinds


## Mean floor tiles between consecutive obstacles in the given ordered indices.
static func _mean_spacing(layout: CourseLayout, indices: Array[int]) -> float:
	if indices.size() < 2:
		return 0.0
	var total: int = 0
	for n in range(1, indices.size()):
		total += layout.floor_tiles_between(indices[n - 1], indices[n])
	return float(total) / float(indices.size() - 1)
