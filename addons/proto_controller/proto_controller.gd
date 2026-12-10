
extends CharacterBody3D

@export var velocidade: float = 5.0
@export var gravidade: float = 9.8
@export var distancia_pegar_bandeira: float = 0.9
@export var altura_bandeira_carregada: float = 0.7
@export var sensibilidade_mouse: float = 0.003
@export_range(-85.0, 0.0, 1.0) var angulo_min_vertical: float = -55.0
@export_range(0.0, 85.0, 1.0) var angulo_max_vertical: float = 45.0
@export var velocidade_rotacao_modelo: float = 12.0

@onready var animator_j_principal = $"animaçaoperson/AnimationPlayer"
@onready var modelo_visual: Node3D = get_node_or_null("animaçaoperson") as Node3D
var bandeira_carregada: Node3D = null
var offset_visual_bandeira: Vector3 = Vector3.ZERO
var cabeca: Node3D = null
var rotacao_horizontal: float = 0.0
var rotacao_vertical: float = 0.0

func _ready() -> void:
	cabeca = get_node_or_null("Head") as Node3D
	if cabeca:
		cabeca.rotation_order = EULER_ORDER_YXZ
		rotacao_horizontal = cabeca.rotation.y
		rotacao_vertical = clampf(
			cabeca.rotation.x,
			deg_to_rad(angulo_min_vertical),
			deg_to_rad(angulo_max_vertical)
		)
		cabeca.rotation = Vector3(rotacao_vertical, rotacao_horizontal, 0.0)

	var bandeiras := get_tree().root.find_child("bandeira", true, false)
	if not bandeiras:
		return

	for bandeira in bandeiras.get_children():
		if bandeira.name in ["flag4", "flag5", "flag6"] and bandeira is RigidBody3D:
			# Impede que o corpo físico tombe antes de o jogador encostar nele.
			bandeira.freeze = true
			bandeira.lock_rotation = true

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return

	var tecla := event as InputEventKey
	if event.is_action_pressed("ui_cancel") or (tecla and tecla.pressed and not tecla.echo and tecla.keycode == KEY_ESCAPE):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
		return

	var botao_mouse := event as InputEventMouseButton
	if botao_mouse and botao_mouse.button_index == MOUSE_BUTTON_LEFT and botao_mouse.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
		return

	var movimento_mouse := event as InputEventMouseMotion
	if movimento_mouse and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if is_instance_valid(cabeca):
			rotacao_horizontal -= movimento_mouse.relative.x * sensibilidade_mouse
			rotacao_vertical = clampf(
				rotacao_vertical - movimento_mouse.relative.y * sensibilidade_mouse,
				deg_to_rad(angulo_min_vertical),
				deg_to_rad(angulo_max_vertical)
			)
			# Gira apenas o pivô da câmera sem rotacionar o personagem.
			cabeca.rotation = Vector3(rotacao_vertical, rotacao_horizontal, 0.0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta):
	if has_meta("congelado") and get_meta("congelado"):
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= gravidade * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		return

	var z_anterior := global_position.z

	# Captura as teclas de movimentação
	var input_dir = Input.get_vector(
		"mover-esquerda",
		"mover_direita",
		"mover_frente",
        "mover_tras"
	)

	# Usa a orientação horizontal da câmera; a rotação inicial do corpo é oposta
	# à da câmera e inverteria os comandos ao usar transform.basis.
	var direcao_base := Vector3(input_dir.x, 0.0, input_dir.y)
	var camera := get_node_or_null("Head/Camera3D") as Camera3D
	if camera:
		var camera_direita: Vector3 = camera.global_basis.x
		var camera_tras: Vector3 = camera.global_basis.z
		camera_direita.y = 0.0
		camera_tras.y = 0.0
		if camera_direita.length_squared() > 0.001 and camera_tras.length_squared() > 0.001:
			direcao_base = camera_direita.normalized() * input_dir.x + camera_tras.normalized() * input_dir.y
	var direcao := direcao_base.normalized()

	# Movimenta o personagem e gira apenas a malha visual para a direção do deslocamento
	if direcao.length_squared() > 0.001:
		velocity.x = direcao.x * velocidade
		velocity.z = direcao.z * velocidade
		_girar_modelo_para_direcao(direcao, delta)
	else:
		velocity.x = move_toward(velocity.x, 0, velocidade)
		velocity.z = move_toward(velocity.z, 0, velocidade)
	# Aplica gravidade
	if not is_on_floor():
		velocity.y -= gravidade * delta

	# Executa o movimento
	move_and_slide()
	_atualizar_bandeira(z_anterior)
	_atualizar_animacao()

