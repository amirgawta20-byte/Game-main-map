@tool
extends Node3D
## Procedural preview soldier with a real AnimationPlayer idle.
## The game replaces it by calling attach_external_rig() with the existing rigged soldier.
## This node does not replace the gameplay character controller.

const CAMO := Color(0.27, 0.34, 0.2)
const CAMO_DARK := Color(0.13, 0.16, 0.1)
const VEST := Color(0.14, 0.15, 0.12)
const SKIN := Color(0.42, 0.28, 0.19)
const BOOT := Color(0.07, 0.06, 0.05)
const METAL := Color(0.16, 0.16, 0.15)
const GREEN := Color(0.07, 0.48, 0.22)
const WHITE := Color(0.92, 0.92, 0.9)

func _ready() -> void:
	if $Soldier.get_child_count() == 0:
		_build_soldier()
	_ensure_animation()
	var cam := $Camera3D as Camera3D
	cam.position = Vector3(0.62, 1.36, 2.4)
	cam.look_at(Vector3(0.0, 1.12, 0.05))
	if not Engine.is_editor_hint():
		$AnimationPlayer.play("preview/idle")
	var ground := $Ground as CSGBox3D
	if ground.material == null:
		var dirt := StandardMaterial3D.new()
		dirt.albedo_color = Color(0.16, 0.13, 0.09)
		dirt.roughness = 0.94
		ground.material = dirt

func attach_external_rig(rig: Node3D) -> void:
	var mount := $ExternalRigMount
	for child in mount.get_children():
		child.queue_free()
	mount.add_child(rig)
	$Soldier.visible = false

func _build_soldier() -> void:
	var camo := _mat(CAMO, 0.72)
	var dark := _mat(CAMO_DARK, 0.8)
	var vest := _mat(VEST, 0.65)
	var skin := _mat(SKIN, 0.55)
	var boot := _mat(BOOT, 0.4)
	var metal := _mat(METAL, 0.35, 0.55)
	var glass := _mat(Color(0.5, 0.62, 0.7, 0.45), 0.05, 0.1)
	var green := _mat(GREEN, 0.5)
	var white := _mat(WHITE, 0.45)
	var soldier := $Soldier
	var pelvis := _bone(soldier, "Pelvis", Vector3(0, 0.98, 0))
	_mesh(pelvis, "Hips", CapsuleMesh.new(), camo, Vector3(0, 0.02, 0)).mesh.radius = 0.16
	pelvis.get_node("Hips").mesh.height = 0.28
	var thigh_l := _limb(pelvis, "ThighL", Vector3(-0.1, -0.05, 0), camo, 0.08, 0.42)
	_limb(thigh_l, "ShinL", Vector3(0, -0.4, 0.02), dark, 0.07, 0.4)
	_mesh(thigh_l.get_node("ShinL"), "BootL", _box(0.1, 0.08, 0.18), boot, Vector3(0, -0.24, 0.04))
	var thigh_r := _limb(pelvis, "ThighR", Vector3(0.1, -0.05, 0), camo, 0.08, 0.42)
	_limb(thigh_r, "ShinR", Vector3(0, -0.4, 0.02), dark, 0.07, 0.4)
	_mesh(thigh_r.get_node("ShinR"), "BootR", _box(0.1, 0.08, 0.18), boot, Vector3(0, -0.24, 0.04))
	var spine := _bone(pelvis, "Spine", Vector3(0, 0.16, 0))
	var torso := _mesh(spine, "Torso", CapsuleMesh.new(), camo, Vector3(0, 0.16, 0))
	torso.mesh.radius = 0.18
	torso.mesh.height = 0.42
	var chest := _bone(spine, "Chest", Vector3(0, 0.28, 0))
	_mesh(chest, "Vest", _box(0.34, 0.28, 0.18), vest, Vector3(0, 0.02, 0.04))
	_mesh(chest, "Plate", _box(0.16, 0.18, 0.04), dark, Vector3(0, 0.02, 0.14))
	_mesh(chest, "PatchL", _box(0.06, 0.035, 0.01), green, Vector3(-0.2, 0.08, 0.08))
	_mesh(chest, "PatchR", _box(0.06, 0.035, 0.01), white, Vector3(0.2, 0.08, 0.08))
	var head := _bone(chest, "Head", Vector3(0, 0.26, 0))
	var skull := _mesh(head, "Skull", SphereMesh.new(), skin, Vector3(0, 0.02, 0.01))
	skull.mesh.radius = 0.11
	skull.mesh.height = 0.22
	_mesh(head, "Helmet", SphereMesh.new(), camo, Vector3(0, 0.06, 0)).mesh.radius = 0.125
	head.get_node("Helmet").mesh.height = 0.18
	_mesh(head, "Glasses", _box(0.16, 0.035, 0.04), glass, Vector3(0, 0.02, 0.1))
	var arm_l := _limb(chest, "ArmL", Vector3(-0.24, 0.02, 0), camo, 0.055, 0.28)
	arm_l.rotation_degrees = Vector3(18, 0, 12)
	var fore_l := _limb(arm_l, "ForeL", Vector3(0, -0.26, 0.02), skin, 0.045, 0.26)
	fore_l.rotation_degrees = Vector3(-20, 0, 0)
	var arm_r := _limb(chest, "ArmR", Vector3(0.24, -0.02, 0.02), camo, 0.055, 0.28)
	arm_r.rotation_degrees = Vector3(48, -8, -16)
	var fore_r := _limb(arm_r, "ForeR", Vector3(0.02, -0.24, 0.06), skin, 0.045, 0.24)
	fore_r.rotation_degrees = Vector3(-30, 0, 0)
	var rifle := _bone(fore_r, "Rifle", Vector3(0.02, -0.12, 0.08))
	_mesh(rifle, "Body", _box(0.05, 0.08, 0.46), metal, Vector3(0, 0, 0.05))
	_mesh(rifle, "Mag", _box(0.04, 0.12, 0.05), dark, Vector3(0, -0.08, 0.02))
	_mesh(rifle, "Barrel", _box(0.02, 0.02, 0.28), metal, Vector3(0, 0.02, 0.32))
	# Flag beside the soldier, swayed by the same animation player.
	var pole := _bone(soldier, "FlagPole", Vector3(-0.85, 0, 0.15))
	_mesh(pole, "Pole", _box(0.03, 1.7, 0.03), metal, Vector3(0, 0.85, 0))
	var cloth := _bone(pole, "Flag", Vector3(0.22, 1.45, 0))
	_mesh(cloth, "GreenA", _box(0.16, 0.28, 0.01), green, Vector3(-0.16, 0, 0))
	_mesh(cloth, "White", _box(0.16, 0.28, 0.01), white, Vector3(0, 0, 0))
	_mesh(cloth, "GreenB", _box(0.16, 0.28, 0.01), green, Vector3(0.16, 0, 0))
	var dust := CPUParticles3D.new()
	dust.name = "Dust"
	dust.amount = 28
	dust.lifetime = 3.5
	dust.preprocess = 2.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(1.4, 0.2, 1.2)
	dust.direction = Vector3(0.2, 0.4, 0.1)
	dust.spread = 40
	dust.gravity = Vector3(0, 0.15, 0)
	dust.position = Vector3(0, 0.2, 0)
	var speck := SphereMesh.new()
	speck.radius = 0.012
	speck.height = 0.024
	dust.mesh = speck
	soldier.add_child(dust)
	_own(dust)

