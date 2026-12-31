extends Node3D

const RAIO: float = 4.0
const TEMPO_ARCO: float = 0.65
const TEMPO_EFEITO: float = 0.7
var origem: Vector3
var destino: Vector3
var tempo: float = 0.0
var no_chao: bool = false
var orbe: MeshInstance3D
var disco: MeshInstance3D
var material_disco: StandardMaterial3D

func configurar(inicio: Vector3, fim: Vector3) -> void:
	origem = inicio
	destino = fim

func _ready() -> void:
	global_position = origem
	orbe = MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.16
	esfera.height = 0.32
	orbe.mesh = esfera
	var material_orbe := StandardMaterial3D.new()
	material_orbe.albedo_color = Color(0.35, 0.85, 1.0)
	material_orbe.emission_enabled = true
	material_orbe.emission = Color(0.2, 0.7, 1.0)
	orbe.material_override = material_orbe
	add_child(orbe)

func _physics_process(delta: float) -> void:
	tempo += delta
	if not no_chao:
		var t := minf(tempo / TEMPO_ARCO, 1.0)
		global_position = origem.lerp(destino, t) + Vector3.UP * (4.0 * t * (1.0 - t) * 1.25)
		if t >= 1.0:
			_atingir_chao()
	else:
		var progresso := minf(tempo / TEMPO_EFEITO, 1.0)
		disco.scale = Vector3(maxf(progresso, 0.01), 1.0, maxf(progresso, 0.01))
		material_disco.albedo_color.a = 0.36 * (1.0 - progresso)
		if progresso >= 1.0:
			queue_free()

func _atingir_chao() -> void:
	no_chao = true
	tempo = 0.0
	orbe.visible = false
	global_position = destino
	for grupo in ["time_a", "time_b"]:
		for alvo in get_tree().get_nodes_in_group(grupo):
			if not (alvo is Node3D):
				continue
			var diferenca: Vector3 = alvo.global_position - destino
			if Vector2(diferenca.x, diferenca.z).length() <= RAIO and absf(diferenca.y) <= 2.5:
				var congelamento := alvo.get_node_or_null("Congelamento") as Congelamento
				if congelamento:
					congelamento.descongelar()
	disco = MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = RAIO
	cilindro.bottom_radius = RAIO
	cilindro.height = 0.035
	disco.mesh = cilindro
	disco.position.y = 0.06
	material_disco = StandardMaterial3D.new()
	material_disco.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_disco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_disco.albedo_color = Color(0.25, 0.8, 1.0, 0.36)
	disco.material_override = material_disco
	add_child(disco)
