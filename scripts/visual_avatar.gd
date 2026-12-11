extends Node

const BANCO_ANIMACOES: PackedScene = preload("res://modelsp/avatar blender animaçoes finais.glb")


func _ready() -> void:
	call_deferred("_instalar_animacoes")


func _instalar_animacoes() -> void:
	var avatar := get_parent() as Node3D
	if avatar == null:
		push_error("VisualAvatar precisa ser filho do avatar.")
		return

	var esqueleto := avatar.get_node_or_null("Rig_Personagem/Skeleton3D") as Skeleton3D
	var animator := avatar.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if esqueleto == null or animator == null:
		push_error("O avatar precisa conter Rig_Personagem/Skeleton3D e AnimationPlayer.")
		return

	var banco := BANCO_ANIMACOES.instantiate() as Node3D
	if banco == null:
		push_error("Não foi possível abrir o arquivo das novas animações.")
		return
	var animator_banco := banco.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if animator_banco == null:
		push_error("O arquivo de animações não contém AnimationPlayer.")
		banco.free()
		return

	animator.root_node = NodePath("..")
	if not animator.has_animation_library(""):
		animator.add_animation_library("", AnimationLibrary.new())
	var biblioteca := animator.get_animation_library("")
	for nome_antigo in biblioteca.get_animation_list():
		biblioteca.remove_animation(nome_antigo)

	var clipes := {
		"Andar": "Andar",
		"Carregar Bandeira.001": "Carregar Bandeira",
		"Parado": "Parado",
		"Pegar Bandeira": "Pegar Bandeira",
		"Toque": "Toque",
	}
	for nome_origem in clipes:
		if not animator_banco.has_animation(nome_origem):
			push_error("A animação '%s' não existe no arquivo novo." % nome_origem)
			continue

		var animacao := animator_banco.get_animation(nome_origem).duplicate(true) as Animation
		if nome_origem in ["Andar", "Carregar Bandeira.001", "Parado"]:
			animacao.loop_mode = Animation.LOOP_LINEAR
		else:
			animacao.loop_mode = Animation.LOOP_NONE
		for indice in range(animacao.get_track_count() - 1, -1, -1):
			var caminho := animacao.track_get_path(indice)
			if caminho.get_name_count() != 2 or caminho.get_name(0) != "Rig_Personagem" or caminho.get_name(1) != "Skeleton3D" or caminho.get_subname_count() != 1:
				animacao.remove_track(indice)
				continue
			if esqueleto.find_bone(caminho.get_subname(0)) == -1:
				animacao.remove_track(indice)

		biblioteca.add_animation(clipes[nome_origem], animacao)

	if animator.has_animation("Parado") and not animator.is_playing():
		animator.play("Parado")
	banco.free()
