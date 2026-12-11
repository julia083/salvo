extends "res://scripts/bot_busca_bandeira.gd"

var animator: AnimationPlayer

func _ready() -> void:
	animator = find_child("AnimationPlayer", true, false) as AnimationPlayer
	super._ready()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not is_instance_valid(animator):
		return
	_atualizar_animacao_personagem(animator)
