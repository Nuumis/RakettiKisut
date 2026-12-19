extends AnimatableBody3D
## Platforms that turn slowly round a post, carrying her with them (cat_tree.gd).

var speed := 0.2


func _init() -> void:
	sync_to_physics = false
	add_to_group("carries")


func _physics_process(delta: float) -> void:
	rotate_object_local(Vector3.UP, speed * delta)
