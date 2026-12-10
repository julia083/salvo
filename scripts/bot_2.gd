extends "res://scripts/bot_busca_bandeira.gd"

var animator: AnimationPlayer

func _ready() -> void:
	animator = find_child("AnimationPlayer", true, false) as AnimationPlayer
	super._ready()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not is_instance_valid(animator):
		return
	var nome_animacao := ""
	if is_instance_valid(bandeira_carregada):
		nome_animacao = "Carregar Bandeira"
	elif Vector2(velocity.x, velocity.z).length() > 0.1:
		nome_animacao = "Andar"
	if nome_animacao == "":
		if animator.is_playing():
			animator.stop()
	elif animator.current_animation != nome_animacao or not animator.is_playing():
		animator.play(nome_animacao)
