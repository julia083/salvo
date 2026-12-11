extends Node

@export var distancia_congelar: float = 1.8
@export var tempo_recarga: float = 5.0

var _personagem: CharacterBody3D = null
var _tempo_recarga_restante: float = 0.0

func _ready() -> void:
	_personagem = get_parent() as CharacterBody3D
	if not is_instance_valid(_personagem):
		push_warning("BotCongelador precisa ser filho de um CharacterBody3D.")

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_personagem):
		return
	if _personagem.has_meta("congelado") and bool(_personagem.get_meta("congelado")):
		return
	_tempo_recarga_restante = maxf(0.0, _tempo_recarga_restante - delta)
	if _tempo_recarga_restante > 0.0:
		return

	var alvo_mais_proximo: Node3D = null
	var menor_distancia := distancia_congelar
	for alvo in get_tree().get_nodes_in_group("time_a"):
		if not (alvo is Node3D) or alvo == _personagem:
			continue
		var personagem := alvo as Node3D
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
			if _personagem.has_method("_executar_acao_antes"):
				_personagem.call("_executar_acao_antes", "Toque", Callable(componente_alvo, "congelar"))
			else:
				if _personagem.has_method("_tocar_animacao_acao"):
					_personagem.call("_tocar_animacao_acao", "Toque")
				componente_alvo.congelar()
			_tempo_recarga_restante = tempo_recarga
