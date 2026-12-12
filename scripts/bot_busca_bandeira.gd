extends CharacterBody3D

@export var velocidade: float = 5.0
@export var gravidade: float = 9.8
@export var distancia_pegar: float = 1.4
@export var altura_bandeira_carregada: float = 0.7
@export var nomes_bandeiras: Array[String] = ["flag1", "flag2", "flag3"]
@export var buscar_bandeiras_z_positivo: bool = true
@export var entregar_em_z_positivo: bool = false

enum Estado { BUSCANDO, RETORNANDO }

var estado: Estado = Estado.BUSCANDO
var bandeira_alvo: Node3D = null
var bandeira_carregada: Node3D = null
var offset_visual_bandeira: Vector3 = Vector3.ZERO
var direcao_patrulha: float = 1.0
var _acao_em_andamento: bool = false
var _alvo_caca_sem_bandeira: Node3D = null

func _ready() -> void:
	var bandeiras := get_tree().root.find_child("bandeira", true, false)
	if not bandeiras:
		return
	for bandeira in bandeiras.get_children():
		if bandeira.name in nomes_bandeiras and bandeira is RigidBody3D:
			bandeira.freeze = true
			bandeira.lock_rotation = true

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravidade * delta
	else:
		velocity.y = 0.0

	if has_meta("congelado") and get_meta("congelado"):
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	var z_anterior := global_position.z
	if estado == Estado.BUSCANDO:
		_processar_busca()
	else:
		_processar_retorno()
	DesvioPersonagens.aplicar(self)
	move_and_slide()

	if estado == Estado.BUSCANDO:
		_verificar_colisao_bandeira()
	elif is_instance_valid(bandeira_carregada):
		_atualizar_posicao_bandeira()
		# A linha central conta como lado de retorno: z <= 0 conclui a entrega.
		var cruzou_linha: bool
		if entregar_em_z_positivo:
			cruzou_linha = z_anterior < 0.0 and global_position.z >= 0.0
		else:
			cruzou_linha = z_anterior > 0.0 and global_position.z <= 0.0
		if cruzou_linha:
			_registrar_entrega(bandeira_carregada)
			bandeira_carregada = null
			estado = Estado.BUSCANDO
			bandeira_alvo = null

func _processar_busca() -> void:
	if not is_instance_valid(bandeira_alvo):
		bandeira_alvo = null
	if not _bandeira_disponivel(bandeira_alvo):
		_liberar_reserva(bandeira_alvo)
		bandeira_alvo = _encontrar_bandeira()
	if not is_instance_valid(bandeira_alvo):
		_patrulhar_sem_bandeira()
		return

	var destino := _obter_posicao_bandeira(bandeira_alvo)
	var distancia := Vector2(destino.x - global_position.x, destino.z - global_position.z).length()
	if distancia <= distancia_pegar:
		_pegar_bandeira(bandeira_alvo)
	else:
		_mover_para(destino)

func _processar_retorno() -> void:
	if not is_instance_valid(bandeira_carregada):
		bandeira_carregada = null
		estado = Estado.BUSCANDO
		return
	var z_destino := 0.35 if entregar_em_z_positivo else -0.35
	_mover_para(Vector3(global_position.x, global_position.y, z_destino))
	_atualizar_posicao_bandeira()

func _mover_para(destino: Vector3) -> void:
	var direcao := destino - global_position
	direcao.y = 0.0
	if direcao.length() <= 0.1:
		_parar_movimento()
		return
	direcao = direcao.normalized()
	velocity.x = direcao.x * velocidade
	velocity.z = direcao.z * velocidade
	look_at(global_position + direcao, Vector3.UP)

func _parar_movimento() -> void:
	velocity.x = move_toward(velocity.x, 0.0, velocidade)
	velocity.z = move_toward(velocity.z, 0.0, velocidade)

