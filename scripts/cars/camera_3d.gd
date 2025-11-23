extends Camera3D

@export var target: VehicleBody3D
@export var camera_height: float = 18.0
@export var camera_distance: float = 12.0
@export var camera_angle: float = 60.0
@export var position_smoothing: float = 3.5 
@export var rotation_smoothing: float = 2.5  # Slower rotation
@export var look_ahead_distance: float = 5.0
@export var vertical_smoothing: float = 20.0  # Extra smoothing

var target_offset: Vector3 = Vector3.ZERO
var smoothed_target_pos: Vector3 = Vector3.ZERO

func _ready():
	projection = PROJECTION_PERSPECTIVE
	fov = 60.0

func _process(delta: float) -> void:
	if not target:
		return
	
	var target_pos = target.global_position
	
	# Initialize smoothPos
	if smoothed_target_pos == Vector3.ZERO:
		smoothed_target_pos = target_pos
	
	#SmoothVert movement 
	smoothed_target_pos.x = lerp(smoothed_target_pos.x, target_pos.x, delta * position_smoothing)
	smoothed_target_pos.y = lerp(smoothed_target_pos.y, target_pos.y, delta * vertical_smoothing)
	smoothed_target_pos.z = lerp(smoothed_target_pos.z, target_pos.z, delta * position_smoothing)
	
	var target_forward = -target.global_transform.basis.z.normalized()
	
	var look_ahead_offset = target_forward * look_ahead_distance
	var focus_point = smoothed_target_pos + look_ahead_offset + Vector3(0, 1.0, 0)
	
	var angle_rad = deg_to_rad(camera_angle)
	var camera_back = target_forward * camera_distance * cos(angle_rad)
	var camera_up_offset = Vector3(0, camera_height, 0)
	
	var desired_position = focus_point - camera_back + camera_up_offset
	
	global_position = global_position.lerp(desired_position, delta * position_smoothing)
	
	var current_look = -global_transform.basis.z
	var desired_look = (focus_point - global_position).normalized()
	var smooth_look = current_look.lerp(desired_look, delta * rotation_smoothing).normalized()
	
	look_at(global_position + smooth_look * 10.0, Vector3.UP)
