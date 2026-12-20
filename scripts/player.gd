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

func _ready():
    name = "Detective"
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.38
    capsule.height = 1.75
    body_mesh = MeshInstance3D.new()
    body_mesh.mesh = capsule
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.12, 0.16, 0.19)
    mat.roughness = 0.9
    body_mesh.material_override = mat
    body_mesh.position.y = 0.92
    add_child(body_mesh)
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.23
    head_mesh.height = 0.46
    head.mesh = head_mesh
    head.position = Vector3(0, 1.83, 0)
    head.material_override = mat
    add_child(head)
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
        body_mesh.rotation.y = lerp_angle(body_mesh.rotation.y, atan2(direction.x, direction.z), delta * 9.0)
    else:
        velocity.x = move_toward(velocity.x, 0, acceleration * delta)
        velocity.z = move_toward(velocity.z, 0, acceleration * delta)
    if not is_on_floor(): velocity.y -= gravity * delta
    else: velocity.y = 0
    move_and_slide()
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
