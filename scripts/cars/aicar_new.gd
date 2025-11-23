extends CharacterBody3D
#https://www.reddit.com/r/godot/comments/1e2u1c1/how_to_make_a_car_ai_in_3d_in_godot_4/
#https://www.gdquest.com/tutorial/godot/design-patterns/finite-state-machine/
#https://www.reddit.com/r/godot/comments/10994v9/top_down_racing_game_progress/
@export var path_node: Path3D
@export var base_speed: float = 12.0
@export var max_speed: float = 18.0
@export var steering_speed: float = 2.5
@export var obstacle_detection_distance: float = 8.0
@export var lane_offset_range: float = 2.5

enum AIState { FOLLOWING_TRACK, OVERTAKING_LEFT, OVERTAKING_RIGHT, AVOIDING_COLLISION, RETURNING_TO_LINE }

var steering_agent: GSAISteeringAgent
var follow_path_behavior: GSAIFollowPath
var gsai_path: GSAIPath
var target_acceleration: GSAITargetAcceleration
var path_points: Array = []
var current_path_index: int = 0
var target_position: Vector3
var lane_offset: float = 0.0
var preferred_lane: float = 0.0
var can_move: bool = false
var target_speed: float = 12.0
var cornering_slowdown: float = 1.0
var current_state: AIState = AIState.FOLLOWING_TRACK
var state_timer: float = 0.0
var overtake_target = null

func _ready():
	steering_agent = GSAISteeringAgent.new()
	steering_agent.linear_speed_max = max_speed
	steering_agent.linear_acceleration_max = 15.0
	steering_agent.angular_speed_max = 2.0
	steering_agent.angular_acceleration_max = 5.0
	steering_agent.bounding_radius = 1.5
	target_acceleration = GSAITargetAcceleration.new()
	
	if not path_node: path_node = get_node_or_null("../Path3D") if get_node_or_null("../Path3D") else (get_tree().get_nodes_in_group("race_path")[0] if get_tree().get_nodes_in_group("race_path").size() > 0 else null)
	if not path_node: 
		push_error("Path3D not assigned")
		return
	
	for i in range(path_node.curve.get_point_count()): path_points.append(path_node.to_global(path_node.curve.get_point_position(i)))
	if path_points.is_empty(): 
		push_error("No path points generated!")
		return
	
	var positions: PackedVector3Array = []
	for point in path_points: positions.append(point)
	gsai_path = GSAIPath.new(positions, true)
	follow_path_behavior = GSAIFollowPath.new(steering_agent, gsai_path)
	follow_path_behavior.path_offset = 0.0
	follow_path_behavior.prediction_time = 0.3
	follow_path_behavior.is_arrive_enabled = false
	follow_path_behavior.deceleration_radius = 8.0
	
	var ai_cars = get_tree().get_nodes_in_group("ai_cars")
	var my_index = ai_cars.find(self)
	preferred_lane = ([-2.0, 0.0, 2.0][my_index % 3] if my_index >= 0 else randf_range(-lane_offset_range, lane_offset_range))
	base_speed = randf_range(22.0, 46.0)
	lane_offset = preferred_lane
	target_position = path_points[current_path_index]
	add_to_group("ai_cars")
	
	if get_node_or_null("/root/CityBuildings"): await get_tree().create_timer(4.0).timeout
	can_move = true

func _physics_process(delta):
	if path_points.is_empty() or not can_move: velocity.y = -9.8 * delta if not is_on_floor() else -0.5; move_and_slide(); return
	
	velocity.y = -9.8 * delta if not is_on_floor() else -0.5
	state_timer += delta
	
	steering_agent.position = global_position
	steering_agent.orientation = rotation.y
	steering_agent.linear_velocity = velocity
	steering_agent.angular_velocity = 0.0
	
	match current_state:
		AIState.FOLLOWING_TRACK: _state_following(delta)
		AIState.OVERTAKING_LEFT: _state_overtake_left(delta)
		AIState.OVERTAKING_RIGHT: _state_overtake_right(delta)
		AIState.AVOIDING_COLLISION: _state_avoiding(delta)
		AIState.RETURNING_TO_LINE: _state_returning(delta)
	
	var target_point = target_position + (global_transform.basis.x * lane_offset)
	var direction = (target_point - global_position).normalized()
	direction.y = 0
	var forward = global_transform.basis.z
	forward.y = 0
	var angle_to_target = forward.normalized().signed_angle_to(direction.normalized(), Vector3.UP)
	rotation.y += clamp(angle_to_target, -steering_speed * delta, steering_speed * delta)
	var horizontal_velocity = global_transform.basis.z * base_speed * cornering_slowdown
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z
	move_and_slide()
	
	if global_position.distance_to(target_position) < 3.0: current_path_index = (current_path_index + 1) % path_points.size(); target_position = path_points[current_path_index]

