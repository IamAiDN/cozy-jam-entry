extends CharacterBody2D

@onready var caught_countdown: Timer = $Timers/Caught_Countdown
@onready var caught_decay: Timer = $Timers/Caught_Decay
@onready var caught_label: Label = $HUD/Cauhgt_Label

@export var move_speed: float = 100.0

var left_enemy_detection_cone: bool
var caught: bool
var grabbed_this_frame: bool = false

func _ready() -> void:
	for enemy in get_tree().get_nodes_in_group("Enemy"):
		enemy.player_caught.connect(_on_enemy_player_caught)

func _physics_process(delta: float) -> void:
	get_input()
	move_and_slide()
	
	if Input.is_action_just_pressed("restart_level"):
		Game.restart_level()
	
	if !caught and grabbed_this_frame == true:
		caught = true
		caught_countdown.start()
	 
	if caught:
		if grabbed_this_frame == true:
			caught_countdown.paused = false
			caught_decay.stop()
		else:
			caught_countdown.paused = true
			if caught_decay.is_stopped():
				caught_decay.start()
	
	grabbed_this_frame = false
	caught_label.visible = caught

func get_input():
	var input_direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_direction * move_speed

func _on_enemy_player_caught():
	grabbed_this_frame = true

func _on_caught_countdown_timeout() -> void:
	Game.restart_level()

func _on_caught_decay_timeout() -> void:
	caught = false
	caught_countdown.stop()
	caught_countdown.paused = false
	caught_decay.stop()
