extends Control

func _on_level_1_pressed():
	Global.current_level = 1
	get_tree().change_scene_to_file("res://magic_sort_game.tscn")

func _on_level_2_pressed():
	Global.current_level = 2
	get_tree().change_scene_to_file("res://magic_sort_game.tscn")

func _on_level_3_pressed():
	Global.current_level = 3
	get_tree().change_scene_to_file("res://magic_sort_game.tscn")


func _on_restart_button_pressed() -> void:
	get_tree().change_scene_to_file("res://main_menu.tscn")
