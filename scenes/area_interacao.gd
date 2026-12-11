extends Area3D

@export var personagem_alvo: Node3D = null
@export var distancia_pegar_bandeira: float = 1.6
@export var distancia_interagir: float = 1.8
@export var altura_bandeira_carregada: float = 0.7
@export var tempo_recarga_congelar: float = 5.0
@export var imunidade_pos_descongelar: float = 1.0

var _personagem: Node3D = null
var _bandeira_carregada: Node3D = null
var _offset_visual_bandeira: Vector3 = Vector3.ZERO
var _tempo_restante_recarga: float = 0.0
var _ultimo_z_personagem: float = 0.0
var _tem_posicao_anterior: bool = false
var _acao_em_andamento: bool = false

func _ready() -> void:
	_resolver_personagem()
	_atualizar_referencia_posicao_personagem()
	_preparar_bandeiras()

func _process(delta: float) -> void:
	if _tempo_restante_recarga > 0.0:
		_tempo_restante_recarga = maxf(0.0, _tempo_restante_recarga - delta)
	_verificar_captura_ao_cruzar_linha()

	if is_instance_valid(_bandeira_carregada):
		_atualizar_posicao_bandeira_na_mao()

func _verificar_captura_ao_cruzar_linha() -> void:
	if not is_instance_valid(_personagem):
		_resolver_personagem()
	if not is_instance_valid(_personagem):
		return

	var z_atual := _personagem.global_position.z
	if _tem_posicao_anterior and is_instance_valid(_bandeira_carregada):
		if _ultimo_z_personagem < 0.0 and z_atual >= 0.0:
			_capturar_bandeira_carregada()
	_ultimo_z_personagem = z_atual
	_tem_posicao_anterior = true

func _atualizar_referencia_posicao_personagem() -> void:
	if is_instance_valid(_personagem):
		_ultimo_z_personagem = _personagem.global_position.z
		_tem_posicao_anterior = true

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return

	if event.is_action_pressed("interagir"):
		_resolver_personagem()
		if not is_instance_valid(_personagem):
			return
		if _personagem.has_meta("congelado") and bool(_personagem.get_meta("congelado")):
			return
		_executar_interacao()
		get_viewport().set_input_as_handled()

func _resolver_personagem() -> void:
	if is_instance_valid(personagem_alvo):
		_personagem = personagem_alvo
		return

	var pai := get_parent()
	if pai is Node3D and (pai is CharacterBody3D or pai.find_child("Congelamento", false, false) != null):
		_personagem = pai as Node3D
		return

	# Fallback caso o Area3D esteja solto ou em outro nó da cena
	for corpo in get_overlapping_bodies():
		if corpo is CharacterBody3D:
			_personagem = corpo as Node3D
			return

func _preparar_bandeiras() -> void:
	var bandeiras := get_tree().root.find_child("bandeira", true, false)
	if not bandeiras:
		return

	for bandeira in bandeiras.get_children():
		if bandeira.name in ["flag4", "flag5", "flag6"] and bandeira is RigidBody3D:
			bandeira.freeze = true
			bandeira.lock_rotation = true

func _executar_interacao() -> void:
	if is_instance_valid(_bandeira_carregada) and _personagem.global_position.z < 0.0:
		if _tentar_descongelar_aliado() or _tentar_congelar_inimigo():
			return
		soltar_bandeira()
		return
	if _tentar_capturar_ou_pegar_bandeira():
		return
	if _tentar_descongelar_aliado():
		return
	_tentar_congelar_inimigo()

