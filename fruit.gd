extends RigidBody2D

class_name Fruit 

var level: int = 0 
var is_merging: bool = false 

var textures: Array[Texture2D] = [
	preload("res://1.png"), preload("res://2.png"), preload("res://3.png"), 
	preload("res://4.png"), preload("res://5.png"), preload("res://6.png"),
	preload("res://7.png"), preload("res://8.png"), preload("res://9.png"),
	preload("res://10.png"), preload("res://11.png")  
]

var scales: Array[Vector2] = [
	Vector2(0.6, 0.6), Vector2(0.6, 0.6), Vector2(0.7, 0.7),
	Vector2(0.6, 0.6), Vector2(0.6, 0.6), Vector2(0.6, 0.6),
	Vector2(0.5, 0.5), Vector2(0.45, 0.45), Vector2(0.4, 0.4),
	Vector2(0.4, 0.4), Vector2(0.45, 0.45)
]

var radii: Array[float] = [
	23.0, 28.0, 38.0, 45.0, 55.0, 
	65.0, 75.0, 85.0, 95.0, 105.0, 115.0  
]

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 5
	body_entered.connect(_on_body_entered)
	
	input_pickable = true
	input_event.connect(_on_input_event)
	
	_update_appearance()

func set_fruit_level(new_level: int) -> void:
	level = new_level
	if is_inside_tree():
		_update_appearance()

func _update_appearance() -> void:
	if level >= textures.size(): return
		
	$Sprite2D.texture = textures[level]
	$Sprite2D.scale = scales[level]
	
	var new_shape = CircleShape2D.new()
	new_shape.radius = radii[level]
	$CollisionShape2D.set_deferred("shape", new_shape)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var main_scene = get_parent()
		if main_scene.get("is_upgrade_mode") == true:
			main_scene.upgrade_specific_fruit(self)

func _on_body_entered(body: Node) -> void:
	if is_merging: return 
	if body is Fruit:
		if body.level == self.level and self.level < textures.size() - 1:
			if self.get_instance_id() > body.get_instance_id():
				self.is_merging = true
				body.is_merging = true 
				var spawn_pos = (self.global_position + body.global_position) / 2.0
				get_parent().call_deferred("spawn_merged_fruit", self.level + 1, spawn_pos)
				self.queue_free()
				body.queue_free()
