extends Node3D

@onready var anim = $AnimationPlayer
const controller_names = ["LeftCont", "RightCont", "LeftHand", "RightHand"]
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func something_selected(mesh_id:int):
	print("Something Selected")
	if mesh_id == $StaticBody3D/Select.get_instance_id():
		do_anim()


func _on_area_3d_body_entered(body: Node3D) -> void:
	print(body.name)
	if body.name in controller_names:
		do_anim()
		
		
func do_anim():
	print("Start Anim")
	anim.play("PlayFadeOut")
	$StaticBody3D/CollisionShape3D.disabled = true
	$StaticBody3D/Area3D/CollisionShape3D.disabled = true
	anim.queue("Action")
	anim.queue("PlayFadeIn")