func _tentar_capturar_ou_pegar_bandeira() -> bool:
	if is_instance_valid(_bandeira_carregada):
		# Linha central: lado aliado em z >= 0.0.
		if _personagem.global_position.z >= 0.0:
			_capturar_bandeira_carregada()
			return true
		# Fora do lado aliado, interagir solta a bandeira no local atual.
		soltar_bandeira()
		return true

	var bandeiras := get_tree().root.find_child("bandeira", true, false)
	if not bandeiras:
		return false

	var melhor_bandeira: Node3D = null
	var menor_distancia := distancia_pegar_bandeira

	for bandeira in bandeiras.get_children():
		if not (bandeira is Node3D) or bandeira.name not in ["flag4", "flag5", "flag6"]:
			continue
		var no_bandeira := bandeira as Node3D
		if no_bandeira.has_meta("capturada") and bool(no_bandeira.get_meta("capturada")):
			continue
		var carregada_por = no_bandeira.get_meta("carregada_por") if no_bandeira.has_meta("carregada_por") else null
		if is_instance_valid(carregada_por):
			continue
		var reservada_por = no_bandeira.get_meta("reservada_por") if no_bandeira.has_meta("reservada_por") else null
		if is_instance_valid(reservada_por) and reservada_por != _personagem:
			continue
		var colisor := no_bandeira.find_child("CollisionShape3D", false, false) as Node3D
		var pos := colisor.global_position if colisor else no_bandeira.global_position

		var dentro_area := _no_esta_na_area(no_bandeira)
		var dist := Vector2(_personagem.global_position.x - pos.x, _personagem.global_position.z - pos.z).length()
		if dentro_area or dist <= menor_distancia:
			if dist < menor_distancia:
				menor_distancia = dist
			melhor_bandeira = no_bandeira

	if melhor_bandeira:
		_pegar_bandeira(melhor_bandeira)
		return true

	return false

func _capturar_bandeira_carregada() -> void:
	if not is_instance_valid(_bandeira_carregada):
		_bandeira_carregada = null
		return

	var bandeira := _bandeira_carregada
	_bandeira_carregada = null
	if bandeira.has_meta("carregada_por"):
		bandeira.remove_meta("carregada_por")
	var gerenciador := bandeira.get_parent()
	if gerenciador and gerenciador.has_method("capturar_bandeira"):
		gerenciador.call("capturar_bandeira", bandeira)
	else:
		bandeira.queue_free()
	_sincronizar_estado_bandeira_personagem()

func _pegar_bandeira(bandeira: Node3D) -> void:
	if _acao_em_andamento or not is_instance_valid(bandeira):
		return
	bandeira.set_meta("reservada_por", _personagem)
	_executar_acao_antes("Pegar Bandeira", Callable(self, "_finalizar_pegar_bandeira").bind(bandeira))

func _finalizar_pegar_bandeira(bandeira: Node3D) -> void:
	if not is_instance_valid(bandeira):
		return
	var colisor := bandeira.find_child("CollisionShape3D", false, false) as Node3D
	var posicao_bandeira: Vector3 = colisor.global_position if colisor else bandeira.global_position
	_bandeira_carregada = bandeira
	_bandeira_carregada.set_meta("carregada_por", _personagem)
	if bandeira.has_meta("reservada_por"):
		bandeira.remove_meta("reservada_por")
	_offset_visual_bandeira = bandeira.global_position - posicao_bandeira

	if _bandeira_carregada is RigidBody3D:
		var corpo_bandeira := _bandeira_carregada as RigidBody3D
		corpo_bandeira.freeze = true
		corpo_bandeira.linear_velocity = Vector3.ZERO
		corpo_bandeira.angular_velocity = Vector3.ZERO
		corpo_bandeira.collision_layer = 0
		corpo_bandeira.collision_mask = 0

	_sincronizar_estado_bandeira_personagem()
	_atualizar_posicao_bandeira_na_mao()

func soltar_bandeira() -> void:
	if not is_instance_valid(_bandeira_carregada):
		_bandeira_carregada = null
		_sincronizar_estado_bandeira_personagem()
		return

	var bandeira := _bandeira_carregada
	_bandeira_carregada = null
	if is_instance_valid(_personagem):
		# Mantém o deslocamento entre o corpo físico e o modelo da bandeira.
		# O nó raiz fica vários metros acima do colisor por causa do pivot do GLB.
		bandeira.global_position = _personagem.global_position + _offset_visual_bandeira
	if bandeira.has_meta("carregada_por"):
		bandeira.remove_meta("carregada_por")
	if bandeira is RigidBody3D:
		var corpo := bandeira as RigidBody3D
		corpo.freeze = true
		corpo.linear_velocity = Vector3.ZERO
		corpo.angular_velocity = Vector3.ZERO
		corpo.collision_layer = 1
		corpo.collision_mask = 1
	_sincronizar_estado_bandeira_personagem()

