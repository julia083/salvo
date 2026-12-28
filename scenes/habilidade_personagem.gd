extends Node

signal recarga_alterada(em_recarga: bool, tempo_restante: float)

@export_range(0.0, 120.0, 0.5) var recarga_padrao: float = 8.0

var em_recarga: bool = false
var tempo_restante: float = 0.0

func iniciar_recarga(duracao: float = -1.0) -> void:
	var duracao_efetiva := recarga_padrao if duracao < 0.0 else duracao
	if duracao_efetiva <= 0.0:
		return
	tempo_restante = duracao_efetiva
	em_recarga = true
	recarga_alterada.emit(em_recarga, tempo_restante)

func _process(delta: float) -> void:
	if not em_recarga:
		return
	tempo_restante = maxf(0.0, tempo_restante - delta)
	if tempo_restante == 0.0:
		em_recarga = false
		recarga_alterada.emit(em_recarga, tempo_restante)