func _ensure_animation() -> void:
	var player := $AnimationPlayer as AnimationPlayer
	if player.has_animation("preview/idle"):
		return
	var anim := Animation.new()
	anim.length = 3.2
	anim.loop_mode = Animation.LOOP_LINEAR
	_track(anim, "Soldier/Pelvis:position", [0.0, 1.6, 3.2], [Vector3(0, 0.98, 0), Vector3(0.03, 1.0, 0), Vector3(0, 0.98, 0)])
	_track(anim, "Soldier/Pelvis:rotation_degrees", [0.0, 1.6, 3.2], [Vector3(0, -4, 0), Vector3(0, 4, 0), Vector3(0, -4, 0)])
	_track(anim, "Soldier/Pelvis/Spine:rotation_degrees", [0.0, 1.0, 2.1, 3.2], [Vector3(2, 0, 0), Vector3(5, 0, 1), Vector3(2, 0, -1), Vector3(2, 0, 0)])
	_track(anim, "Soldier/Pelvis/Spine/Chest/Head:rotation_degrees", [0.0, 1.6, 3.2], [Vector3(-2, 6, 0), Vector3(2, -4, 0), Vector3(-2, 6, 0)])
	_track(anim, "Soldier/Pelvis/Spine/Chest/ArmR:rotation_degrees", [0.0, 1.6, 3.2], [Vector3(48, -8, -16), Vector3(52, -6, -14), Vector3(48, -8, -16)])
	_track(anim, "Soldier/FlagPole/Flag:rotation_degrees", [0.0, 0.8, 1.6, 2.4, 3.2], [Vector3(0, 0, 0), Vector3(0, 8, 2), Vector3(0, -6, -1), Vector3(0, 7, 1), Vector3(0, 0, 0)])
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", anim)
	player.add_animation_library("preview", lib)

func _track(anim: Animation, path: String, times: Array, values: Array) -> void:
	var idx := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, NodePath(path))
	anim.track_set_interpolation_type(idx, Animation.INTERPOLATION_LINEAR)
	anim.value_track_set_update_mode(idx, Animation.UPDATE_CONTINUOUS)
	for i in times.size():
		anim.track_insert_key(idx, times[i], values[i])

func _mat(color: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	mat.metallic = metal
	return mat

func _box(w: float, h: float, d: float) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(w, h, d)
	return mesh

func _bone(parent: Node, node_name: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.position = pos
	parent.add_child(n)
	_own(n)
	return n

func _mesh(parent: Node, node_name: String, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = node_name
	n.mesh = mesh
	n.material_override = mat
	n.position = pos
	parent.add_child(n)
	_own(n)
	return n

func _limb(parent: Node, node_name: String, pos: Vector3, mat: Material, radius: float, height: float) -> Node3D:
	var bone := _bone(parent, node_name, pos)
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	_mesh(bone, "Mesh", mesh, mat, Vector3(0, -height * 0.35, 0))
	return bone

func _own(node: Node) -> void:
	if Engine.is_editor_hint():
		var root := get_tree().edited_scene_root
		if root:
			node.owner = root
