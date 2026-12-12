extends CharacterBody3D

@export var velocidade: float = 5.0
@export var gravidade: float = 9.8
@export var sensibilidade_mouse: float = 0.003
@export_range(-85.0, 0.0, 1.0) var angulo_min_vertical: float = -55.0
@export_range(0.0, 85.0, 1.0) var angulo_max_vertical: float = 45.0
@export var velocidade_rotacao_modelo: float = 12.0

@onready var animator_j_principal = $"animaçaoperson/AnimationPlayer"
@onready var modelo_visual: Node3D = get_node_or_null("animaçaoperson") as Node3D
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
	DesvioPersonagens.aplicar(self)
	move_and_slide()
	_atualizar_animacao()

func _atualizar_animacao() -> void:
	if not is_instance_valid(animator_j_principal):
		return
	if animator_j_principal.current_animation in ["Pegar Bandeira", "Toque"] and animator_j_principal.is_playing():
		return
	var nome_animacao := "Parado"
	var bandeira_carregada = get_meta("bandeira_carregada") if has_meta("bandeira_carregada") else null
	if is_instance_valid(bandeira_carregada):
		nome_animacao = "Carregar Bandeira"
	elif Vector2(velocity.x, velocity.z).length() > 0.1:
		nome_animacao = "Andar"
	if animator_j_principal.current_animation != nome_animacao or not animator_j_principal.is_playing():
		animator_j_principal.play(nome_animacao)

func _girar_modelo_para_direcao(direcao: Vector3, delta: float) -> void:
	if not is_instance_valid(modelo_visual):
		return
	var angulo_alvo := atan2(direcao.x, direcao.z)
	var rotacao_atual := modelo_visual.global_rotation
	rotacao_atual.y = lerp_angle(rotacao_atual.y, angulo_alvo, clampf(velocidade_rotacao_modelo * delta, 0.0, 1.0))
	modelo_visual.global_rotation = rotacao_atual
