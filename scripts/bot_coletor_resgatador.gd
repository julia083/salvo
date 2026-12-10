extends "res://scripts/bot_busca_bandeira.gd"

@export var distancia_resgate: float = 1.4
var animator: AnimationPlayer

func _ready() -> void:
	animator = find_child("AnimationPlayer", true, false) as AnimationPlayer
	super._ready()

func _physics_process(delta: float) -> void:
	if has_meta("congelado") and bool(get_meta("congelado")):
		super._physics_process(delta)
		return

	var aliado_congelado := _encontrar_aliado_congelado()
	if is_instance_valid(aliado_congelado):
		var z_anterior := global_position.z
		_resgatar_aliado(aliado_congelado, delta)
		_atualizar_entrega_se_cruzou(z_anterior)
	else:
		super._physics_process(delta)

	_atualizar_animacao()

func _encontrar_aliado_congelado() -> Node3D:
	var mais_proximo: Node3D = null
	var menor_distancia := INF
	for aliado in get_tree().get_nodes_in_group("time_b"):
		if not (aliado is Node3D) or aliado == self:
			continue
		var componente := aliado.get_node_or_null("Congelamento") as Congelamento
		if not componente or not componente.esta_congelado:
			continue
		var distancia := global_position.distance_squared_to(aliado.global_position)
		if distancia < menor_distancia:
			menor_distancia = distancia
			mais_proximo = aliado
	return mais_proximo

func _resgatar_aliado(aliado: Node3D, delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravidade * delta
	else:
		velocity.y = 0.0
	var direcao := aliado.global_position - global_position
	direcao.y = 0.0
	if direcao.length() <= distancia_resgate:
		velocity.x = 0.0
		velocity.z = 0.0
		var componente := aliado.get_node_or_null("Congelamento") as Congelamento
		if componente:
			componente.descongelar()
	else:
		direcao = direcao.normalized()
		velocity.x = direcao.x * velocidade
		velocity.z = direcao.z * velocidade
		look_at(global_position + direcao, Vector3.UP)
	move_and_slide()
	if is_instance_valid(bandeira_carregada):
		_atualizar_posicao_bandeira()

func _atualizar_entrega_se_cruzou(z_anterior: float) -> void:
	if not is_instance_valid(bandeira_carregada):
		return
	var cruzou_linha := (z_anterior < 0.0 and global_position.z >= 0.0) if entregar_em_z_positivo else (z_anterior > 0.0 and global_position.z <= 0.0)
	if cruzou_linha:
		_registrar_entrega(bandeira_carregada)
		bandeira_carregada = null
		estado = Estado.BUSCANDO
		bandeira_alvo = null
	else:
		_atualizar_posicao_bandeira()

func _atualizar_animacao() -> void:
	if not animator:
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
