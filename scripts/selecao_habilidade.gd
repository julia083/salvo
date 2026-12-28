extends Node

signal habilidade_alterada(id: String)

## Escolha mantida enquanto a partida e o menu de pausa permanecem abertos.
var habilidade_id: String = "escudo"

func selecionar(id: String) -> void:
	if id in ["escudo", "dash", "granada"]:
		habilidade_id = id
		habilidade_alterada.emit(habilidade_id)
