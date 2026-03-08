extends Area3D

signal toggeld(is_on: bool)

@export var on : bool = false:
	set(value):
		on=value
		if is_inside_tree():
			_update_on()

@export var on_color : Color = Color(0,1,0)
@export var off_color : Color = Color(1,0,0)

var can_toggle = true


func _update_on():
	var material : StandardMaterial3D = $MeshInstance3D.material_override
	if material:
		material.albedo_color = on_color if on else off_color
	
	
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_update_on()




func _on_body_entered(_body: Node3D) -> void:
	if can_toggle:
		print("TOGGLE")
		on = not on
		toggeld.emit(on)
		can_toggle = false
		$Timer.start()



func _on_timer_timeout() -> void:
	can_toggle = true
