extends "res://scripts/habilidades/habilidade_base.gd"

const ALCANCE: float = 6.0
const EFEITO := preload("res://scripts/habilidades/area_descongelante.gd")

func ativar(contexto: Dictionary) -> bool:
	if not is_instance_valid(personagem) or not personagem.is_inside_tree():
		return false
	var destino: Vector3
	if contexto.has("destino"):
		destino = contexto["destino"]
	else:
		var camera := personagem.get_viewport().get_camera_3d()
		if not camera:
			return false
		var origem := camera.global_position
		var frente := -camera.global_basis.z
		var consulta := PhysicsRayQueryParameters3D.create(origem, origem + frente * 100.0, 1)
		consulta.exclude = [personagem.get_rid()]
		var acerto := personagem.get_world_3d().direct_space_state.intersect_ray(consulta)
		destino = acerto["position"] if not acerto.is_empty() else personagem.global_position + frente * ALCANCE
	var deslocamento := destino - personagem.global_position
	deslocamento.y = 0.0
	if deslocamento.length() > ALCANCE:
		deslocamento = deslocamento.normalized() * ALCANCE
	var ponto := personagem.global_position + deslocamento
	var consulta_chao := PhysicsRayQueryParameters3D.create(ponto + Vector3.UP * 10.0, ponto - Vector3.UP * 20.0, 1)
	consulta_chao.exclude = [personagem.get_rid()]
	var chao := personagem.get_world_3d().direct_space_state.intersect_ray(consulta_chao)
	if chao.is_empty():
		return false
	destino = chao["position"]
	var efeito = EFEITO.new()
	efeito.configurar(personagem.global_position + Vector3.UP * 1.1, destino)
	personagem.get_tree().current_scene.add_child(efeito)
	return true

func contexto_automatico() -> Dictionary:
	if not is_instance_valid(personagem):
		return {}
	var grupo := "time_a" if personagem.is_in_group("time_a") else "time_b"
	var melhor: Node3D = null
	var menor := INF
	for alvo in personagem.get_tree().get_nodes_in_group(grupo):
		if alvo == personagem or not (alvo is Node3D):
			continue
		var congelamento := alvo.get_node_or_null("Congelamento") as Congelamento
		if not congelamento or not congelamento.esta_congelado:
			continue
		var diferenca: Vector3 = alvo.global_position - personagem.global_position
		diferenca.y = 0.0
		var distancia := diferenca.length()
		if distancia < menor and distancia <= ALCANCE + 3.5:
			menor = distancia
			melhor = alvo
	if is_instance_valid(melhor):
		return {"destino": melhor.global_position}
	return {}
