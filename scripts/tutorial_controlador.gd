extends Node3D

enum Etapa {
	MOVIMENTO,
	DESCONGELAR,
	CONGELAR,
	BANDEIRA,
	CONCLUIDO,
}

@export var distancia_minima_movimento: float = 2.5
@export var angulo_minimo_camera: float = 0.45
@export_file("*.tscn") var cena_principal: String = "res://scenes/main.tscn"

@onready var jogador: CharacterBody3D = $jogadores/jogador_principal
@onready var cabeca_jogador: Node3D = $jogadores/jogador_principal/Head
@onready var aliado_treino: CharacterBody3D = $jogadores/aliado_treino
@onready var adversario_treino: CharacterBody3D = $bots/adversario_treino
@onready var gerenciador_bandeira: Node3D = $bandeira
@onready var bandeira_reserva: Node3D = $BandeiraReserva
@onready var flag_treino: Node3D = $BandeiraReserva/flag4
@onready var marcador_alvo: Node3D = $MarcadorAlvo

@onready var label_etapa: Label = $HUDTutorial/PainelGuia/Margem/Lista/Topo/EtapaLabel
@onready var label_status: Label = $HUDTutorial/PainelGuia/Margem/Lista/Topo/StatusBadge
@onready var label_titulo: Label = $HUDTutorial/PainelGuia/Margem/Lista/Titulo
@onready var label_regra: RichTextLabel = $HUDTutorial/PainelGuia/Margem/Lista/RegraTexto
@onready var label_checklist: RichTextLabel = $HUDTutorial/PainelGuia/Margem/Lista/ChecklistTexto
@onready var botao_menu: Button = $HUDTutorial/BotaoVoltarMenu

@onready var painel_conclusao: PanelContainer = $HUDTutorial/PainelConclusao
@onready var botao_jogar: Button = $HUDTutorial/PainelConclusao/Margem/Conteudo/Botoes/BtnJogarPartida
@onready var botao_repetir: Button = $HUDTutorial/PainelConclusao/Margem/Conteudo/Botoes/BtnRepetir
@onready var botao_conclusao_menu: Button = $HUDTutorial/PainelConclusao/Margem/Conteudo/Botoes/BtnVoltarMenu

var etapa_atual: Etapa = Etapa.MOVIMENTO
var em_transicao: bool = false
var distancia_percorrida: float = 0.0
var rotacao_camera_acumulada: float = 0.0
var posicao_anterior_jogador: Vector3 = Vector3.ZERO
var rotacao_anterior_cabeca: Vector2 = Vector2.ZERO
var tempo_congelado_jogador: float = 0.0
var bandeira_pega_uma_vez: bool = false
var bandeira_solta_testada: bool = false

func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	botao_menu.pressed.connect(_voltar_ao_menu)
	botao_jogar.pressed.connect(_ir_para_partida)
	botao_repetir.pressed.connect(_repetir_tutorial)
	botao_conclusao_menu.pressed.connect(_voltar_ao_menu)

	painel_conclusao.visible = false

	_desativar_ator(aliado_treino)
	_desativar_ator(adversario_treino)
	if is_instance_valid(flag_treino):
		flag_treino.visible = false

	if is_instance_valid(gerenciador_bandeira) and gerenciador_bandeira.has_signal("placar_atualizado"):
		gerenciador_bandeira.connect("placar_atualizado", _on_placar_atualizado)

	if is_instance_valid(jogador):
		posicao_anterior_jogador = jogador.global_position
		var cam := jogador.get_node_or_null("Head/Camera3D") as Camera3D
		if cam:
			cam.make_current()
	if is_instance_valid(cabeca_jogador):
		rotacao_anterior_cabeca = Vector2(cabeca_jogador.rotation.x, cabeca_jogador.rotation.y)

	_iniciar_etapa(Etapa.MOVIMENTO)

func _process(delta: float) -> void:
	_animar_marcador(delta)

	if em_transicao or etapa_atual == Etapa.CONCLUIDO:
		return

	_garantir_seguranca_jogador(delta)
	_manter_adversario_inofensivo()

	match etapa_atual:
		Etapa.MOVIMENTO:
			_atualizar_etapa_movimento()
		Etapa.DESCONGELAR:
			_atualizar_etapa_descongelar()
		Etapa.CONGELAR:
			_atualizar_etapa_congelar()
		Etapa.BANDEIRA:
			_atualizar_etapa_bandeira()

