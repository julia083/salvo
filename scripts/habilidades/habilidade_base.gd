extends Node

var gestor: Node
var personagem: CharacterBody3D

func configurar(novo_gestor: Node, novo_personagem: CharacterBody3D) -> void:
	gestor = novo_gestor
	personagem = novo_personagem

func ativar(_contexto: Dictionary) -> bool:
	return false

func bloquear_congelamento() -> bool:
	return false

func atualizar_fisica(_delta: float) -> void:
	pass

func em_movimento() -> bool:
	return false

func contexto_automatico() -> Dictionary:
	return {}

func encerrar() -> void:
	pass
