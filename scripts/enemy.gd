extends CharacterBody3D
class_name ShadowStalker

var target: Node3D
var speed := 2.4
var active := false
var attack_distance := 1.5
var body_mesh: MeshInstance3D

func _ready():
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.48
    mesh.height = 2.25
    body_mesh = MeshInstance3D.new()
    body_mesh.mesh = mesh
    body_mesh.position.y = 1.12
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.012,0.008,0.015)
    material.emission_enabled = true
    material.emission = Color(0.18,0.015,0.025)
    body_mesh.material_override = material
    add_child(body_mesh)
    floor_snap_length = 0.3
    var col := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.48
    shape.height = 2.25
    col.shape = shape
    col.position.y = 1.12
    add_child(col)

func _physics_process(delta):
    if not active or not is_instance_valid(target): return
    var to_player: Vector3 = target.global_position - global_position
    to_player.y = 0
    if to_player.length() > attack_distance:
        var dir := to_player.normalized()
        velocity.x = dir.x * speed
        velocity.z = dir.z * speed
        if is_on_floor():
            velocity.y = 0.0
        else:
            velocity.y -= 18.0 * delta
        move_and_slide()
        look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
    else:
        get_tree().call_group("game", "caught_by_shadow")
