extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const HudScript = preload("res://scripts/hud.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
var player: CharacterBody3D
var hud: CanvasLayer
var enemy: CharacterBody3D
var clue_count := 0
var game_over := false
var ending := 0
var clue_nodes: Array[Node3D] = []
var collected_clues: Array[String] = []
var door_warning_shown := false

func _ready():
    process_mode = Node.PROCESS_MODE_ALWAYS
    add_to_group("game")
    _build_world()
    _build_player()
    _build_hud()
    _build_clues()
    _build_enemy()
    _load_save()
    hud.set_clues(clue_count)
    hud.show_message("هتل متروکه است... سه مدرک را پیدا کن و حقیقت را کشف کن.")

func _build_world():
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.13,0.15,0.19)
    e.ambient_light_energy = 0.22
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    e.fog_enabled = true
    e.fog_light_color = Color(0.07,0.085,0.11)
    e.fog_density = 0.035
    env.environment = e
    add_child(env)
    var moon := DirectionalLight3D.new()
    moon.rotation_degrees = Vector3(-48,-25,0)
    moon.light_energy = 0.18
    moon.shadow_enabled = true
    add_child(moon)
    _box("کف", Vector3(0,-0.25,0), Vector3(22,0.5,48), Color(0.09,0.095,0.105))
    _box("سقف", Vector3(0,4.2,0), Vector3(22,0.4,48), Color(0.035,0.04,0.05))
    _box("دیوار چپ", Vector3(-11,2,0), Vector3(0.5,4,48), Color(0.12,0.105,0.1))
    _box("دیوار راست", Vector3(11,2,0), Vector3(0.5,4,48), Color(0.12,0.105,0.1))
    for z in range(-22,24,4):
        _box("ستون چپ",Vector3(-5.4,2,float(z)),Vector3(0.45,4,0.55),Color(0.17,0.15,0.14))
        _box("ستون راست",Vector3(5.4,2,float(z)),Vector3(0.45,4,0.55),Color(0.17,0.15,0.14))
        var light := OmniLight3D.new()
        light.position = Vector3(0,3.55,float(z))
        light.light_color = Color(1.0,0.55,0.29)
        light.light_energy = 0.65
        light.omni_range = 7
        light.shadow_enabled = true
        add_child(light)
    _box("اتاق چپ ۱۲",Vector3(-7,2,-9),Vector3(8,4,0.35),Color(0.1,0.09,0.095))
    _box("اتاق راست ۱۴",Vector3(7,2,-16),Vector3(8,4,0.35),Color(0.1,0.09,0.095))
    _box("دیوار انتهایی",Vector3(0,2,-23.8),Vector3(22,4,0.4),Color(0.07,0.065,0.07))
    _box("در اتاق ۱۳",Vector3(0,1.5,-21.5),Vector3(2.4,3,0.25),Color(0.19,0.045,0.04))
    for i in range(7):
        var stain := _box("لکه",Vector3(0,0.012,0),Vector3(0.7,0.025,0.45),Color(0.08,0.018,0.022))
        stain.position = Vector3(randf_range(-8,8),0.012,randf_range(-19,18))
        stain.rotation.y = randf_range(0,PI)

func _box(n: String, pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = n
    body.position = pos
    var mesh := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mesh.mesh = bm
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.92
    mesh.material_override = mat
    body.add_child(mesh)
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = size
    cs.shape = bs
    body.add_child(cs)
    add_child(body)
    return body

func _build_player():
    player = PlayerScript.new()
    player.position = Vector3(0,0.1,17)
    add_child(player)

func _build_hud():
    hud = HudScript.new()
    add_child(hud)
    player.hud = hud

func _build_clues():
    _create_clue("گزارش خون",Vector3(-7,0.45,8),"گزارش آزمایشگاه: خون متعلق به کارآگاه است، نه قربانی.")
    _create_clue("نوار ضبط",Vector3(7,0.45,-3),"صدای ضبط‌شده: «تو از اول اینجا بودی...»")
    _create_clue("پرونده بیمارستان",Vector3(0,0.45,-15),"پرونده روان‌پزشکی: هویت مظنون با هویت تو یکی است.")

func _create_clue(n: String, pos: Vector3, description: String):
    var item := Area3D.new()
    item.name = n
    item.position = pos
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(0.48,0.08,0.32)
    mesh.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.72,0.55,0.24)
    mat.emission_enabled = true
    mat.emission = Color(0.18,0.09,0.015)
    mesh.material_override = mat
    item.add_child(mesh)
    var col := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 1.5
    col.shape = sphere
    item.add_child(col)
    item.set_meta("description",description)
    item.set_meta("taken",false)
    item.body_entered.connect(func(body): if body == player: _collect_clue(item))
    add_child(item)
    clue_nodes.append(item)

