extends Node

var settings: Dictionary = {}
var _muted_by_focus: bool = false
var _was_muted: bool = false

func _ready() -> void:
	settings = SharedSettings.load_settings()
	SharedSettings.apply_settings(settings, get_window())

func save_settings(next_settings: Dictionary) -> Error:
	settings = SharedSettings.get_default_settings().merged(next_settings, true)
	var result: Error = SharedSettings.save_settings(settings)
	SharedSettings.apply_settings(settings, get_window())
	return result

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if bool(settings.get("mute_when_unfocused", false)) and not _muted_by_focus:
			_muted_by_focus = true
			_was_muted = AudioServer.is_bus_mute(0)
			AudioServer.set_bus_mute(0, true)
		if bool(settings.get("pause_when_unfocused", true)) and not get_tree().paused:
			var pause_menu: Node = get_tree().current_scene.get_node_or_null("PauseMenu")
			if pause_menu != null and pause_menu.has_method("_show"):
				pause_menu.call("_show")
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and _muted_by_focus:
		_muted_by_focus = false
		AudioServer.set_bus_mute(0, _was_muted)