func _patrulhar_sem_bandeira() -> void:
	# Mantém o comportamento da IA auxiliar dos jogadores, que também herda
	# deste controlador, e deixa os bots azuis caçarem os jogadores ativos.
	if not is_in_group("time_b"):
		if global_position.x >= 10.5:
			direcao_patrulha = -1.0
		elif global_position.x <= -10.5:
			direcao_patrulha = 1.0
		velocity.x = direcao_patrulha * velocidade
		velocity.z = 0.0
		return

	# Depois que as bandeiras disponíveis acabam, continua participando da partida
	# perseguindo um adversário ativo em vez de patrulhar indefinidamente no eixo X.
	if not _alvo_perseguivel(_alvo_caca_sem_bandeira):
		_alvo_caca_sem_bandeira = _encontrar_oponente_ativo()

	if is_instance_valid(_alvo_caca_sem_bandeira):
		_mover_para(_alvo_caca_sem_bandeira.global_position)
	else:
		if global_position.x >= 10.5:
			direcao_patrulha = -1.0
		elif global_position.x <= -10.5:
			direcao_patrulha = 1.0
		velocity.x = direcao_patrulha * velocidade
		velocity.z = 0.0

func _encontrar_oponente_ativo() -> Node3D:
	var mais_proximo: Node3D = null
	var menor_distancia := INF
	for personagem in get_tree().get_nodes_in_group("time_a"):
		if not (personagem is Node3D) or personagem == self:
			continue
		var oponente := personagem as Node3D
		if not _alvo_perseguivel(oponente):
			continue
		var distancia := global_position.distance_squared_to(oponente.global_position)
		if distancia < menor_distancia:
			menor_distancia = distancia
			mais_proximo = oponente
	return mais_proximo

func _alvo_perseguivel(oponente: Node3D) -> bool:
	if not is_instance_valid(oponente):
		return false
	var congelamento := oponente.get_node_or_null("Congelamento") as Congelamento
	return congelamento != null and not congelamento.esta_congelado

func _registrar_entrega(bandeira: Node3D) -> void:
	var gerenciador := bandeira.get_parent()
	if gerenciador and gerenciador.has_method("capturar_bandeira"):
		gerenciador.call("capturar_bandeira", bandeira)
	else:
		bandeira.queue_free()

func _encontrar_bandeira() -> Node3D:
	var no_bandeiras := get_tree().root.find_child("bandeira", true, false)
	if not no_bandeiras:
		return null
	var mais_proxima: Node3D = null
	var menor_distancia := INF
	for bandeira in no_bandeiras.get_children():
		if not (bandeira is Node3D) or not _bandeira_disponivel(bandeira):
			continue
		var reservada_por = bandeira.get_meta("reservada_por") if bandeira.has_meta("reservada_por") else null
		if is_instance_valid(reservada_por) and reservada_por != self:
			continue
		var distancia := global_position.distance_squared_to(_obter_posicao_bandeira(bandeira))
		if distancia < menor_distancia:
			menor_distancia = distancia
			mais_proxima = bandeira
	if mais_proxima:
		mais_proxima.set_meta("reservada_por", self)
	return mais_proxima

func _bandeira_disponivel(bandeira: Variant) -> bool:
	if not is_instance_valid(bandeira) or not (bandeira is Node3D):
		return false
	var no_bandeira := bandeira as Node3D
	if no_bandeira.name not in nomes_bandeiras:
		return false
	if no_bandeira.has_meta("capturada") and no_bandeira.get_meta("capturada"):
		return false
	var carregador = no_bandeira.get_meta("carregada_por") if no_bandeira.has_meta("carregada_por") else null
	if is_instance_valid(carregador) and carregador != self:
		return false
	var reservada = no_bandeira.get_meta("reservada_por") if no_bandeira.has_meta("reservada_por") else null
	if is_instance_valid(reservada) and reservada != self:
		return false
	var z_bandeira := _obter_posicao_bandeira(no_bandeira).z
	return z_bandeira > 0.0 if buscar_bandeiras_z_positivo else z_bandeira <= 0.0

func _verificar_colisao_bandeira() -> void:
	for indice in range(get_slide_collision_count()):
		var colisor := get_slide_collision(indice).get_collider() as Node3D
		if colisor and _bandeira_disponivel(colisor):
			_pegar_bandeira(colisor)
			return
	if is_instance_valid(bandeira_alvo):
		var posicao := _obter_posicao_bandeira(bandeira_alvo)
		var distancia := Vector2(global_position.x - posicao.x, global_position.z - posicao.z).length()
		if distancia <= distancia_pegar and _bandeira_disponivel(bandeira_alvo):
			_pegar_bandeira(bandeira_alvo)