func _atualizar_posicao_bandeira_na_mao() -> void:
	if not is_instance_valid(_bandeira_carregada) or not is_instance_valid(_personagem):
		return
	var esqueleto := _personagem.find_child("Skeleton3D", true, false) as Skeleton3D
	if esqueleto:
		var indice_mao := esqueleto.find_bone("hand.R")
		if indice_mao >= 0:
			var pose_mao := esqueleto.get_bone_global_pose(indice_mao)
			_bandeira_carregada.global_position = esqueleto.to_global(pose_mao.origin) + _offset_visual_bandeira
			return
	_bandeira_carregada.global_position = _personagem.global_position + Vector3(0.0, altura_bandeira_carregada, 0.0) + _offset_visual_bandeira

func _sincronizar_estado_bandeira_personagem() -> void:
	if not is_instance_valid(_personagem):
		return
	_personagem.set_meta("bandeira_carregada", _bandeira_carregada)
	var anim := _personagem.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim:
		if is_instance_valid(_bandeira_carregada):
			var pode_iniciar_carregar := anim.current_animation not in ["Carregar Bandeira", "Pegar Bandeira", "Toque"] or (anim.current_animation == "Pegar Bandeira" and not anim.is_playing())
			if anim.has_animation("Carregar Bandeira") and pode_iniciar_carregar:
				anim.play("Carregar Bandeira")
		elif anim.current_animation == "Carregar Bandeira":
			anim.stop()

func _tentar_descongelar_aliado() -> bool:
	var meu_time := _obter_time_no(_personagem)
	if meu_time == "":
		return false

	var alvo: Node3D = null
	var menor_dist := distancia_interagir

	for grupo in ["time_a", "time_b"]:
		for no in get_tree().get_nodes_in_group(grupo):
			if not (no is Node3D) or no == _personagem:
				continue
			var candidato := no as Node3D
			if _obter_time_no(candidato) != meu_time:
				continue
			var congelamento_candidato := _obter_componente_congelamento(candidato) as Congelamento
			var candidato_congelado := bool(candidato.get_meta("congelado")) if candidato.has_meta("congelado") else false
			if congelamento_candidato and congelamento_candidato.esta_congelado:
				candidato_congelado = true
			if not candidato_congelado:
				continue
			var diff := _personagem.global_position - candidato.global_position
			if absf(diff.y) > 2.2:
				continue
			var dist := Vector2(diff.x, diff.z).length()
			if _no_esta_na_area(candidato) or dist <= menor_dist:
				if dist < menor_dist:
					menor_dist = dist
				alvo = candidato

	if not alvo:
		return false

	var cong_alvo := _obter_componente_congelamento(alvo) as Congelamento
	if cong_alvo:
		cong_alvo.imunidade_pos_descongelar = imunidade_pos_descongelar
		_executar_acao_antes("Toque", Callable(self, "_finalizar_descongelamento").bind(alvo, cong_alvo))
	else:
		_executar_acao_antes("Toque", Callable(self, "_finalizar_descongelamento").bind(alvo, null))
	return true

