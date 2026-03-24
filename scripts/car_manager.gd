extends XROrigin3D

@onready var LeftCont = $"LeftCont/RayCast3D"
@onready var RightCont = $"RightCont/RayCast3D"
@onready var label = $"LeftCont/Label3D"
@onready var anchor_manger =  $"OpenXRFbSpatialAnchorManager"

@export var car_scene: PackedScene

signal save_anchors
signal selected_mesh(mesh_id:int)

var car: Node3D
var placement_stage = 0
var grip_pressed = false#
var lx_rx: Vector2 = Vector2(0,0)
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	anchor_manger.scene = car_scene


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	
	if placement_stage == 1:
		if not car:
			connect_car()
		else:
			if grip_pressed:
				car.global_position.y = RightCont.global_position.y 
			
			car.scale += Vector3.ONE * (0.1 * lx_rx.y)
			car.global_position.y += 0.1 * lx_rx.x
	if placement_stage == 2:
		if not car:
			connect_car()
		else:
			car.global_rotation.y += lx_rx.y * 0.1
			car.global_rotation.y += lx_rx.x * 0.1


func _on_right_cont_button_pressed(name: String) -> void:
	if placement_stage == 0  and name == "trigger_click":
		place_anchor(RightCont)
	elif not _progress_stage(name) and name == "trigger_click":
		if RightCont.current_selected:
			selected_mesh.emit(RightCont.current_selected.get_instance_id())

func _on_left_cont_button_pressed(name: String) -> void:
	if placement_stage == 0  and name == "trigger_click":
		place_anchor(LeftCont)
	elif not _progress_stage(name) and name == "trigger_click":
		if LeftCont.current_selected:
			selected_mesh.emit(LeftCont.current_selected.get_instance_id())
		
func _progress_stage(name):
	if placement_stage == 1 and name == "trigger_click":
		placement_stage = 2
		label.text = "Use joysticks to adjust rotation"
		return true
	elif placement_stage == 2 and name == "trigger_click":
		placement_stage = 3
		label.text = ""
		save_anchors.emit()
		connect_car()
		$LeftCont.hide()
		$RightCont.hide()
		$RightHand.hide()
		$LeftHand.hide()
		return true
	else:
		return false
		
func place_anchor(ray):
	if placement_stage != 0:
		return
		
	if ray.is_colliding():
		var transfrom = ray.point_mesh.global_transform
		transfrom.basis = Basis.IDENTITY
		_create_car(transfrom)
		placement_stage = 2
		label.text = "Use joysticks to adjust rotation"
		
		

func _create_car(car_transform: Transform3D):
	anchor_manger.create_anchor(car_transform, {})
	print("anchor_created")
	
func _get_car():
	for child in get_children():
		if child is XRAnchor3D:
			car = child.get_child(0)
			
func connect_car():
	if car:
		selected_mesh.connect(car.something_selected)
	else:
		_get_car()

func _on_right_cont_input_vector_2_changed(name: String, value: Vector2) -> void:
	if name == "primary":
		lx_rx.y = value.x

func _on_left_cont_input_vector_2_changed(name: String, value: Vector2) -> void:
	if name == "primary" and placement_stage == 1:
		lx_rx.x = value.x

func _on_right_cont_input_float_changed(name: String, value: float) -> void:
	if name == "grip" and value > 0.5:
		grip_pressed = true
	elif name == "grip" and value < 0.5:
		grip_pressed = false
		
