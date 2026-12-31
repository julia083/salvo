extends Node

signal recarga_alterada(em_recarga: bool, tempo_restante: float)

const HabilidadeBase := preload("res://scripts/habilidades/habilidade_base.gd")

const SCRIPTS := {
	"escudo": preload("res://scripts/habilidades/escudo.gd"),
	"dash": preload("res://scripts/habilidades/dash.gd"),
	"granada": preload("res://scripts/habilidades/granada.gd"),
}

var habilidade_id: String = ""
var em_recarga: bool = false
var tempo_restante: float = 0.0
var habilidade: HabilidadeBase
var personagem: CharacterBody3D
var controlado_pelo_player: bool = false
var pedido_player: bool = false
var direcao_anterior: Vector3 = Vector3.ZERO
var tempo_avaliacao: float = 0.0

func _ready() -> void:
	personagem = get_parent() as CharacterBody3D
	controlado_pelo_player = is_instance_valid(personagem) and personagem.name == "jogador_principal"

func equipar(id: String) -> void:
	if not SCRIPTS.has(id) or id == habilidade_id:
		return
	if is_instance_valid(habilidade):
		habilidade.encerrar()
		remove_child(habilidade)
		habilidade.queue_free()
	habilidade_id = id
	var script_habilidade: GDScript = SCRIPTS[id]
	habilidade = script_habilidade.new() as HabilidadeBase
	habilidade.name = id.capitalize()
	habilidade.configurar(self, personagem)
	add_child(habilidade)
	em_recarga = false
	tempo_restante = 0.0
	pedido_player = false
	recarga_alterada.emit(false, 0.0)

func disponivel() -> bool:
	return is_instance_valid(habilidade) and not em_recarga and is_instance_valid(personagem) and not bool(personagem.get_meta("congelado", false))

func iniciar_recarga(duracao: float) -> void:
	tempo_restante = maxf(duracao, 0.0)
	em_recarga = tempo_restante > 0.0
	recarga_alterada.emit(em_recarga, tempo_restante)

func bloquear_congelamento() -> bool:
	if disponivel():
		return habilidade.bloquear_congelamento()
	return false

func _input(event: InputEvent) -> void:
	if not controlado_pelo_player or get_tree().paused:
		return
	if event.is_action_pressed("poder"):
		pedido_player = true

func _process(delta: float) -> void:
	if not em_recarga:
		return
	tempo_restante = maxf(0.0, tempo_restante - delta)
	if tempo_restante <= 0.0:
		em_recarga = false
		recarga_alterada.emit(false, 0.0)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(personagem) or not is_instance_valid(habilidade):
		return
	if not habilidade.em_movimento():
		var movimento := Vector3(personagem.velocity.x, 0.0, personagem.velocity.z)
		if movimento.length_squared() > 0.01:
			direcao_anterior = movimento.normalized()
	habilidade.atualizar_fisica(delta)
	if controlado_pelo_player:
		if pedido_player:
			pedido_player = false
			_ativar({"direcao": _direcao_dash()})
	else:
		tempo_avaliacao -= delta
		if tempo_avaliacao <= 0.0:
			tempo_avaliacao = 0.5
			if disponivel():
				var contexto := habilidade.contexto_automatico()
				if not contexto.is_empty():
					_ativar(contexto)

func _direcao_dash() -> Vector3:
	if direcao_anterior.length_squared() > 0.01:
		return direcao_anterior
	var camera := get_viewport().get_camera_3d()
	var frente := -camera.global_basis.z if camera else -personagem.global_basis.z
	frente.y = 0.0
	return frente.normalized()

func _ativar(contexto: Dictionary) -> void:
	if not disponivel():
		return
	if habilidade.ativar(contexto):
		match habilidade_id:
			"dash":
				iniciar_recarga(10.0)
			"granada":
				iniciar_recarga(15.0)
