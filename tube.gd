extends Node2D

signal tube_clicked(tube_node)
var is_locked = false 

func _on_click_button_pressed():

	if is_locked == false:
		tube_clicked.emit(self)

func check_if_solved():
	
	if is_locked:
		return false
		
	var l1 = $Liquids/Liquid1
	var l2 = $Liquids/Liquid2
	var l3 = $Liquids/Liquid3
	var l4 = $Liquids/Liquid4

	if not l1.visible or not l2.visible or not l3.visible or not l4.visible:
		return false 

	if l1.color == l2.color and l2.color == l3.color and l3.color == l4.color:
		is_locked = true 
		print("Колба собрана!")
		var tween = get_tree().create_tween()
		tween.set_trans(Tween.TRANS_SINE)
		var start_y = position.y
		tween.tween_property(self, "position:y", start_y - 40, 0.15) 
		tween.tween_property(self, "position:y", start_y, 0.15)      
		return true 
		
	return false 

func get_top_liquid():
	var all_liquids = [$Liquids/Liquid4, $Liquids/Liquid3, $Liquids/Liquid2, $Liquids/Liquid1]
	
	for liquid in all_liquids:
		if liquid.visible == true:
			return liquid
			
	return null

func get_empty_slot():
	var all_liquids = [$Liquids/Liquid1, $Liquids/Liquid2, $Liquids/Liquid3, $Liquids/Liquid4]
	
	for liquid in all_liquids:
		if liquid.visible == false:
			return liquid
			
	return null
