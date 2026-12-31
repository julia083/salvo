extends Node

const CAMINHOS_JOGADORES := ["jogadores/jogador_principal", "jogadores/jogador_aux_1", "jogadores/jogador_aux_2"]
const CAMINHOS_BOTS := ["bots/bot1", "bots/bot2", "bots/bot3"]
const PODERES := ["escudo", "dash", "granada"]

func _ready() -> void:
	SelecaoHabilidade.habilidade_alterada.connect(_distribuir)
	_distribuir(SelecaoHabilidade.habilidade_id)

func _distribuir(id: String) -> void:
	var poderes_jogadores: Array[String] = [id]
	for poder in PODERES:
		if poder != id:
			poderes_jogadores.append(poder)
	for i in range(CAMINHOS_JOGADORES.size()):
		var gestor := get_parent().get_node_or_null(CAMINHOS_JOGADORES[i] + "/Habilidades")
		if gestor:
			gestor.call("equipar", poderes_jogadores[i])
	for i in range(CAMINHOS_BOTS.size()):
		var gestor := get_parent().get_node_or_null(CAMINHOS_BOTS[i] + "/Habilidades")
		if gestor:
			gestor.call("equipar", PODERES[i])
