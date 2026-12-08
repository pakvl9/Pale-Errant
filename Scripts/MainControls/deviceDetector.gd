extends Node

static var is_mobile: bool = false


func _ready() -> void:
	is_mobile = _detect_mobile()


func _detect_mobile() -> bool:
	if OS.has_feature("android") or OS.has_feature("ios"):
		return true
	if OS.has_feature("web"):
		var user_agent = JavaScriptBridge.eval("navigator.userAgent")
		return "Mobi" in user_agent
	return DisplayServer.is_touchscreen_available()