func _atualizar_animacao() -> void:
	if not is_instance_valid(animator_j_principal):
		return
	var nome_animacao := ""
	if is_instance_valid(bandeira_carregada):
		nome_animacao = "Carregar Bandeira"
	elif Vector2(velocity.x, velocity.z).length() > 0.1:
		nome_animacao = "Andar"
	if nome_animacao == "":
		if animator_j_principal.is_playing():
			animator_j_principal.stop()
	elif animator_j_principal.current_animation != nome_animacao or not animator_j_principal.is_playing():
		animator_j_principal.play(nome_animacao)

func _atualizar_bandeira(z_anterior: float) -> void:
	if is_instance_valid(bandeira_carregada):
		# A linha central separa os campos: o lado aliado fica em z >= 0.
		if z_anterior < 0.0 and global_position.z >= 0.0:
			var gerenciador := bandeira_carregada.get_parent()
			if gerenciador and gerenciador.has_method("capturar_bandeira"):
				gerenciador.call("capturar_bandeira", bandeira_carregada)
			else:
				bandeira_carregada.queue_free()
			bandeira_carregada = null
			return

		_atualizar_posicao_bandeira_na_mao()
		return

	# Usa o contato físico reportado pelo CharacterBody3D como captura principal.
	for indice in get_slide_collision_count():
		var corpo := get_slide_collision(indice).get_collider() as Node3D
		if corpo and corpo.name in ["flag4", "flag5", "flag6"]:
			_pegar_bandeira(corpo)
			return

	var bandeiras := get_tree().root.find_child("bandeira", true, false)
	if not bandeiras:
		return

	for bandeira in bandeiras.get_children():
		if bandeira.name not in ["flag4", "flag5", "flag6"]:
			continue

		var colisor := bandeira.find_child("CollisionShape3D", false, false) as Node3D
		var posicao_bandeira: Vector3 = colisor.global_position if colisor else bandeira.global_position
		var distancia := Vector2(
			global_position.x - posicao_bandeira.x,
			global_position.z - posicao_bandeira.z
		).length()
		if distancia <= distancia_pegar_bandeira:
			_pegar_bandeira(bandeira)
			return

func _pegar_bandeira(bandeira: Node3D) -> void:
	var colisor := bandeira.find_child("CollisionShape3D", false, false) as Node3D
	var posicao_bandeira: Vector3 = colisor.global_position if colisor else bandeira.global_position
	bandeira_carregada = bandeira
	offset_visual_bandeira = bandeira.global_position - posicao_bandeira
	if bandeira_carregada is RigidBody3D:
		var corpo_bandeira := bandeira_carregada as RigidBody3D
		corpo_bandeira.freeze = true
		corpo_bandeira.linear_velocity = Vector3.ZERO
		corpo_bandeira.angular_velocity = Vector3.ZERO
		# A bandeira acompanha visualmente o jogador, sem colidir com ele.
		corpo_bandeira.collision_layer = 0
		corpo_bandeira.collision_mask = 0
	_atualizar_posicao_bandeira_na_mao()

func _atualizar_posicao_bandeira_na_mao() -> void:
	if not is_instance_valid(bandeira_carregada):
		return
	var esqueleto := find_child("Skeleton3D", true, false) as Skeleton3D
	if esqueleto:
		var indice_mao := esqueleto.find_bone("hand.R")
		if indice_mao >= 0:
			var pose_mao := esqueleto.get_bone_global_pose(indice_mao)
			bandeira_carregada.global_position = esqueleto.to_global(pose_mao.origin) + offset_visual_bandeira
			return
	bandeira_carregada.global_position = global_position + Vector3(0.0, altura_bandeira_carregada, 0.0) + offset_visual_bandeira

func _girar_modelo_para_direcao(direcao: Vector3, delta: float) -> void:
	if not is_instance_valid(modelo_visual):
		return
	var angulo_alvo := atan2(direcao.x, direcao.z)
	var rotacao_atual := modelo_visual.global_rotation
	rotacao_atual.y = lerp_angle(rotacao_atual.y, angulo_alvo, clampf(velocidade_rotacao_modelo * delta, 0.0, 1.0))
	modelo_visual.global_rotation = rotacao_atual
