extends Node3D

signal focus_lost
signal focus_gained
signal pose_recentered

@export var maximum_refresh_rate : int = 90

@onready var enviroment : Environment = $WorldEnvironment.environment
@onready var spatial_anchor_manager: OpenXRFbSpatialAnchorManager = $XROrigin3D/OpenXRFbSpatialAnchorManager

var xr_interface : OpenXRInterface
var xr_is_focussed = false

var OpenXRMetaEnvironmentDepthExtension = OpenXRMetaEnvironmentDepthExtensionWrapper


const SPATIAL_ANCHORS_FILE = "user://openxr_fb_spatial_anchors.json"


# Called when the node enters the scene tree for the first time.
func _ready():
	var file := FileAccess.open(SPATIAL_ANCHORS_FILE, FileAccess.WRITE)
	file.store_string("")
	file.close()
	xr_interface = XRServer.find_interface("OpenXR")
	if xr_interface and xr_interface.is_initialized():
		print("OpenXR instantiated successfully.")
		var vp : Viewport = get_viewport()

		# Enable XR on our viewport
		vp.use_xr = true

		# Make sure v-sync is off, v-sync is handled by OpenXR
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

		# Enable VRS
		if RenderingServer.get_rendering_device():
			vp.vrs_mode = Viewport.VRS_XR
		elif int(ProjectSettings.get_setting("xr/openxr/foveation_level")) == 0:
			push_warning("OpenXR: Recommend setting Foveation level to High in Project Settings")

		# Connect the OpenXR events
		xr_interface.session_begun.connect(_on_openxr_session_begun)
		xr_interface.session_visible.connect(_on_openxr_visible_state)
		xr_interface.session_focussed.connect(_on_openxr_focused_state)
		xr_interface.session_stopping.connect(_on_openxr_stopping)
		xr_interface.pose_recentered.connect(_on_openxr_pose_recentered)
		
		xr_interface.set_motion_range(OpenXRInterface.HAND_LEFT, OpenXRInterface.HAND_MOTION_RANGE_CONFORM_TO_CONTROLLER)
		xr_interface.set_motion_range(OpenXRInterface.HAND_RIGHT, OpenXRInterface.HAND_MOTION_RANGE_CONFORM_TO_CONTROLLER)
		
		switch_to_ar()
	else:
		# We couldn't start OpenXR.
		print("OpenXR not instantiated!")
		get_tree().quit()

# Handle OpenXR session ready
func _on_openxr_session_begun() -> void:
	# Get the reported refresh rate
	var current_refresh_rate = xr_interface.get_display_refresh_rate()
	if current_refresh_rate > 0:
		print("OpenXR: Refresh rate reported as ", str(current_refresh_rate))
	else:
		print("OpenXR: No refresh rate given by XR runtime")

	# See if we have a better refresh rate available
	var new_rate = current_refresh_rate
	var available_rates : Array = xr_interface.get_available_display_refresh_rates()
	if available_rates.size() == 0:
		print("OpenXR: Target does not support refresh rate extension")
	elif available_rates.size() == 1:
		# Only one available, so use it
		new_rate = available_rates[0]
	else:
		for rate in available_rates:
			if rate > new_rate and rate <= maximum_refresh_rate:
				new_rate = rate

	# Did we find a better rate?
	if current_refresh_rate != new_rate:
		print("OpenXR: Setting refresh rate to ", str(new_rate))
		xr_interface.set_display_refresh_rate(new_rate)
		current_refresh_rate = new_rate

	# Now match our physics rate
	Engine.physics_ticks_per_second = current_refresh_rate
	
	load_spatial_anchors_from_file()
	
	var environment_depth = Engine.get_singleton("OpenXRMetaEnvironmentDepthExtensionWrapper")
	if environment_depth:
		print("Supports environment depth: ", environment_depth.is_environment_depth_supported())
		print("Supports hand removal: ", environment_depth.is_hand_removal_supported())
		if environment_depth.is_environment_depth_supported():
			environment_depth.start_environment_depth()
			print("Environment depth started: ", environment_depth.is_environment_depth_started())

# Handle OpenXR visible state
func _on_openxr_visible_state() -> void:
	# We always pass this state at startup,
	# but the second time we get this it means our player took off their headset
	if xr_is_focussed:
		print("OpenXR lost focus")

		xr_is_focussed = false

		# pause our game
		get_tree().paused = true

		emit_signal("focus_lost")

# Handle OpenXR focused state
func _on_openxr_focused_state() -> void:
	print("OpenXR gained focus")
	xr_is_focussed = true
	load_spatial_anchors_from_file()
	# unpause our game
	get_tree().paused = false

	emit_signal("focus_gained")

