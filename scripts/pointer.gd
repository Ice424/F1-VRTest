extends RayCast3D

@onready var point_mesh: MeshInstance3D = $point
var intersect: Vector3 = Vector3(0,0,0)

var current_selected : MeshInstance3D = null
var original_next_pass

var select_material : ShaderMaterial
@onready var select_shader = preload("res://outline.gdshader")



# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	
	if is_colliding():
		
		var object = get_collider()
		intersect = get_collision_point()
		point_mesh.global_position = intersect
		point_mesh.show()
		
		var mesh = find_mesh(object)

		if not mesh:
			clear_selection()
		elif mesh != current_selected:
			clear_selection()
			apply_selection(mesh)
			
	else:
		point_mesh.hide()
		clear_selection()
	pass


func find_mesh(node):
	if node is MeshInstance3D:
		return node
	
	for child in node.get_children():
		if child is MeshInstance3D and child.name == "Select":
			return child
	
	return null


func apply_selection(mesh: MeshInstance3D):
	current_selected = mesh
	
	#var mat := mesh.get_active_material(0)
	#if mat == null:
		#return
#
	#original_next_pass = mat.next_pass
#
	#var outline_mat := ShaderMaterial.new()
	#outline_mat.shader = select_shader
#
	#mat.next_pass = outline_mat


func clear_selection():
	if current_selected:
		#var mat := current_selected.get_active_material(0)
		#if mat:
			#mat.next_pass = original_next_pass

		current_selected = null


		
