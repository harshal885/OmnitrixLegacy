extends Control
## Touch HUD: virtual joystick, action buttons, health/energy bars, objective text.
## Mouse clicks are converted to touch events (project setting) so it also works on PC.

signal jump_pressed
signal attack_pressed
signal transform_pressed
signal restart_pressed

const STICK_RADIUS := 110.0

var move_vec := Vector2.ZERO
var health := 100.0
var max_health := 100.0
var energy := 100.0
var form_name := "Hero"
var objective := ""
var end_text := ""
var missions_cleared := 0

var _stick_index := -1
var _stick_center := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _buttons := {}


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _layout()
    get_viewport().size_changed.connect(_layout)


func _layout() -> void:
    var v := get_viewport_rect().size
    _buttons = {
        "attack": {"pos": Vector2(v.x - 160.0, v.y - 150.0), "r": 80.0, "label": "ATTACK"},
        "jump": {"pos": Vector2(v.x - 330.0, v.y - 90.0), "r": 60.0, "label": "JUMP"},
        "transform": {"pos": Vector2(v.x - 120.0, v.y - 330.0), "r": 62.0, "label": "OMNI"},
    }


func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if end_text != "":
                restart_pressed.emit()
                return
            var hit := _button_at(event.position)
            if hit != "":
                _fire(hit)
            elif event.position.x < get_viewport_rect().size.x * 0.5 and _stick_index == -1:
                _stick_index = event.index
                _stick_center = event.position
                _stick_pos = event.position
        elif event.index == _stick_index:
            _stick_index = -1
            move_vec = Vector2.ZERO
    elif event is InputEventScreenDrag and event.index == _stick_index:
        var d: Vector2 = event.position - _stick_center
        if d.length() > STICK_RADIUS:
            d = d.normalized() * STICK_RADIUS
        _stick_pos = _stick_center + d
        move_vec = d / STICK_RADIUS


func _button_at(p: Vector2) -> String:
    for key in _buttons:
        var b: Dictionary = _buttons[key]
        var pos: Vector2 = b["pos"]
        var r: float = b["r"]
        if p.distance_to(pos) <= r + 10.0:
            return key
    return ""


func _fire(button_name: String) -> void:
    match button_name:
        "attack":
            attack_pressed.emit()
        "jump":
            jump_pressed.emit()
        "transform":
            transform_pressed.emit()


func _process(_delta: float) -> void:
    queue_redraw()


func _draw() -> void:
    var font := ThemeDB.fallback_font
    var v := get_viewport_rect().size
    var base := Vector2(180.0, v.y - 170.0)
    var knob := base
    if _stick_index != -1:
        base = _stick_center
        knob = _stick_pos
    draw_circle(base, STICK_RADIUS, Color(1, 1, 1, 0.12))
    draw_circle(knob, 45.0, Color(1, 1, 1, 0.35))

    for key in _buttons:
        var b: Dictionary = _buttons[key]
        var pos: Vector2 = b["pos"]
        var r: float = b["r"]
        draw_circle(pos, r, Color(0.2, 1.0, 0.3, 0.22))
        draw_arc(pos, r, 0.0, TAU, 40, Color(0.3, 1.0, 0.4, 0.9), 3.0)
        draw_string(font, pos + Vector2(-r, 7.0), b["label"], HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 20, Color.WHITE)

    _draw_bar(Vector2(30, 30), Vector2(320, 24), health / max_health, Color(0.9, 0.2, 0.2))
    _draw_bar(Vector2(30, 64), Vector2(320, 16), energy / 100.0, Color(0.2, 1.0, 0.3))
    draw_string(font, Vector2(30, 112), "Form: %s" % form_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
    draw_string(font, Vector2(30, 144), objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 0.7))
    draw_string(font, Vector2(30, 172), "Missions cleared: %d" % missions_cleared, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.8, 0.8, 0.8))

    if end_text != "":
        draw_rect(Rect2(Vector2.ZERO, v), Color(0, 0, 0, 0.55))
        draw_string(font, Vector2(0, v.y * 0.45), end_text, HORIZONTAL_ALIGNMENT_CENTER, v.x, 64, Color(0.3, 1.0, 0.4))
        draw_string(font, Vector2(0, v.y * 0.45 + 50.0), "Tap to restart", HORIZONTAL_ALIGNMENT_CENTER, v.x, 28, Color.WHITE)


func _draw_bar(pos: Vector2, size_: Vector2, ratio: float, color: Color) -> void:
    draw_rect(Rect2(pos, size_), Color(0, 0, 0, 0.5))
    draw_rect(Rect2(pos, Vector2(size_.x * clampf(ratio, 0.0, 1.0), size_.y)), color)
