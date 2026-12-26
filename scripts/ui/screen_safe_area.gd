class_name ScreenSafeArea
extends RefCounted
## Where it is safe to draw on this screen, clear of notches, rounded corners and the home bar,
## and how dense the screen is. Reads the device; the maths lives in TouchLayout.
##
## Native builds ask the engine. The web build in a phone browser (the iPhone web app, Chrome on
## Android) asks the page instead, because there the engine reports the whole window as safe and
## assumes 96 dots per inch. The page shell, web/shell.html, provides nullhopSafeInsets().


## The web build in a phone or tablet browser. iPadOS reports itself as a Mac, so a Mac browser
## with a touchscreen counts too.
static func is_mobile_web() -> bool:
	if not OS.has_feature("web"):
		return false
	return OS.has_feature("web_ios") or OS.has_feature("web_android") or (OS.has_feature("web_macos") and DisplayServer.is_touchscreen_available())


## The safe area in window px.
static func safe_area_px() -> Rect2:
	if is_mobile_web():
		return TouchLayout.safe_area_from_insets(Vector2(DisplayServer.window_get_size()), _web_insets(), _web_pixel_ratio())
	return Rect2(DisplayServer.get_display_safe_area())


## The safe area in game units, for a viewport showing `view` game units.
static func safe_area_in_units(view: Vector2) -> Rect2:
	return TouchLayout.safe_area_in_units(safe_area_px(), px_per_unit(view), view)


## Screen px per game unit.
static func px_per_unit(view: Vector2) -> float:
	var window: Vector2 = Vector2(DisplayServer.window_get_size())
	return window.x / view.x if view.x > 0.0 else 1.0


## Screen dots per inch.
static func dpi() -> float:
	if is_mobile_web():
		return TouchLayout.mobile_web_dpi(_web_pixel_ratio())
	return DisplayServer.screen_get_dpi()


static func _web_pixel_ratio() -> float:
	var ratio: Variant = JavaScriptBridge.eval("window.devicePixelRatio || 1", true)
	return float(ratio) if (ratio is float or ratio is int) else 1.0


## The page's safe-area insets as [left, top, right, bottom] in CSS px; empty if it gives none.
static func _web_insets() -> Array:
	var raw: Variant = JavaScriptBridge.eval("typeof nullhopSafeInsets === 'function' ? nullhopSafeInsets() : ''", true)
	if not (raw is String) or (raw as String).is_empty():
		return []
	var parsed: Variant = JSON.parse_string(raw as String)
	return parsed if parsed is Array else []
