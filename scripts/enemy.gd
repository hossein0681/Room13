extends CharacterBody3D
class_name ShadowStalker

var target: Node3D
var speed := 2.4
var active := false
var attack_distance := 1.5
var body_mesh: MeshInstance3D
var visual_material: StandardMaterial3D
var stalk_time := 0.0
var base_speed := 2.4

func _ready():
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.48
    mesh.height = 2.25
    body_mesh = MeshInstance3D.new()
    body_mesh.mesh = mesh
    body_mesh.position.y = 1.12
    visual_material = StandardMaterial3D.new()
    visual_material.albedo_color = Color(0.012,0.008,0.015)
    visual_material.emission_enabled = true
    visual_material.emission = Color(0.18,0.015,0.025)
    body_mesh.material_override = visual_material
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
    if not active or not is_instance_valid(target):
        velocity.x = move_toward(velocity.x, 0.0, 5.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, 5.0 * delta)
        return

    stalk_time += delta
    var to_player: Vector3 = target.global_position - global_position
    to_player.y = 0.0
    var distance := to_player.length()

    if distance > attack_distance:
        var dir := to_player.normalized()
        var urgency: float = 1.0 + clampf((12.0 - distance) / 12.0, 0.0, 0.65)
        var desired_speed: float = base_speed * urgency
        velocity.x = move_toward(velocity.x, dir.x * desired_speed, 4.5 * delta)
        velocity.z = move_toward(velocity.z, dir.z * desired_speed, 4.5 * delta)
        if is_on_floor():
            velocity.y = 0.0
        else:
            velocity.y -= 18.0 * delta
        move_and_slide()
        var target_angle := atan2(to_player.x, to_player.z)
        rotation.y = lerp_angle(rotation.y, target_angle, delta * 3.5)
        body_mesh.position.y = 1.12 + sin(stalk_time * 5.0) * 0.045
        body_mesh.rotation.z = sin(stalk_time * 2.2) * 0.035
        visual_material.emission_energy_multiplier = 0.75 + 0.25 * abs(sin(stalk_time * 3.7))
    else:
        velocity = Vector3.ZERO
        get_tree().call_group("game", "caught_by_shadow")
