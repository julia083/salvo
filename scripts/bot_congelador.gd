extends Node

@export var distancia_congelar: float = 1.8

var _personagem: CharacterBody3D = null

func _ready() -> void:
	_personagem = get_parent() as CharacterBody3D
	if not is_instance_valid(_personagem):
		push_warning("BotCongelador precisa ser filho de um CharacterBody3D.")

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_personagem):
		return
	if _personagem.has_meta("congelado") and bool(_personagem.get_meta("congelado")):
		return
	if _personagem.has_method("get") and bool(_personagem.get("_acao_em_andamento")):
		return
	if not ControleCongelamento.pode_congelar(_personagem):
		return

	var meu_time := _obter_time_no(_personagem)
	if meu_time == "":
		return
	var grupo_alvo := "time_b" if meu_time == "time_a" else "time_a"

	var alvo_mais_proximo: Node3D = null
	var menor_distancia := distancia_congelar
	for alvo in get_tree().get_nodes_in_group(grupo_alvo):
		if not (alvo is Node3D) or alvo == _personagem:
			continue
		var personagem := alvo as Node3D
		if not _no_esta_no_proprio_territorio(personagem, meu_time):
			continue
		if absf(personagem.global_position.y - _personagem.global_position.y) > 2.2:
			continue
		var componente := personagem.get_node_or_null("Congelamento") as Congelamento
		if not componente or componente.esta_congelado or componente.tempo_imunidade > 0.0:
			continue
		var diferenca := personagem.global_position - _personagem.global_position
		var distancia := Vector2(diferenca.x, diferenca.z).length()
		if distancia <= menor_distancia:
			menor_distancia = distancia
			alvo_mais_proximo = personagem

	if is_instance_valid(alvo_mais_proximo):
		var componente_alvo := alvo_mais_proximo.get_node_or_null("Congelamento") as Congelamento
		if componente_alvo:
			if not ControleCongelamento.iniciar_tentativa(_personagem):
				return
			if _personagem.has_method("_executar_acao_antes"):
				_personagem.call("_executar_acao_antes", "Toque", Callable(self, "_finalizar_congelamento").bind(alvo_mais_proximo, componente_alvo, meu_time))
			else:
				if _personagem.has_method("_tocar_animacao_acao"):
					_personagem.call("_tocar_animacao_acao", "Toque")
				_finalizar_congelamento(alvo_mais_proximo, componente_alvo, meu_time)

func _finalizar_congelamento(alvo: Node3D, componente: Congelamento, meu_time: String) -> void:
	if not is_instance_valid(_personagem):
		return
	if not is_instance_valid(alvo) or not is_instance_valid(componente):
		ControleCongelamento.cancelar_tentativa(_personagem)
		return
	if not _no_esta_no_proprio_territorio(alvo, meu_time):
		ControleCongelamento.cancelar_tentativa(_personagem)
		return
	ControleCongelamento.finalizar_tentativa(_personagem, alvo, componente)

func _no_esta_no_proprio_territorio(no: Node3D, meu_time: String) -> bool:
	if not is_instance_valid(no):
		return false
	if meu_time == "time_a":
		return no.global_position.z >= 0.0
	if meu_time == "time_b":
		return no.global_position.z <= 0.0
	return false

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