func _iniciar_etapa(nova_etapa: Etapa) -> void:
	etapa_atual = nova_etapa
	em_transicao = false
	label_status.text = "EM ANDAMENTO"
	label_status.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35, 1.0))

	match nova_etapa:
		Etapa.MOVIMENTO:
			label_etapa.text = "ETAPA 1 DE 4"
			label_titulo.text = "Movimentação e Câmera"
			label_regra.text = "No [b]Salvo![/b], dois times disputam bandeiras cruzando a linha vermelha central.\nClique na tela para capturar o mouse, gire a câmera e caminhe com [b]W A S D[/b] (ou setas)."
			marcador_alvo.visible = false
			_atualizar_checklist_movimento()

		Etapa.DESCONGELAR:
			label_etapa.text = "ETAPA 2 DE 4"
			label_titulo.text = "Descongelar Aliado"
			label_regra.text = "Quando um aliado é congelado por um adversário, ele fica azul e imóvel.\nAproxime-se do aliado vermelho destacado e aperte [b]ESPAÇO[/b] para [b]descongelá-lo[/b]."
			label_checklist.text = "[color=#ffd966]• Aproxime-se do aliado vermelho congelado e aperte ESPAÇO para salvá-lo.[/color]"

			_ativar_ator(aliado_treino, Vector3(-4.0, 1.5, 8.0))
			call_deferred("_congelar_aliado_treino")
			_posicionar_marcador(Vector3(-4.0, 0.22, 8.0))

		Etapa.CONGELAR:
			label_etapa.text = "ETAPA 3 DE 4"
			label_titulo.text = "Congelar Adversário"
			label_regra.text = "Você só pode congelar um adversário quando ele estiver no [b]seu território[/b] (lado vermelho, recarga de [b]5s[/b]).\nChegue perto do adversário azul que invadiu o seu campo e aperte [b]ESPAÇO[/b] para congelá-lo."
			label_checklist.text = "[color=#ffd966]• Aproxime-se do adversário azul no seu território e aperte ESPAÇO para congelá-lo.[/color]"

			_resetar_recarga_interacao()
			_ativar_ator(adversario_treino, Vector3(4.0, 1.5, 4.5))
			_manter_adversario_inofensivo()
			_posicionar_marcador(Vector3(4.0, 0.22, 4.5))

		Etapa.BANDEIRA:
			bandeira_pega_uma_vez = false
			bandeira_solta_testada = false
			label_etapa.text = "ETAPA 4 DE 4"
			label_titulo.text = "Pegar e Soltar Bandeira"
			label_regra.text = "Atravesse a linha vermelha, aperte [b]ESPAÇO[/b] perto da bandeira azul, teste soltá-la apertando [b]ESPAÇO[/b] no campo azul e traga-a ao lado vermelho.\nNa partida oficial, o primeiro time com [b]3 bandeiras[/b] vence!"
			_ativar_bandeira_treino()
			_posicionar_marcador(_obter_posicao_chao_bandeira())
			label_checklist.text = "[color=#ffd966]• Atravesse a linha vermelha, chegue perto da bandeira azul e aperte ESPAÇO para pegá-la.[/color]"

		Etapa.CONCLUIDO:
			marcador_alvo.visible = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().paused = true
			painel_conclusao.visible = true
			botao_jogar.grab_focus()

func _atualizar_etapa_movimento() -> void:
	if is_instance_valid(jogador):
		var atual_xz := Vector2(jogador.global_position.x, jogador.global_position.z)
		var anterior_xz := Vector2(posicao_anterior_jogador.x, posicao_anterior_jogador.z)
		distancia_percorrida += atual_xz.distance_to(anterior_xz)
		posicao_anterior_jogador = jogador.global_position

	if is_instance_valid(cabeca_jogador):
		var rot_atual := Vector2(cabeca_jogador.rotation.x, cabeca_jogador.rotation.y)
		rotacao_camera_acumulada += absf(angle_difference(rotacao_anterior_cabeca.y, rot_atual.y))
		rotacao_camera_acumulada += absf(rot_atual.x - rotacao_anterior_cabeca.x)
		rotacao_anterior_cabeca = rot_atual

	_atualizar_checklist_movimento()

	if distancia_percorrida >= distancia_minima_movimento and rotacao_camera_acumulada >= angulo_minimo_camera:
		_concluir_etapa_atual("Movimentação e câmera dominadas!", Etapa.DESCONGELAR)

