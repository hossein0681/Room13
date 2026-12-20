extends CanvasLayer
class_name GameHUD

var move_vector := Vector2.ZERO
var look_delta := Vector2.ZERO
var sprinting := false
var interact_requested := false
var flashlight_requested := false
var pause_requested := false
var left_touch := -1
var right_touch := -1
var left_origin := Vector2.ZERO
var left_current := Vector2.ZERO
var right_last := Vector2.ZERO
var joystick_center := Vector2(115, 0)
var objective_label: Label
var clue_label: Label
var message_label: Label
var move_base: ColorRect
var move_knob: ColorRect
var joystick_base: Panel
var joystick_thumb: Panel

func _ready():
    process_mode = Node.PROCESS_MODE_ALWAYS
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(root)
    objective_label = Label.new()
    objective_label.position = Vector2(24, 22)
    objective_label.add_theme_font_size_override("font_size", 22)
    objective_label.add_theme_color_override("font_color", Color(0.88, 0.91, 0.94))
    objective_label.text = "پرونده ۱۳  |  سرنخ‌ها را پیدا کن"
    root.add_child(objective_label)
    clue_label = Label.new()
    clue_label.position = Vector2(24, 56)
    clue_label.add_theme_font_size_override("font_size", 17)
    clue_label.add_theme_color_override("font_color", Color(0.65, 0.78, 0.83))
    clue_label.text = "سرنخ‌ها: ۰ / ۳"
    root.add_child(clue_label)
    message_label = Label.new()
    message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    message_label.position.y = -125
    message_label.size = Vector2(700, 60)
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.add_theme_font_size_override("font_size", 22)
    message_label.add_theme_color_override("font_color", Color(1.0, 0.83, 0.58))
    root.add_child(message_label)
    _make_button(root, "تعامل", Vector2(24, -150), "interact")
    _make_button(root, "دویدن", Vector2(24, -235), "run")
    _make_button(root, "چراغ‌قوه", Vector2(-166, -150), "light")
    _make_button(root, "مکث", Vector2(-166, -235), "pause")
    var hint := Label.new()
    hint.text = "حرکت: سمت چپ  |  چرخش دوربین: سمت راست"
    hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    hint.position.y = -18
    hint.size = Vector2(600, 28)
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_font_size_override("font_size", 14)
    hint.add_theme_color_override("font_color", Color(0.55,0.6,0.66))
    root.add_child(hint)
    _build_joystick(root)

func _build_joystick(root: Control):
    joystick_base = Panel.new()
    joystick_base.size = Vector2(132, 132)
    joystick_base.position = Vector2(28, -172)
    joystick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    var base_style := StyleBoxFlat.new()
    base_style.bg_color = Color(0.12, 0.15, 0.19, 0.42)
    base_style.border_color = Color(0.65, 0.72, 0.8, 0.55)
    base_style.set_border_width_all(2)
    base_style.set_corner_radius_all(66)
    joystick_base.add_theme_stylebox_override("panel", base_style)
    root.add_child(joystick_base)
    joystick_thumb = Panel.new()
    joystick_thumb.size = Vector2(54, 54)
    joystick_thumb.position = Vector2(39, 39)
    var thumb_style := StyleBoxFlat.new()
    thumb_style.bg_color = Color(0.72, 0.78, 0.85, 0.72)
    thumb_style.border_color = Color(0.92, 0.95, 1.0, 0.8)
    thumb_style.set_border_width_all(2)
    thumb_style.set_corner_radius_all(27)
    joystick_thumb.add_theme_stylebox_override("panel", thumb_style)
    joystick_base.add_child(joystick_thumb)

func _make_button(root: Control, title: String, offset: Vector2, kind: String):
    var b := Button.new()
    b.text = title
    b.size = Vector2(142, 62)
    var on_right := kind == "light" or kind == "pause"
    b.anchor_left = 1.0 if on_right else 0.0
    b.anchor_right = b.anchor_left
    b.anchor_top = 1.0
    b.anchor_bottom = 1.0
    b.position = offset
    b.add_theme_font_size_override("font_size", 18)
    b.modulate = Color(0.82,0.88,0.95,0.88)
    root.add_child(b)
    match kind:
        "interact": b.pressed.connect(func(): interact_requested = true)
        "run":
            b.button_down.connect(func(): sprinting = true)
            b.button_up.connect(func(): sprinting = false)
        "light": b.pressed.connect(func(): flashlight_requested = true)
        "pause": b.pressed.connect(func(): pause_requested = true)

func _unhandled_input(event):
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < get_viewport().get_visible_rect().size.x * 0.48 and left_touch == -1:
                left_touch = event.index
                left_origin = event.position
                left_current = event.position
                var base_pos: Vector2 = event.position - Vector2(66, 66)
                var viewport_size := get_viewport().get_visible_rect().size
                var clamped_base := Vector2(clamp(base_pos.x, 12.0, viewport_size.x * 0.43 - 132.0), clamp(base_pos.y, 90.0, viewport_size.y - 144.0))
                joystick_base.position = Vector2(clamped_base.x, clamped_base.y - viewport_size.y)
                joystick_thumb.position = Vector2(39, 39)
            elif right_touch == -1:
                right_touch = event.index
                right_last = event.position
        else:
            if event.index == left_touch:
                left_touch = -1
                move_vector = Vector2.ZERO
                joystick_thumb.position = Vector2(39, 39)
            if event.index == right_touch:
                right_touch = -1
    elif event is InputEventScreenDrag:
        if event.index == left_touch:
            left_current = event.position
            var offset: Vector2 = event.position - left_origin
            if offset.length() > 48.0:
                offset = offset.normalized() * 48.0
            joystick_thumb.position = Vector2(39, 39) + offset
            var delta: Vector2 = (event.position - left_origin) / 72.0
            move_vector = Vector2(clamp(delta.x,-1,1), clamp(delta.y,-1,1))
        elif event.index == right_touch:
            look_delta += event.relative

func _process(_delta):
    if left_touch != -1:
        var offset: Vector2 = left_current - left_origin
        if offset.length() > 48.0:
            offset = offset.normalized() * 48.0
        joystick_thumb.position = Vector2(39, 39) + offset
        var d := (left_current-left_origin)/72.0
        move_vector = Vector2(clamp(d.x,-1,1),clamp(d.y,-1,1))
    else:
        move_vector = Vector2.ZERO

func get_move_vector() -> Vector2: return move_vector
func get_look_delta() -> Vector2:
    var d := look_delta
    look_delta = Vector2.ZERO
    return d

func set_clues(count: int):
    clue_label.text = "سرنخ‌ها: %d / ۳" % count

func show_message(msg: String):
    message_label.text = msg
    get_tree().create_timer(3.0).timeout.connect(func(): if is_instance_valid(message_label) and message_label.text == msg: message_label.text = "")