func _obter_posicao_bandeira(bandeira: Node3D) -> Vector3:
	var colisor := bandeira.find_child("CollisionShape3D", false, false) as Node3D
	return colisor.global_position if colisor else bandeira.global_position

func _pegar_bandeira(bandeira: Node3D) -> void:
	if _acao_em_andamento or not _bandeira_disponivel(bandeira):
		return
	bandeira.set_meta("reservada_por", self)
	_executar_acao_antes("Pegar Bandeira", Callable(self, "_finalizar_pegar_bandeira").bind(bandeira))

func _finalizar_pegar_bandeira(bandeira: Node3D) -> void:
	if not is_instance_valid(bandeira) or not _bandeira_disponivel(bandeira):
		if is_instance_valid(bandeira) and bandeira.has_meta("reservada_por") and bandeira.get_meta("reservada_por") == self:
			bandeira.remove_meta("reservada_por")
		return
	bandeira_alvo = null
	bandeira_carregada = bandeira
	bandeira.set_meta("carregada_por", self)
	if bandeira.has_meta("reservada_por"):
		bandeira.remove_meta("reservada_por")
	offset_visual_bandeira = bandeira.global_position - _obter_posicao_bandeira(bandeira)
	if bandeira is RigidBody3D:
		var corpo := bandeira as RigidBody3D
		corpo.freeze = true
		corpo.linear_velocity = Vector3.ZERO
		corpo.angular_velocity = Vector3.ZERO
		corpo.collision_layer = 0
		corpo.collision_mask = 0
	estado = Estado.RETORNANDO
	_atualizar_posicao_bandeira()

func _obter_animator_personagem() -> AnimationPlayer:
	return find_child("AnimationPlayer", true, false) as AnimationPlayer

func _executar_acao_antes(nome: String, callback: Callable) -> void:
	if _acao_em_andamento:
		return
	_acao_em_andamento = true
	var animator := _obter_animator_personagem()
	if animator and animator.has_animation(nome):
		animator.play(nome)
		animator.seek(0.0, true)
		if animator.is_playing():
			await animator.animation_finished
	if not is_instance_valid(self):
		return
	_acao_em_andamento = false
	if callback.is_valid():
		callback.call()

func _tocar_animacao_acao(nome: String) -> void:
	var animator := _obter_animator_personagem()
	if animator and animator.has_animation(nome):
		animator.play(nome)
		animator.seek(0.0, true)

func _acao_animacao_em_execucao(animator: AnimationPlayer) -> bool:
	if not animator or not animator.is_playing():
		return false
	return animator.current_animation in ["Pegar Bandeira", "Toque"]

func _atualizar_animacao_personagem(animator: AnimationPlayer) -> void:
	if not animator or _acao_em_andamento or _acao_animacao_em_execucao(animator):
		return
	var nome := "Parado"
	if is_instance_valid(bandeira_carregada):
		nome = "Carregar Bandeira"
	elif Vector2(velocity.x, velocity.z).length() > 0.1:
		nome = "Andar"
	if animator.current_animation != nome or not animator.is_playing():
		animator.play(nome)

func _atualizar_posicao_bandeira() -> void:
	if is_instance_valid(bandeira_carregada):
		var esqueleto := find_child("Skeleton3D", true, false) as Skeleton3D
		if esqueleto:
			var indice_mao := esqueleto.find_bone("hand.R")
			if indice_mao >= 0:
				var pose_mao := esqueleto.get_bone_global_pose(indice_mao)
				bandeira_carregada.global_position = esqueleto.to_global(pose_mao.origin) + offset_visual_bandeira
				return
		bandeira_carregada.global_position = global_position + Vector3(0.0, altura_bandeira_carregada, 0.0) + offset_visual_bandeira

func _liberar_reserva(bandeira: Variant) -> void:
	if is_instance_valid(bandeira) and bandeira is Node3D:
		var no_bandeira := bandeira as Node3D
		if no_bandeira.has_meta("reservada_por") and no_bandeira.get_meta("reservada_por") == self:
			no_bandeira.remove_meta("reservada_por")
