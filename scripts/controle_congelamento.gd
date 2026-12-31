extends Node

@export var tempo_recarga: float = 5.0

var _recargas_por_personagem: Dictionary = {}
var _tentativas_por_personagem: Dictionary = {}

func _process(delta: float) -> void:
	for id in _recargas_por_personagem.keys():
		var restante: float = _recargas_por_personagem[id]
		if restante <= delta:
			_recargas_por_personagem.erase(id)
		else:
			_recargas_por_personagem[id] = restante - delta
	for id in _tentativas_por_personagem.keys():
		if not is_instance_valid(_tentativas_por_personagem[id]):
			_tentativas_por_personagem.erase(id)

func pode_congelar(personagem: Node) -> bool:
	if not is_instance_valid(personagem):
		return false
	var id := personagem.get_instance_id()
	if _tentativas_por_personagem.has(id):
		return false
	return float(_recargas_por_personagem.get(id, 0.0)) <= 0.0

func iniciar_tentativa(personagem: Node) -> bool:
	if not pode_congelar(personagem):
		return false
	_tentativas_por_personagem[personagem.get_instance_id()] = personagem
	return true

func finalizar_tentativa(personagem: Node, alvo: Node3D, componente: Congelamento) -> bool:
	if not is_instance_valid(personagem) or _tentativas_por_personagem.get(personagem.get_instance_id()) != personagem:
		return false
	var congelou := false
	if is_instance_valid(personagem) and is_instance_valid(alvo) and is_instance_valid(componente) and not componente.esta_congelado:
		congelou = componente.congelar()
		# Uma tentativa bloqueada pelo escudo também consome o toque do defensor.
		_recargas_por_personagem[personagem.get_instance_id()] = tempo_recarga
	cancelar_tentativa(personagem)
	return congelou

func cancelar_tentativa(personagem: Node) -> void:
	if is_instance_valid(personagem):
		var id := personagem.get_instance_id()
		if _tentativas_por_personagem.get(id) == personagem:
			_tentativas_por_personagem.erase(id)

func resetar_recarga(personagem: Node) -> void:
	if is_instance_valid(personagem):
		_recargas_por_personagem.erase(personagem.get_instance_id())

