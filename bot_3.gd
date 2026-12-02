extends CharacterBody3D

@export var velocidade: float = 5.0
@export var gravidade: float = 9.8
@export var distancia_resgate: float = 1.4
@export var limite_x: float = 10.5

@onready var animator: AnimationPlayer = $andandoBot3/AnimationPlayer
var direcao_patrulha: float = 1.0

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravidade * delta
	else:
		velocity.y = 0.0

	if has_meta("congelado") and bool(get_meta("congelado")):
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	var aliado_congelado := _encontrar_aliado_congelado()
	if is_instance_valid(aliado_congelado):
		_ir_ou_resgatar(aliado_congelado, true)
	else:
		var jogador := _encontrar_jogador_ativo()
		if is_instance_valid(jogador):
			_ir_ou_resgatar(jogador, false)
		else:
			_patrulhar()

	move_and_slide()
	_atualizar_animacao()

func _encontrar_aliado_congelado() -> Node3D:
	return _encontrar_alvo("time_b", true)

func _encontrar_jogador_ativo() -> Node3D:
	return _encontrar_alvo("time_a", false)

func _encontrar_alvo(grupo: String, procurar_congelado: bool) -> Node3D:
	var mais_proximo: Node3D = null
	var menor_distancia := INF
	for personagem in get_tree().get_nodes_in_group(grupo):
		if not (personagem is Node3D) or personagem == self:
			continue
		var componente := personagem.get_node_or_null("Congelamento") as Congelamento
		if not componente or componente.esta_congelado != procurar_congelado:
			continue
		var distancia := global_position.distance_squared_to(personagem.global_position)
		if distancia < menor_distancia:
			menor_distancia = distancia
			mais_proximo = personagem
	return mais_proximo

func _ir_ou_resgatar(alvo: Node3D, resgatar: bool) -> void:
	var direcao := alvo.global_position - global_position
	direcao.y = 0.0
	var distancia := direcao.length()
	if resgatar and distancia <= distancia_resgate:
		velocity.x = 0.0
		velocity.z = 0.0
		var componente := alvo.get_node_or_null("Congelamento") as Congelamento
		if componente:
			componente.descongelar()
		return
	if distancia > 0.01:
		direcao = direcao.normalized()
		velocity.x = direcao.x * velocidade
		velocity.z = direcao.z * velocidade
		look_at(global_position + direcao, Vector3.UP)
	else:
		_patrulhar()

func _patrulhar() -> void:
	if global_position.x >= limite_x:
		direcao_patrulha = -1.0
	elif global_position.x <= -limite_x:
		direcao_patrulha = 1.0
	velocity.x = direcao_patrulha * velocidade
	velocity.z = 0.0

func _atualizar_animacao() -> void:
	if Vector2(velocity.x, velocity.z).length() > 0.1:
		if animator.current_animation != "andando" or not animator.is_playing():
			animator.play("andando")
	elif animator.is_playing():
		animator.stop()
