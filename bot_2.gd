extends "res://bot_busca_bandeira.gd"


@onready var animator = $andandoBot2/AnimationPlayer


func _ready() -> void:
	super._ready()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	animator.play("correndo")
	
