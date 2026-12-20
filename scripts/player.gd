extends CharacterBody3D
class_name DetectivePlayer

@export var walk_speed := 4.0
@export var sprint_speed := 6.8
@export var acceleration := 14.0
@export var gravity := 18.0
var hud: Node
var yaw := 0.0
var pitch := -0.12
var flashlight_on := true
var collected := 0
var ending_unlocked := false
var camera_pivot: Node3D
var camera: Camera3D
var lamp: SpotLight3D
var body_mesh: MeshInstance3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var walk_phase := 0.0

func _ready():
    name = "Detective"
    var coat := StandardMaterial3D.new()
    coat.albedo_color = Color(0.075, 0.095, 0.12)
    coat.roughness = 0.94
    var trousers := StandardMaterial3D.new()
    trousers.albedo_color = Color(0.035, 0.045, 0.055)
    trousers.roughness = 1.0
    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color(0.34, 0.25, 0.21)
    skin.roughness = 0.9
    var hair := StandardMaterial3D.new()
    hair.albedo_color = Color(0.018, 0.014, 0.012)
    hair.roughness = 1.0

    body_mesh = MeshInstance3D.new()
    var torso := CapsuleMesh.new()
    torso.radius = 0.34
    torso.height = 1.12
    body_mesh.mesh = torso
    body_mesh.material_override = coat
    body_mesh.position.y = 1.18
    add_child(body_mesh)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.22
    head_mesh.height = 0.44
    head.mesh = head_mesh
    head.position = Vector3(0, 1.91, 0)
    head.material_override = skin
    add_child(head)
    var hair_mesh := MeshInstance3D.new()
    var hair_shape := SphereMesh.new()
    hair_shape.radius = 0.225
    hair_shape.height = 0.22
    hair_mesh.mesh = hair_shape
    hair_mesh.position = Vector3(0, 2.06, 0)
    hair_mesh.material_override = hair
    add_child(hair_mesh)

    left_arm = _make_limb(Vector3(-0.39, 1.52, 0), 0.78, 0.14, coat)
    right_arm = _make_limb(Vector3(0.39, 1.52, 0), 0.78, 0.14, coat)
    left_leg = _make_limb(Vector3(-0.18, 0.72, 0), 0.82, 0.17, trousers)
    right_leg = _make_limb(Vector3(0.18, 0.72, 0), 0.82, 0.17, trousers)
    _add_hand(left_arm, skin)
    _add_hand(right_arm, skin)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.38
    shape.height = 1.8
    collision.shape = shape
    collision.position.y = 0.9
    add_child(collision)
    camera_pivot = Node3D.new()
    camera_pivot.position = Vector3(0, 1.55, 0)
    add_child(camera_pivot)
    camera = Camera3D.new()
    camera.position = Vector3(0, 1.1, 4.8)
    camera.fov = 72
    camera.current = true
    camera_pivot.add_child(camera)
    lamp = SpotLight3D.new()
    lamp.light_color = Color(0.78, 0.86, 1.0)
    lamp.light_energy = 3.2
    lamp.spot_range = 17.0
    lamp.spot_angle = 33.0
    lamp.position = Vector3(0, 0.12, -0.15)
    camera.add_child(lamp)
    floor_snap_length = 0.3

func _physics_process(delta):
    var stick := Vector2.ZERO
    if hud and hud.has_method("get_move_vector"):
        stick = hud.get_move_vector()
    var keyboard := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_forward", "move_back"))
    if keyboard.length() > 0.1: stick = keyboard
    var direction := (global_transform.basis * Vector3(stick.x, 0, stick.y)).normalized()
    var speed := sprint_speed if Input.is_action_pressed("sprint") or (hud and hud.sprinting) else walk_speed
    if direction.length() > 0.1:
        velocity.x = move_toward(velocity.x, direction.x * speed, acceleration * delta)
        velocity.z = move_toward(velocity.z, direction.z * speed, acceleration * delta)
    else:
        velocity.x = move_toward(velocity.x, 0, acceleration * delta)
        velocity.z = move_toward(velocity.z, 0, acceleration * delta)
    if not is_on_floor(): velocity.y -= gravity * delta
    else: velocity.y = 0
    move_and_slide()
    var horizontal_speed := Vector2(velocity.x, velocity.z).length()
    if horizontal_speed > 0.15:
        walk_phase += delta * (11.0 if speed == sprint_speed else 7.5)
        var swing: float = sin(walk_phase) * clampf(horizontal_speed / sprint_speed, 0.0, 1.0) * 0.62
        left_arm.rotation.x = swing
        right_arm.rotation.x = -swing
        left_leg.rotation.x = -swing * 0.8
        right_leg.rotation.x = swing * 0.8
        body_mesh.position.y = 1.18 + abs(sin(walk_phase * 2.0)) * 0.035
    else:
        left_arm.rotation.x = move_toward(left_arm.rotation.x, 0.0, delta * 4.0)
        right_arm.rotation.x = move_toward(right_arm.rotation.x, 0.0, delta * 4.0)
        left_leg.rotation.x = move_toward(left_leg.rotation.x, 0.0, delta * 4.0)
        right_leg.rotation.x = move_toward(right_leg.rotation.x, 0.0, delta * 4.0)
        body_mesh.position.y = move_toward(body_mesh.position.y, 1.18, delta * 0.2)
    if Input.is_action_just_pressed("flashlight"): toggle_flashlight()
    if hud and hud.has_method("get_look_delta"):
        var look: Vector2 = hud.get_look_delta()
        yaw -= look.x * 0.004
        pitch = clamp(pitch - look.y * 0.004, -0.65, 0.35)
        rotation.y = yaw
        camera_pivot.rotation.x = pitch

func toggle_flashlight():
    flashlight_on = not flashlight_on
    lamp.visible = flashlight_on

func _make_limb(origin: Vector3, height: float, radius: float, material: Material) -> Node3D:
    var pivot := Node3D.new()
    pivot.position = origin
    add_child(pivot)
    var limb := MeshInstance3D.new()
    var shape := CapsuleMesh.new()
    shape.height = height
    shape.radius = radius
    limb.mesh = shape
    limb.material_override = material
    limb.position.y = -height * 0.42
    pivot.add_child(limb)
    return pivot

func _add_hand(pivot: Node3D, material: Material):
    var hand := MeshInstance3D.new()
    var shape := SphereMesh.new()
    shape.radius = 0.115
    shape.height = 0.23
    hand.mesh = shape
    hand.material_override = material
    hand.position.y = -0.77
    pivot.add_child(hand)