func _atualizar_checklist_movimento() -> void:
	var moveu := distancia_percorrida >= distancia_minima_movimento
	var girou := rotacao_camera_acumulada >= angulo_minimo_camera
	var txt_moveu := "[color=#7dff9c][OK] Caminhar com WASD / setas[/color]" if moveu else "[color=#ffd966][ ] Caminhar com WASD / setas[/color]"
	var txt_girou := "[color=#7dff9c][OK] Clicar na tela e girar câmera com mouse[/color]" if girou else "[color=#ffd966][ ] Clicar na tela e girar câmera com mouse[/color]"
	label_checklist.text = "%s\n%s" % [txt_moveu, txt_girou]

func _atualizar_etapa_descongelar() -> void:
	var comp := _obter_congelamento(aliado_treino)
	if comp and not comp.esta_congelado:
		label_checklist.text = "[color=#7dff9c][OK] Aliado resgatado e livre para jogar![/color]"
		_concluir_etapa_atual("Aliado descongelado!", Etapa.CONGELAR)

func _atualizar_etapa_congelar() -> void:
	var comp := _obter_congelamento(adversario_treino)
	if comp and comp.esta_congelado:
		label_checklist.text = "[color=#7dff9c][OK] Adversário congelado! Recarga de 5s iniciada.[/color]"
		_concluir_etapa_atual("Adversário congelado!", Etapa.BANDEIRA)

func _atualizar_etapa_bandeira() -> void:
	if not is_instance_valid(jogador):
		return

	var carregando := _obter_bandeira_carregada()
	var bandeira_capturada := not is_instance_valid(flag_treino) or (flag_treino.has_meta("capturada") and bool(flag_treino.get_meta("capturada")))

	if not bandeira_pega_uma_vez:
		if is_instance_valid(carregando):
			bandeira_pega_uma_vez = true
		else:
			_posicionar_marcador(_obter_posicao_chao_bandeira())
			return

	if not bandeira_solta_testada:
		if is_instance_valid(carregando):
			marcador_alvo.visible = false
			label_status.text = "EM ANDAMENTO"
			label_status.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35, 1.0))
			label_checklist.text = "[color=#7dff9c][OK] Bandeira pega com ESPAÇO![/color]\n[color=#ffd966]• Ainda no campo azul, aperte ESPAÇO para soltar a bandeira (antes de cruzar a linha).[/color]"
			return
		elif not bandeira_capturada:
			bandeira_solta_testada = true

	if is_instance_valid(carregando):
		label_status.text = "EM ANDAMENTO"
		label_status.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35, 1.0))
		_posicionar_marcador(Vector3(0.0, 0.22, 2.0))
		label_checklist.text = "[color=#7dff9c][OK] Bandeira solta com ESPAÇO![/color]\n[color=#7dff9c][OK] Bandeira retomada![/color]\n[color=#ffd966]• Agora volte cruzando a linha vermelha central para pontuar![/color]"
	elif not bandeira_capturada:
		label_status.text = "BANDEIRA SOLTA"
		label_status.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25, 1.0))
		_posicionar_marcador(_obter_posicao_chao_bandeira())
		label_checklist.text = "[color=#7dff9c][OK] Bandeira solta com ESPAÇO![/color]\n[color=#ffae42]• AVISO: Você soltou a bandeira! Vá até o marcador e aperte ESPAÇO para pegá-la novamente.[/color]"

func _on_placar_atualizado(pontuacao_vermelha: int, _pontuacao_azul: int) -> void:
	if etapa_atual == Etapa.BANDEIRA and not em_transicao and pontuacao_vermelha >= 1:
		label_checklist.text = "[color=#7dff9c][OK] Bandeira entregue no campo aliado (+1 ponto)![/color]"
		_concluir_etapa_atual("Ponto marcado!", Etapa.CONCLUIDO)

func _concluir_etapa_atual(mensagem_ok: String, proxima_etapa: Etapa) -> void:
	em_transicao = true
	label_status.text = mensagem_ok
	label_status.add_theme_color_override("font_color", Color(0.49, 1.0, 0.61, 1.0))
	marcador_alvo.visible = false
	await get_tree().create_timer(1.1).timeout
	if is_inside_tree():
		_iniciar_etapa(proxima_etapa)