func _collect_clue(item: Area3D):
    if item.get_meta("taken"): return
    item.set_meta("taken",true)
    var clue_name := String(item.name)
    var description := String(item.get_meta("description"))
    collected_clues.append(clue_name)
    item.queue_free()
    clue_count = collected_clues.size()
    hud.set_clues(clue_count)
    hud.show_message(clue_name + " پیدا شد. " + description)
    _save_game()
    if clue_count == 1:
        enemy.active = true
        hud.show_message("صدای قدم‌هایی پشت سرت می‌شنوی... فرار کن!")
    if clue_count >= 3:
        hud.show_message("هر سه مدرک را داری. به در قرمز انتهای راهرو نزدیک شو.")

func _build_enemy():
    enemy = EnemyScript.new()
    enemy.position = Vector3(0,0.1,-19)
    enemy.target = player
    enemy.active = clue_count > 0
    add_child(enemy)

func _process(_delta):
    if game_over: return
    if hud.interact_requested:
        hud.interact_requested = false
        _interact()
    if hud.flashlight_requested:
        hud.flashlight_requested = false
        player.toggle_flashlight()
    if hud.pause_requested:
        hud.pause_requested = false
        get_tree().paused = not get_tree().paused
        if not get_tree().paused: hud.show_message("بازی ادامه دارد.")
    var near_exit: bool = player.global_position.z < -19.0 and abs(player.global_position.x) < 2.2
    if near_exit:
        if clue_count >= 3:
            _show_ending()
        elif not door_warning_shown:
            door_warning_shown = true
            hud.show_message("در قفل است. هنوز همه سرنخ‌ها را پیدا نکرده‌ای.")
    else:
        door_warning_shown = false

func _interact():
    if clue_count >= 3 and player.global_position.z < -17:
        _show_ending()
    else:
        hud.show_message("به اشیا نزدیک شو تا خودکار بررسی و ثبت شوند.")

func _show_ending():
    if game_over: return
    game_over = true
    enemy.active = false
    ending = 1
    var panel := AcceptDialog.new()
    panel.title = "پایان پرونده ۱۳"
    panel.dialog_text = "حقیقت آشکار شد: مظنون و کارآگاه یک نفرند.\n\nپایان اول: بیداری.\nبرای شروع دوباره تأیید کن."
    panel.confirmed.connect(func(): _restart())
    add_child(panel)
    panel.popup_centered()
    _save_game()

func caught_by_shadow():
    if game_over: return
    game_over = true
    enemy.active = false
    ending = 2
    _save_game()
    var panel := AcceptDialog.new()
    panel.title = "او تو را پیدا کرد"
    panel.dialog_text = "سایه به تو رسید... این پایان کابوس است.\nبرای تلاش دوباره تأیید کن."
    panel.confirmed.connect(func(): _restart())
    add_child(panel)
    panel.popup_centered()

func _restart():
    collected_clues.clear()
    clue_count = 0
    ending = 0
    _save_game()
    get_tree().paused = false
    get_tree().reload_current_scene()

func _save_game():
    var f := FileAccess.open("user://room13_save.json",FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify({"clues":collected_clues,"ending":ending}))
        f.close()

func _load_save():
    if not FileAccess.file_exists("user://room13_save.json"): return
    var f := FileAccess.open("user://room13_save.json",FileAccess.READ)
    if not f: return
    var data = JSON.parse_string(f.get_as_text())
    f.close()
    if not data is Dictionary: return
    var saved = data.get("clues", [])
    if saved is Array:
        for clue_name in saved:
            collected_clues.append(String(clue_name))
    clue_count = mini(collected_clues.size(), 3)
    ending = int(data.get("ending", 0))
    for item in clue_nodes:
        if collected_clues.has(String(item.name)):
            item.queue_free()
            item.set_meta("taken", true)
    if is_instance_valid(enemy):
        enemy.active = clue_count > 0
