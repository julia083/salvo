extends "res://scripts/habilidades/habilidade_base.gd"

func bloquear_congelamento() -> bool:
	if not is_instance_valid(gestor) or not bool(gestor.call("disponivel")):
		return false
	gestor.call("iniciar_recarga", 10.0)
	return true