func _tentar_congelar_inimigo() -> bool:
	if _tempo_restante_recarga > 0.0:
		return false
	var meu_time := _obter_time_no(_personagem)
	if meu_time == "":
		return false
	if not _no_esta_no_proprio_territorio(_personagem, meu_time):
		return false

	var alvo: Node3D = null
	var menor_dist := distancia_interagir
	for grupo in ["time_a", "time_b"]:
		for no in get_tree().get_nodes_in_group(grupo):
			if not (no is Node3D) or no == _personagem:
				continue
			var candidato := no as Node3D
			if _obter_time_no(candidato) == meu_time:
				continue
			if not _no_esta_no_proprio_territorio(candidato, meu_time):
				continue
			var congelamento_candidato := _obter_componente_congelamento(candidato) as Congelamento
			var candidato_congelado := bool(candidato.get_meta("congelado")) if candidato.has_meta("congelado") else false
			if congelamento_candidato and congelamento_candidato.esta_congelado:
				candidato_congelado = true
			if candidato_congelado:
				continue
			var imune := bool(candidato.get_meta("imune_congelamento")) if candidato.has_meta("imune_congelamento") else false
			if congelamento_candidato and congelamento_candidato.tempo_imunidade > 0.0:
				imune = true
			if imune:
				continue
			var diff := _personagem.global_position - candidato.global_position
			if absf(diff.y) > 2.2:
				continue
			var dist := Vector2(diff.x, diff.z).length()
			if _no_esta_na_area(candidato) or dist <= menor_dist:
				if dist < menor_dist:
					menor_dist = dist
				alvo = candidato

	if not alvo:
		return false

	var cong_alvo := _obter_componente_congelamento(alvo) as Congelamento
	if cong_alvo:
		_executar_acao_antes("Toque", Callable(self, "_finalizar_congelamento").bind(alvo, cong_alvo))
	else:
		_executar_acao_antes("Toque", Callable(self, "_finalizar_congelamento").bind(alvo, null))
	_tempo_restante_recarga = tempo_recarga_congelar
	return true

func _executar_acao_antes(nome: String, callback: Callable) -> void:
	if _acao_em_andamento:
		return
	_acao_em_andamento = true
	var anim: AnimationPlayer = null
	if is_instance_valid(_personagem):
		anim = _personagem.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim and anim.has_animation(nome):
		anim.play(nome)
		anim.seek(0.0, true)
		if anim.is_playing():
			await anim.animation_finished
	_acao_em_andamento = false
	if callback.is_valid():
		callback.call()

func _finalizar_descongelamento(alvo: Node3D, cong_alvo: Congelamento) -> void:
	if is_instance_valid(cong_alvo):
		cong_alvo.descongelar()
	if is_instance_valid(alvo):
		alvo.set_meta("congelado", false)

func _finalizar_congelamento(alvo: Node3D, cong_alvo: Congelamento) -> void:
	if not is_instance_valid(_personagem) or not is_instance_valid(alvo):
		return
	var meu_time := _obter_time_no(_personagem)
	if meu_time == "" or not _no_esta_no_proprio_territorio(_personagem, meu_time) or not _no_esta_no_proprio_territorio(alvo, meu_time):
		return
	if is_instance_valid(cong_alvo):
		cong_alvo.congelar()
	else:
		alvo.set_meta("congelado", true)

func _no_esta_no_proprio_territorio(no: Node3D, meu_time: String) -> bool:
	if not is_instance_valid(no):
		return false
	if meu_time == "time_a":
		return no.global_position.z >= 0.0
	if meu_time == "time_b":
		return no.global_position.z <= 0.0
	return false

func _tocar_animacao_acao(nome: String) -> void:
	if not is_instance_valid(_personagem):
		return
	var anim := _personagem.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim and anim.has_animation(nome):
		anim.play(nome)
		anim.seek(0.0, true)

func _no_esta_na_area(no: Node3D) -> bool:
	for corpo in get_overlapping_bodies():
		if corpo == no or no.is_ancestor_of(corpo) or corpo.is_ancestor_of(no):
			return true
	for area in get_overlapping_areas():
		if area == no or no.is_ancestor_of(area) or area.is_ancestor_of(no):
			return true
	return false

func _obter_componente_congelamento(no: Node) -> Node:
	for filho in no.get_children():
		if filho.get_script() != null and filho.get_script().resource_path.ends_with("congelamento.gd"):
			return filho
		if filho.name == "Congelamento":
			return filho
	return null

func _obter_time_no(no: Node) -> String:
	if no.is_in_group("time_a"):
		return "time_a"
	if no.is_in_group("time_b"):
		return "time_b"

	var equipe := no.find_child("Equipe", false, false)
	if equipe:
		var t = equipe.get("time")
		if t != null:
			return "time_a" if int(t) == 0 else "time_b"

	var pai_grupo := no.get_parent()
	if pai_grupo:
		if pai_grupo.name == "jogadores":
			return "time_a"
		if pai_grupo.name == "bots":
			return "time_b"

	return ""
