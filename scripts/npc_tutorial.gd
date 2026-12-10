extends CharacterBody3D

@export var gravidade: float = 9.8

@onready var animator: AnimationPlayer = get_node_or_null("andando/AnimationPlayer") as AnimationPlayer

func _ready() -> void:
	call_deferred("_aplicar_pose_inicial")

func _aplicar_pose_inicial() -> void:
	await get_tree().process_frame
	if is_instance_valid(animator) and animator.has_animation("Andar"):
		animator.play("Andar")
		animator.pause()

func _physics_process(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if not is_on_floor():
		velocity.y -= gravidade * delta
	else:
		velocity.y = 0.0
	move_and_slide()
