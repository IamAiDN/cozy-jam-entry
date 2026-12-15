extends CharacterBody2D

@onready var caught_countdown: Timer = $Timers/Caught_Countdown
@onready var caught_decay: Timer = $Timers/Caught_Decay

@export var move_speed: float = 100.0

var left_enemy_detection_cone: bool
var caught: bool

func _physics_process(delta: float) -> void:	
	get_input()
	move_and_slide()

func get_input():
	var input_direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_direction * move_speed