func _congelar_aliado_treino() -> void:
	var comp := _obter_congelamento(aliado_treino)
	if comp:
		comp.congelar()

func _ativar_ator(ator: CharacterBody3D, posicao_local: Vector3) -> void:
	if not is_instance_valid(ator):
		return
	ator.position = posicao_local
	ator.visible = true
	ator.process_mode = Node.PROCESS_MODE_INHERIT
	var colisor := ator.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if colisor:
		colisor.disabled = false

func _desativar_ator(ator: CharacterBody3D) -> void:
	if not is_instance_valid(ator):
		return
	ator.visible = false
	ator.process_mode = Node.PROCESS_MODE_DISABLED
	var colisor := ator.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if colisor:
		colisor.disabled = true

func _ativar_bandeira_treino() -> void:
	if not is_instance_valid(flag_treino) or not is_instance_valid(gerenciador_bandeira):
		return
	if flag_treino.get_parent() == bandeira_reserva:
		bandeira_reserva.remove_child(flag_treino)
		gerenciador_bandeira.add_child(flag_treino)
	flag_treino.position = Vector3(1.58, 8.68, -14.0)
	flag_treino.visible = true
	if flag_treino is RigidBody3D:
		var corpo := flag_treino as RigidBody3D
		corpo.freeze = true
		corpo.lock_rotation = true
		corpo.linear_velocity = Vector3.ZERO
		corpo.angular_velocity = Vector3.ZERO
		corpo.rotation = Vector3.ZERO

func _manter_adversario_inofensivo() -> void:
	var comp := _obter_congelamento(adversario_treino)
	if comp:
		comp.tempo_restante_recarga = 999.0

func _garantir_seguranca_jogador(delta: float) -> void:
	var comp := _obter_congelamento(jogador)
	if comp and comp.esta_congelado:
		tempo_congelado_jogador += delta
		if tempo_congelado_jogador >= 1.2:
			var anim := jogador.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if anim and anim.has_animation("Toque"):
				anim.play("Toque")
				anim.seek(0.0, true)
			comp.descongelar()
			tempo_congelado_jogador = 0.0
	else:
		tempo_congelado_jogador = 0.0

func _obter_congelamento(no: Node) -> Congelamento:
	if not is_instance_valid(no):
		return null
	return no.get_node_or_null("Congelamento") as Congelamento

func _obter_bandeira_carregada() -> Node3D:
	if not is_instance_valid(jogador):
		return null
	if jogador.has_meta("bandeira_carregada"):
		var meta_b = jogador.get_meta("bandeira_carregada")
		if is_instance_valid(meta_b) and meta_b is Node3D:
			return meta_b as Node3D
	var prop_b = jogador.get("bandeira_carregada")
	if is_instance_valid(prop_b) and prop_b is Node3D:
		return prop_b as Node3D
	return null

func _obter_posicao_chao_bandeira() -> Vector3:
	if not is_instance_valid(flag_treino):
		return Vector3(0.0, 0.22, -14.0)
	var colisor := flag_treino.find_child("CollisionShape3D", false, false) as Node3D
	var pos := colisor.global_position if is_instance_valid(colisor) else flag_treino.global_position
	return Vector3(pos.x, 0.22, pos.z)

func _resetar_recarga_interacao() -> void:
	if not is_instance_valid(jogador):
		return
	var area := jogador.get_node_or_null("AreaInteracao")
	if area and area.get("_tempo_restante_recarga") != null:
		area.set("_tempo_restante_recarga", 0.0)

func _posicionar_marcador(posicao: Vector3) -> void:
	marcador_alvo.position = posicao
	marcador_alvo.visible = true

func _animar_marcador(delta: float) -> void:
	if not marcador_alvo.visible:
		return
	marcador_alvo.rotate_y(delta * 2.2)
	var pulso := 1.0 + 0.1 * sin(Time.get_ticks_msec() * 0.005)
	marcador_alvo.scale = Vector3(pulso, 1.0, pulso)

func _ir_para_partida() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	get_tree().root.set_meta("pular_menu_inicial", true)
	get_tree().change_scene_to_file(cena_principal)

func _repetir_tutorial() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	get_tree().reload_current_scene()

func _voltar_ao_menu() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	if get_tree().root.has_meta("pular_menu_inicial"):
		get_tree().root.remove_meta("pular_menu_inicial")
	get_tree().change_scene_to_file(cena_principal)
