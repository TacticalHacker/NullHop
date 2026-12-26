class_name TouchLayout
extends RefCounted
## Where the four touch buttons sit, how big they are, and when they show.
##
## Pure maths with no scene-tree dependency. Sizes are chosen in millimetres and converted to game
## units with the screen density, so the buttons feel the same on any phone.
## Rules: specs/002-touch-controls/spec.md and plan.md.

## The input actions the buttons drive (see specs/001-player-movement-obstacles/contracts/input-actions.md).
const LEFT: StringName = &"move_left"
const RIGHT: StringName = &"move_right"
const JUMP: StringName = &"jump"
const DUCK: StringName = &"duck"

## Comfortable button size, in mm.
const BUTTON_MM: float = 13.0
## Never smaller than this, in mm (FR-010).
const MIN_BUTTON_MM: float = 9.0
## Space between neighbouring buttons, in mm.
const GAP_MM: float = 2.0
## Space between a button and the edge of the safe area, in mm.
const MARGIN_MM: float = 4.0
## Buttons may fill at most this share of the screen height, unless that would break the minimum.
const MAX_HEIGHT_SHARE: float = 0.3
## Used when the device reports no density.
const FALLBACK_DPI: float = 160.0
## On phone and tablet browsers one CSS pixel is about 1/160 inch (an iPhone is about 163). The web
## build otherwise assumes 96 per inch, which on an iPhone would draw 13 mm buttons about 8 mm wide.
const MOBILE_WEB_CSS_PX_PER_INCH: float = 160.0


## The drawn button squares, keyed by action, inside the safe area (game units).
## Left and right sit in the bottom-left corner; duck and jump in the bottom-right, jump outermost.
static func button_rects(safe: Rect2, units_per_mm: float) -> Dictionary:
	var size: float = maxf(MIN_BUTTON_MM * units_per_mm, minf(BUTTON_MM * units_per_mm, safe.size.y * MAX_HEIGHT_SHARE))
	var gap: float = GAP_MM * units_per_mm
	var margin: float = MARGIN_MM * units_per_mm
	var top: float = safe.end.y - margin - size
	var left_x: float = safe.position.x + margin
	var jump_x: float = safe.end.x - margin - size
	var square := Vector2(size, size)
	return {
		LEFT: Rect2(Vector2(left_x, top), square),
		RIGHT: Rect2(Vector2(left_x + size + gap, top), square),
		DUCK: Rect2(Vector2(jump_x - size - gap, top), square),
		JUMP: Rect2(Vector2(jump_x, top), square),
	}


## The touchable areas: each drawn square grown by half the gap, so a thumb sliding between two
## neighbours never crosses a dead zone, while a touch away from the buttons still does nothing.
static func hit_rects(rects: Dictionary, units_per_mm: float) -> Dictionary:
	var grow: float = GAP_MM * units_per_mm * 0.5
	var hits: Dictionary = {}
	for action in rects:
		hits[action] = (rects[action] as Rect2).grow(grow)
	return hits


## Game units per millimetre, from the screen density and how many screen px one game unit covers.
static func units_per_mm(dpi: float, px_per_unit: float) -> float:
	var safe_dpi: float = dpi if dpi > 0.0 else FALLBACK_DPI
	var safe_scale: float = px_per_unit if px_per_unit > 0.0 else 1.0
	return (safe_dpi / 25.4) / safe_scale


## The screen density of a phone or tablet browser, from its device pixel ratio (screen px per CSS px).
static func mobile_web_dpi(pixel_ratio: float) -> float:
	var ratio: float = pixel_ratio if pixel_ratio > 0.0 else 1.0
	return ratio * MOBILE_WEB_CSS_PX_PER_INCH


## The safe area in window px, from a browser's safe-area insets (left, top, right, bottom, in CSS px)
## and the device pixel ratio. Used on the web, where the engine reports the whole window as safe.
static func safe_area_from_insets(window_px: Vector2, insets_css: Array, pixel_ratio: float) -> Rect2:
	var whole := Rect2(Vector2.ZERO, window_px)
	if insets_css.size() != 4 or pixel_ratio <= 0.0:
		return whole
	var edge: Array[float] = []
	for value in insets_css:
		edge.append(maxf(0.0, float(value)) * pixel_ratio if (value is float or value is int) else 0.0)
	var area := Rect2(edge[0], edge[1], window_px.x - edge[0] - edge[2], window_px.y - edge[1] - edge[3])
	return area if area.size.x > 0.0 and area.size.y > 0.0 else whole


## Converts the device's safe area (screen px) to game units, clipped to the visible area.
## Falls back to the whole visible area when the device reports nothing useful.
static func safe_area_in_units(safe_px: Rect2, px_per_unit: float, view: Vector2) -> Rect2:
	var whole := Rect2(Vector2.ZERO, view)
	if px_per_unit <= 0.0 or safe_px.get_area() <= 0.0:
		return whole
	var converted := Rect2(safe_px.position / px_per_unit, safe_px.size / px_per_unit)
	var clipped: Rect2 = converted.intersection(whole)
	return clipped if clipped.get_area() > 0.0 else whole


## Buttons show on touch devices and mobile builds, or whenever the testing option forces them on.
static func should_show(has_touchscreen: bool, is_mobile: bool, forced: bool) -> bool:
	return has_touchscreen or is_mobile or forced
