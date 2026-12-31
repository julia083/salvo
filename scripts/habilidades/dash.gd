extends "res://scripts/habilidades/habilidade_base.gd"

const DISTANCIA: float = 4.0
const DURACAO: float = 0.22
var restante: float = 0.0
var direcao: Vector3 = Vector3.ZERO
var processava_fisica: bool = true

func ativar(contexto: Dictionary) -> bool:
	if restante > 0.0 or not is_instance_valid(personagem):
		return false
	direcao = contexto.get("direcao", Vector3.ZERO)
	direcao.y = 0.0
	if direcao.length_squared() < 0.001:
		return false
	direcao = direcao.normalized()
	restante = DISTANCIA
	processava_fisica = personagem.is_physics_processing()
	personagem.set_physics_process(false)
	return true

func em_movimento() -> bool:
	return restante > 0.0

func atualizar_fisica(delta: float) -> void:
	if restante <= 0.0:
		return
	if not is_instance_valid(personagem):
		restante = 0.0
		return
	if bool(personagem.get_meta("congelado", false)):
		_finalizar()
		return
	var passo := minf(restante, DISTANCIA / DURACAO * delta)
	var z_anterior := personagem.global_position.z
	var colisao := personagem.move_and_collide(direcao * passo)
	_atualizar_bandeira(z_anterior)
	restante -= passo
	if colisao or restante <= 0.001:
		_finalizar()

func _finalizar() -> void:
	restante = 0.0
	if is_instance_valid(personagem):
		personagem.velocity.x = 0.0
		personagem.velocity.z = 0.0
		personagem.set_physics_process(processava_fisica)

func contexto_automatico() -> Dictionary:
	if not is_instance_valid(personagem):
		return {}
	var movimento := Vector3(personagem.velocity.x, 0.0, personagem.velocity.z)
	if movimento.length_squared() > 0.1:
		return {"direcao": movimento.normalized()}
	return {}

func encerrar() -> void:
	if restante > 0.0:
		_finalizar()

func _atualizar_bandeira(z_anterior: float) -> void:
	if not personagem.has_method("_atualizar_posicao_bandeira"):
		return
	var bandeira: Variant = personagem.get("bandeira_carregada")
	if not is_instance_valid(bandeira):
		return
	var positivo := bool(personagem.get("entregar_em_z_positivo"))
	var z_atual := personagem.global_position.z
	var cruzou := (z_anterior < 0.0 and z_atual >= 0.0) if positivo else (z_anterior > 0.0 and z_atual <= 0.0)
	if cruzou:
		personagem.call("_registrar_entrega", bandeira)
		personagem.set("bandeira_carregada", null)
		personagem.set("bandeira_alvo", null)
		personagem.set("estado", 0)
	else:
		personagem.call("_atualizar_posicao_bandeira")
