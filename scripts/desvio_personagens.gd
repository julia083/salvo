class_name DesvioPersonagens
extends RefCounted

const RAIO_DESVIO: float = 1.55
const FORCA_DESVIO: float = 1.25

static func aplicar(personagem: CharacterBody3D) -> void:
	if not is_instance_valid(personagem):
		return
	var velocidade_atual := Vector3(personagem.velocity.x, 0.0, personagem.velocity.z)
	if velocidade_atual.length_squared() <= 0.01:
		return

	var direcao := velocidade_atual.normalized()
	var desvio := Vector3.ZERO
	for grupo in ["time_a", "time_b"]:
		for outro in personagem.get_tree().get_nodes_in_group(grupo):
			if not (outro is CharacterBody3D) or outro == personagem:
				continue
			var outro_personagem := outro as CharacterBody3D
			var afastamento := personagem.global_position - outro_personagem.global_position
			afastamento.y = 0.0
			var distancia := afastamento.length()
			if distancia >= RAIO_DESVIO:
				continue

			var proximidade := 1.0 - distancia / RAIO_DESVIO
			var velocidade_outro := Vector3(outro_personagem.velocity.x, 0.0, outro_personagem.velocity.z)
			var frente_a_frente := velocidade_outro.length_squared() > 0.01 and direcao.dot(velocidade_outro.normalized()) < -0.4
			var lado: float
			if frente_a_frente:
				lado = 1.0
			elif distancia > 0.01:
				var lado_relativo := direcao.cross(afastamento).y
				lado = -signf(lado_relativo) if absf(lado_relativo) > 0.05 else (1.0 if personagem.get_instance_id() < outro.get_instance_id() else -1.0)
			else:
				lado = 1.0 if personagem.get_instance_id() < outro.get_instance_id() else -1.0
			var lateral := Vector3(-direcao.z, 0.0, direcao.x) * lado
			if distancia > 0.01:
				desvio += afastamento.normalized() * proximidade
			desvio += lateral * proximidade

	if desvio.length_squared() <= 0.001:
		return
	var direcao_ajustada := (direcao + desvio * FORCA_DESVIO).normalized()
	personagem.velocity.x = direcao_ajustada.x * velocidade_atual.length()
	personagem.velocity.z = direcao_ajustada.z * velocidade_atual.length()