func _state_following(delta):
	var lookahead_index = (current_path_index + 3) % path_points.size()
	var angle = abs((path_points[current_path_index] - global_position).normalized().angle_to((path_points[lookahead_index] - global_position).normalized()))
	cornering_slowdown = 0.7 if angle > 0.8 else (0.85 if angle > 0.4 else 1.0)
	var obstacle = _detect_obstacle()
	if obstacle: _start_overtake(obstacle)
	else:
		if abs(lane_offset - preferred_lane) > 0.1: lane_offset = move_toward(lane_offset, preferred_lane, 3.0 * delta)
		var player = get_tree().get_first_node_in_group("player")
		if player and is_instance_valid(player):
			var dist = global_position.distance_to(player.global_position)
			if dist > 50.0: base_speed = min(base_speed + 0.2, max_speed)
			elif dist > 80.0: base_speed = max(base_speed - 0.15, 10.0)
		target_speed = base_speed * cornering_slowdown
		if base_speed < target_speed: base_speed = min(base_speed + 10.0 * delta, target_speed)

func _state_overtake_left(delta):
	lane_offset = move_toward(lane_offset, -lane_offset_range, 6.0 * delta)
	base_speed = min(base_speed + 3.0 * delta, max_speed)
	if (overtake_target and is_instance_valid(overtake_target) and -((overtake_target.global_position - global_position).dot(global_transform.basis.z)) > 6.0) or state_timer > 4.0: _change_state(AIState.RETURNING_TO_LINE)
	elif not _is_clear(-1): _change_state(AIState.AVOIDING_COLLISION)

func _state_overtake_right(delta):
	lane_offset = move_toward(lane_offset, lane_offset_range, 6.0 * delta)
	base_speed = min(base_speed + 3.0 * delta, max_speed)
	if (overtake_target and is_instance_valid(overtake_target) and -((overtake_target.global_position - global_position).dot(global_transform.basis.z)) > 6.0) or state_timer > 4.0: _change_state(AIState.RETURNING_TO_LINE)
	elif not _is_clear(1): _change_state(AIState.AVOIDING_COLLISION)

func _state_avoiding(delta):
	base_speed = max(base_speed - 30.0 * delta, 5.0)
	var left = _is_clear(-1)
	var right = _is_clear(1)
	if left and right: lane_offset = move_toward(lane_offset, (lane_offset_range if abs(lane_offset + lane_offset_range) < abs(lane_offset - lane_offset_range) else -lane_offset_range), 15.0 * delta)
	elif left: lane_offset = move_toward(lane_offset, -lane_offset_range, 15.0 * delta)
	elif right: lane_offset = move_toward(lane_offset, lane_offset_range, 15.0 * delta)
	if not _detect_obstacle() or state_timer > 3.0: _change_state(AIState.RETURNING_TO_LINE)

func _state_returning(delta):
	lane_offset = move_toward(lane_offset, preferred_lane, 6.0 * delta)
	var lookahead_index = (current_path_index + 3) % path_points.size()
	var angle = abs((path_points[current_path_index] - global_position).normalized().angle_to((path_points[lookahead_index] - global_position).normalized()))
	cornering_slowdown = 0.7 if angle > 0.8 else (0.85 if angle > 0.4 else 1.0)
	target_speed = base_speed * cornering_slowdown
	if base_speed < target_speed: base_speed = min(base_speed + 12.0 * delta, target_speed)
	if abs(lane_offset - preferred_lane) < 0.3: overtake_target = null; _change_state(AIState.FOLLOWING_TRACK)
	var obstacle = _detect_obstacle()
	if obstacle and state_timer > 0.5: _start_overtake(obstacle)

func _change_state(new_state: AIState): if current_state != new_state: current_state = new_state; state_timer = 0.0

func _start_overtake(obstacle):
	overtake_target = obstacle
	var left = _is_clear(-1)
	var right = _is_clear(1)
	if left and right: _change_state(AIState.OVERTAKING_RIGHT if lane_offset < 0 else AIState.OVERTAKING_LEFT)
	elif left: _change_state(AIState.OVERTAKING_LEFT)
	elif right: _change_state(AIState.OVERTAKING_RIGHT)
	else: _change_state(AIState.AVOIDING_COLLISION)

func _detect_obstacle():
	var from_pos = global_position + Vector3(0, 0.5, 0)
	var query := PhysicsRayQueryParameters3D.new()
	query.from = from_pos
	query.to = from_pos + (global_transform.basis.z * obstacle_detection_distance)
	query.exclude = [self]
	var result = get_world_3d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		var collider = result.get("collider", null)
		if collider and (collider.is_in_group("ai_cars") or collider is VehicleBody3D): return collider
	return null

func _is_clear(dir: int) -> bool:
	var offset = dir * lane_offset_range * 0.8
	var from_pos = global_position + global_transform.basis.x * offset + Vector3(0, 0.5, 0)
	var query := PhysicsRayQueryParameters3D.new()
	query.from = from_pos
	query.to = from_pos + (global_transform.basis.z * obstacle_detection_distance * 1.5)
	query.exclude = [self]
	var result = get_world_3d().direct_space_state.intersect_ray(query)
	return result.is_empty() or from_pos.distance_to(result.get("position", from_pos)) > obstacle_detection_distance * 0.8
