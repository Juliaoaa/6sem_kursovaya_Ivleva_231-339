extends Control

func _ready() -> void:
	pass 

func _process(delta: float) -> void:
	pass


func _on_button_pressed():
	get_tree().change_scene_to_file("menu.tscn")


func _on_button_2_pressed() -> void:
	get_tree().change_scene_to_file("res://FruitMergeGame.tscn")


func _on_button_3_pressed() -> void:
	get_tree().change_scene_to_file("res://tower_game.tscn")
