extends CharacterBody3D

@export var velocidade: float = 3.8
@export var gravidade: float = 9.8
@export var distancia_interacao: float = 2.2
@export var distancia_resgate: float = 1.4
@export var alcance_z: float = 3.5
@export var alcance_oponente: float = 6.0
@export var limite_x: float = 10.5

@onready var animator_jogador1 = $andando/AnimationPlayer
var direcao_patrulha: float = -1.0
var z_guarda: float = 0.0
var _acao_em_andamento: bool = false

func _ready() -> void:
	z_guarda = global_position.z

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
		_resgatar_aliado(aliado_congelado)
	else:
		var oponente := _encontrar_oponente_proximo()
		if is_instance_valid(oponente):
			_perseguir_oponente(oponente)
		else:
			_patrulhar_eixo_x()

	DesvioPersonagens.aplicar(self)
	move_and_slide()
	_atualizar_animacao()

func _encontrar_aliado_congelado() -> Node3D:
	var mais_proximo: Node3D = null
	var menor_distancia := INF
	for nome in ["jogador_principal", "jogador_aux_2"]:
		var aliado := get_tree().root.find_child(nome, true, false) as Node3D
		if not is_instance_valid(aliado):
			continue
		var componente := aliado.get_node_or_null("Congelamento") as Congelamento
		if not componente or not componente.esta_congelado:
			continue
		var distancia := global_position.distance_squared_to(aliado.global_position)
		if distancia < menor_distancia:
			menor_distancia = distancia
			mais_proximo = aliado
	return mais_proximo

func _resgatar_aliado(aliado: Node3D) -> void:
	var direcao := aliado.global_position - global_position
	direcao.y = 0.0
	var distancia := direcao.length()
	if distancia <= distancia_resgate:
		var componente := aliado.get_node_or_null("Congelamento") as Congelamento
		if componente:
			_executar_acao_antes("Toque", Callable(self, "_finalizar_resgate").bind(componente))
		return

	direcao = direcao.normalized()
	velocity.x = direcao.x * velocidade
	velocity.z = direcao.z * velocidade
	look_at(global_position + direcao, Vector3.UP)

func _encontrar_oponente_proximo() -> Node3D:
	var mais_proximo: Node3D = null
	var menor_distancia := INF
	for oponente in get_tree().get_nodes_in_group("time_b"):
		if not (oponente is Node3D) or oponente.global_position.z < 0.0:
			continue
		var componente := oponente.get_node_or_null("Congelamento") as Congelamento
		if not componente or componente.esta_congelado:
			continue
		var diferenca_z := absf(oponente.global_position.z - global_position.z)
		if diferenca_z > alcance_z:
			continue
		var distancia := Vector2(
			oponente.global_position.x - global_position.x,
			oponente.global_position.z - global_position.z
		).length()
		if distancia > alcance_oponente:
			continue
		if distancia < menor_distancia:
			menor_distancia = distancia
			mais_proximo = oponente
	return mais_proximo

func _perseguir_oponente(oponente: Node3D) -> void:
	var direcao := oponente.global_position - global_position
	direcao.y = 0.0
	var distancia := direcao.length()
	if oponente.global_position.z >= 0.0 and distancia <= distancia_interacao:
		var componente := oponente.get_node_or_null("Congelamento") as Congelamento
		if componente and not componente.esta_congelado and not _acao_em_andamento and ControleCongelamento.pode_congelar(self):
			if not ControleCongelamento.iniciar_tentativa(self):
				return
			_executar_acao_antes("Toque", Callable(self, "_finalizar_congelamento").bind(oponente, componente))

	if distancia > 0.01:
		direcao = direcao.normalized()
		velocity.x = direcao.x * velocidade
		velocity.z = direcao.z * velocidade
		look_at(global_position + direcao, Vector3.UP)
	else:
		_patrulhar_eixo_x()

func _patrulhar_eixo_x() -> void:
	if global_position.x >= limite_x:
		direcao_patrulha = -1.0
	elif global_position.x <= -limite_x:
		direcao_patrulha = 1.0
	var direcao := Vector3(direcao_patrulha, 0.0, clampf(z_guarda - global_position.z, -0.5, 0.5)).normalized()
	velocity.x = direcao.x * velocidade
	velocity.z = direcao.z * velocidade

func _atualizar_animacao() -> void:
	if _acao_em_andamento or (animator_jogador1.current_animation in ["Pegar Bandeira", "Toque"] and animator_jogador1.is_playing()):
		return
	var nome_animacao := "Parado"
	if Vector2(velocity.x, velocity.z).length() > 0.1:
		nome_animacao = "Andar"
	if animator_jogador1.current_animation != nome_animacao or not animator_jogador1.is_playing():
		animator_jogador1.play(nome_animacao)

func _executar_acao_antes(nome: String, callback: Callable) -> void:
	if _acao_em_andamento:
		return
	_acao_em_andamento = true
	if animator_jogador1 and animator_jogador1.has_animation(nome):
		animator_jogador1.play(nome)
		animator_jogador1.seek(0.0, true)
		if animator_jogador1.is_playing():
			await animator_jogador1.animation_finished
	_acao_em_andamento = false
	if callback.is_valid():
		callback.call()

func _finalizar_resgate(componente: Congelamento) -> void:
	if is_instance_valid(componente):
		componente.descongelar()

func _finalizar_congelamento(oponente: Node3D, componente: Congelamento) -> void:
	if not is_instance_valid(oponente) or not is_instance_valid(componente):
		ControleCongelamento.cancelar_tentativa(self)
		return
	if oponente.global_position.z >= 0.0:
		ControleCongelamento.finalizar_tentativa(self, oponente, componente)
	else:
		ControleCongelamento.cancelar_tentativa(self)

func _tocar_animacao_acao(nome: String) -> void:
	if animator_jogador1 and animator_jogador1.has_animation(nome):
		animator_jogador1.play(nome)
		animator_jogador1.seek(0.0, true)
