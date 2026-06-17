extends RigidBody2D

var is_sliced = false

func set_width(new_width: float):
	var sprite = $Sprite2D
	var coll_shape = $CollisionShape2D
	if coll_shape.shape:
		var new_shape = coll_shape.shape.duplicate()
		new_shape.size.x = new_width
		coll_shape.shape = new_shape

	sprite.region_enabled = true
	var tex_size = sprite.texture.get_size()
	var start_x = (tex_size.x - new_width) / 2.0
	sprite.region_rect = Rect2(start_x, 0, new_width, tex_size.y)
