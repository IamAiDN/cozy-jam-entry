extends CharacterBody2D

enum State {
	PATROL,
	SUS,
	CHASE,
	SEARCH
}

signal player_caught

@onready var player: CharacterBody2D = get_tree().get_first_node_in_group("Player")
@onready var sprite: Sprite2D = $Sprite2D
@onready var detection_zones: Node2D = $Detecion_Zones
@onready var vision_ray: RayCast2D = $VisionRay
@onready var sus_indicator: Polygon2D = $Detecion_Zones/Player_Detection_Cone/Sus_Indicator
@onready var nav_agent: NavigationAgent2D = $NavAgent

@export_category("Patrol Settings")
@export var patrol_nodes: Array[Marker2D]
@export var speed: float = 50.0
@export var arrival_distance: float = 5.0
@export var patrol_pause_duration: float = 5.0
@export var turn_speed: float = 5.0

@export_category("Suspsicion Settings")
@export var sus_walk_speed: float = 25.0
@export var sus_increment_percent: float = 0.1
@export var sus_decrement_percent: float = 0.2

@export_category("Chase Settings")
@export var chase_speed: float = 75.0
@export var lose_sight_memory: float = 2.0

@export_category("Search Settings")
@export var search_time: float = 3.0

var current_state = State.PATROL

var current_index: int = 0
var direction_step: int = 1
var pause_remaining: float = 0.0
var player_in_detection_range: bool = false
var last_direction_facing: Vector2 = Vector2.RIGHT

var sus_percent: float = 0.0

var search_remaining: float = 0.0
var player_last_known_pos: Vector2
var search_target: Vector2
var chase_memory_remaining: float = 0.0

func _ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	if is_instance_valid(player):
		vision_ray.target_position = vision_ray.to_local(player.global_position)
		vision_ray.force_raycast_update()
		
	if can_see_player():
		player_last_known_pos = player.global_position
		
	if current_state == State.PATROL and can_see_player():
		current_state = State.SUS
	elif current_state == State.SUS and !can_see_player():
		search_remaining = search_time
		search_target = player_last_known_pos
		current_state = State.SEARCH
	elif current_state == State.SEARCH and can_see_player():
		current_state = State.CHASE
		
	match current_state:
		State.PATROL:
			patrol(delta)
		State.SUS:
			sus()
		State.CHASE:
			chase_player(delta)
		State.SEARCH:
			search(delta)
		
	var aim: Vector2 = Vector2.ZERO
	
	if current_state == State.SUS and is_instance_valid(player):
		aim = global_position.direction_to(player.global_position)
	elif velocity.length_squared() > 0.0001:
		aim = velocity.normalized()
		
	if aim.length_squared() > 0.0:
		last_direction_facing = aim
	
	detection_zones.rotation = lerp_angle(detection_zones.rotation, last_direction_facing.angle(), clampf(turn_speed * delta, 0.0, 1.0))
		
	if velocity.x != 0.0:
		var facing_left: bool = velocity.x < 0.0
		sprite.flip_h = facing_left
	
	if current_state != State.CHASE:
		if can_see_player():
			sus_percent = clampf(sus_percent + sus_increment_percent * delta, 0.0, 1.0)
		else:
			sus_percent = clampf(sus_percent - sus_decrement_percent * delta, 0.0, 1.0)
	
	if sus_percent >= 1.0:
		current_state = State.CHASE
		sus_percent = 0.0
	
	move_and_slide()

func _on_player_detection_cone_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		player_in_detection_range = true
	
func _on_player_detection_cone_body_exited(body: Node2D) -> void:
	if body.is_in_group("Player"):
		player_in_detection_range = false

func patrol(delta):
	sus_indicator.color = Color('ffff5e36')
	
	if pause_remaining > 0.0:
		pause_remaining -= delta
		velocity = Vector2.ZERO
		return

	if patrol_nodes.size() < 2:
		velocity = Vector2.ZERO
		return
	
	var target: Vector2 = patrol_nodes[current_index].global_position
	var move_direction: Vector2 = global_position.direction_to(target)
	
	velocity = move_direction * speed
	
	if global_position.distance_to(target) <= arrival_distance:
		if current_index == patrol_nodes.size() - 1 and direction_step == 1:
			direction_step = -1
			pause_remaining = patrol_pause_duration
		elif current_index == 0 and direction_step == -1:
			direction_step = 1
			pause_remaining = patrol_pause_duration

		current_index = clampi(current_index + direction_step, 0, patrol_nodes.size() - 1)

func sus():
	nav_agent.target_position = player_last_known_pos
	var next_path_pos = nav_agent.get_next_path_position()
	
	if nav_agent.is_navigation_finished():
		velocity = Vector2.ZERO
	else:
		velocity = global_position.direction_to(next_path_pos) * sus_walk_speed
	
	var start_color: Color = Color('ffff5e36')
	var end_color: Color = Color('ff000090')
	
	sus_indicator.color = start_color.lerp(end_color, sus_percent)
	
func chase_player(delta):
	sus_indicator.color = Color('ff000090')
	
	if not is_instance_valid(player):
		velocity = Vector2.ZERO
		return
		
	if can_see_player():
		chase_memory_remaining = lose_sight_memory
	else: 
		chase_memory_remaining -= delta
		if chase_memory_remaining <= 0.0:
			search_target = player_last_known_pos + Vector2(randf_range(-40.0, 40.0), randf_range(-40.0, 40.0))
			search_remaining = search_time
			velocity = Vector2.ZERO
			current_state = State.SEARCH
			return

	nav_agent.target_position = player_last_known_pos
	var next_nav_agent_pos: Vector2 = nav_agent.get_next_path_position()
	
	if nav_agent.is_navigation_finished():
		velocity = Vector2.ZERO
	else:
		velocity = global_position.direction_to(next_nav_agent_pos) * chase_speed
	
	if global_position.distance_to(player.global_position) < 20.0:
		player_caught.emit()
	
func search(delta):
	sus_indicator.color = Color('ffff5e36')
	
	search_remaining -= delta
	
	if search_remaining <= 0.0:
		current_state = State.PATROL
		velocity = Vector2.ZERO
		return

	if global_position.distance_to(search_target) <= arrival_distance:
		if search_remaining > 0.0:
			search_target = player_last_known_pos + Vector2(randf_range(-40.0, 40.0), randf_range(-40.0, 40.0))
		else:
			velocity = Vector2.ZERO
			return

	nav_agent.target_position = search_target
	var next_search_pos: Vector2 = nav_agent.get_next_path_position()
	velocity = global_position.direction_to(next_search_pos) * speed

func can_see_player() -> bool: 
	if not is_instance_valid(player):
		return false
	
	return player_in_detection_range and not vision_ray.is_colliding()
