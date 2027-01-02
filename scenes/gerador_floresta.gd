extends Node3D

@export var tree_meshes: Array[Mesh] = [
	preload("res://OBJ/mesh/tree_032.res")
]

@export_group("Configurações de Geração")
@export var quantidade_por_arvore: int = 100
@export var area_tamanho: Vector2 = Vector2(100.0, 100.0) # Largura (X) e Profundidade (Z)
@export var escala_minima: float = 0.8
@export var escala_maxima: float = 1.4

@export_group("Área Sem Árvores (Areia)")
@export var centro_campo: Vector2 = Vector2(0.0, 0.0) # Centro da areia (X, Y) relativo a este nó
@export var tamanho_campo: Vector2 = Vector2(40.0, 25.0) # Largura (X) e Laergura (Y) da areia

func _ready() -> void:
	gerar_floresta()

func gerar_floresta() -> void:
	if tree_meshes.is_empty():
		push_warning("Nenhuma malha de árvore configurada em 'Tree Meshes'!")
		return
	
	for i in range(tree_meshes.size()):
		var mesh_atual: Mesh = tree_meshes[i]
		if mesh_atual == null:
			continue
		
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Floresta_Tipo_" + str(i)
		
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh_atual
		multimesh.instance_count = quantidade_por_arvore
		
		for j in range(quantidade_por_arvore):
			var pos := sortear_posicao_valida()
			var rotacao := Basis(Vector3.UP, randf() * TAU)
			var escala_valor := randf_range(escala_minima, escala_maxima)
			var basis := rotacao.scaled(Vector3.ONE * escala_valor)
			
			multimesh.set_instance_transform(j, Transform3D(basis, pos))
		
		mmi.multimesh = multimesh
		add_child(mmi)

func sortear_posicao_valida() -> Vector3:
	var metade_campo := tamanho_campo / 2.0
	
	# Tenta até 50 vezes achar um ponto fora da areia (evita travar o jogo)
	for tentativa in range(5):
		var pos_x := randf_range(-area_tamanho.x / 1.0, area_tamanho.x / 1.0)
		var pos_z := randf_range(-area_tamanho.y / 1.0, area_tamanho.y / 1.0)
		
		var dentro_x: bool = abs(pos_x - centro_campo.x) < metade_campo.x
		var dentro_z: bool = abs(pos_z - centro_campo.y) < metade_campo.y
		
		# Se não estiver dentro do retângulo da areia, retorna essa posição
		if not (dentro_x and dentro_z):
			return Vector3(pos_x, 0.0, pos_z)
	
	# Fallback caso a clareira seja grande demais
	return Vector3(area_tamanho.x / 2.0, 0.0, area_tamanho.y / 2.0)
