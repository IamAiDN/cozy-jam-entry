extends Node

func restart_level() -> void:
	get_tree().reload_current_scene()
	
func change_level(path: String) -> void:
	get_tree().change_scene_to_file(path)