# Handle OpenXR stopping state
func _on_openxr_stopping() -> void:
	# Our session is being stopped.
	print("OpenXR is stopping")

# Handle OpenXR pose recentered signal
func _on_openxr_pose_recentered() -> void:
	# User recentered view, we have to react to this by recentering the view.
	# This is game implementation dependent.
	emit_signal("pose_recentered")

func switch_to_ar() -> bool:
	print("Switch to AR")
	if xr_interface:
		var modes = xr_interface.get_supported_environment_blend_modes()
		print(modes)
		if XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND in modes:
			xr_interface.environment_blend_mode = XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND
		elif XRInterface.XR_ENV_BLEND_MODE_ADDITIVE in modes:
			xr_interface.environment_blend_mode = XRInterface.XR_ENV_BLEND_MODE_ADDITIVE
		else:
			print("NO MODE")
			return false
	else:
		return false
	
	get_viewport().transparent_bg = true
	enviroment.background_mode = Environment.BG_CLEAR_COLOR
	enviroment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	if OpenXRMetaEnvironmentDepthExtension.is_environment_depth_supported():
		print("EVDEPTH")
		OpenXRMetaEnvironmentDepthExtension.start_environment_depth()

	return true

func switch_to_vr() -> bool:
	print("Switch to VR")
	if xr_interface:
		var modes = xr_interface.get_supported_environment_blend_modes()
		if  XRInterface.XR_ENV_BLEND_MODE_OPAQUE in modes:
			xr_interface.environment_blend_mode = XRInterface.XR_ENV_BLEND_MODE_OPAQUE
		else:
			return false
	else:
		return false
	get_viewport().transparent_bg = false
	enviroment.background_mode = Environment.BG_SKY
	enviroment.ambient_light_source = Environment.AMBIENT_SOURCE_BG
	if OpenXRMetaEnvironmentDepthExtension.is_environment_depth_started():
		OpenXRMetaEnvironmentDepthExtension.stop_environment_depth()
	return true


#func _on_detector_toggeld(is_on: bool) -> void:
	#if is_on:
		#if !switch_to_ar():
#
	#else:
		#if !switch_to_vr():
		


func load_spatial_anchors_from_file() -> void:
	var file := FileAccess.open(SPATIAL_ANCHORS_FILE, FileAccess.READ)
	if not file: 
		print("NO FILE")
		return

	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		print("ERROR: Unable to parse ", SPATIAL_ANCHORS_FILE)
		return

	if not json.data is Dictionary:
		print("ERROR: ", SPATIAL_ANCHORS_FILE, " contains invalid data")
		return

	var anchor_data: Dictionary = json.data
	for anchor in anchor_data:
		
		spatial_anchor_manager.load_anchor(anchor, anchor_data[anchor]["data"])
		await spatial_anchor_manager.openxr_fb_spatial_anchor_tracked
		
		var car_anchor: Node3D = spatial_anchor_manager.get_anchor_node(anchor)
		if not car_anchor.is_node_ready():
			await car_anchor.ready
			
		var car_node = car_anchor.get_child(0)
		car_node.position.y = anchor_data[anchor]["y"]
		var s = anchor_data[anchor]["scale"]
		car_node.scale = Vector3(s[0], s[1], s[2])
		var r = anchor_data[anchor]["rotation"]
		car_node.rotation = Vector3(r[0], r[1], r[2])
		
func save_spatial_anchors_to_file() -> void:
	var file := FileAccess.open(SPATIAL_ANCHORS_FILE, FileAccess.WRITE)
	if not file:
		print("ERROR: Unable to open file for writing: ", SPATIAL_ANCHORS_FILE)
		return

	var anchor_data := {}
	for uuid in spatial_anchor_manager.get_anchor_uuids():
		var entity: OpenXRFbSpatialEntity = spatial_anchor_manager.get_spatial_entity(uuid)
		var car_node: Node3D = spatial_anchor_manager.get_anchor_node(uuid).get_child(0)
		anchor_data[uuid] = {"data":entity.custom_data,
							"y":car_node.position.y,
							"scale": [car_node.scale.x, car_node.scale.y, car_node.scale.z],
							"rotation": [car_node.rotation.x, car_node.rotation.y, car_node.rotation.z]}
		
	
	print(JSON.stringify(anchor_data))
	file.store_string(JSON.stringify(anchor_data))
	file.close()





func _on_spatial_anchor_untracked(_anchor_node: XRAnchor3D, _spatial_entity: OpenXRFbSpatialEntity) -> void:
	save_spatial_anchors_to_file()


func _on_xr_origin_3d_save_anchors() -> void:
	save_spatial_anchors_to_file()


func _openxr_fb_spatial_anchor_tracked(anchor_node: Object, spatial_entity: Object, is_new: bool) -> void:
	pass # Replace with function body.
