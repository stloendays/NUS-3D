extends Node3D
## M35: three bursts of walking while the invigilator sleeps.
## All decisions use the actual player's horizontal displacement, not key state.
const Dean = preload("res://scripts/dean_pigeon.gd")
const CAMPUS_ART = preload("res://scripts/postcard_campus.gd")
const PEDESTAL = Vector3(2.65,0.0,-7.0)
const SLEEP = [1.85,1.60,1.36]
const WAIT = [1.10,1.25,1.45]
const TOLERANCE = 0.22
const WALK = 0.85
@onready var player: UTownPlayer = $"../Player"
@onready var life: UTownCampusLife = $"../CampusLife"
@onready var hud: CanvasLayer = $"../HUD"
@onready var narrator: NUS3DCampusNarrator = $"../CampusNarrator"
@onready var sound: NUS3DUISound = get_node("/root/UISound")
@onready var language: NUS3DGameLanguage = get_node("/root/GameLanguage")
var campus_art := CAMPUS_ART.new()
var dean := Dean.new()
var panel := PanelContainer.new()
var label := Label.new()
var track := ProgressBar.new()
var strip := StyleBoxFlat.new()
var state := "idle"
var marks := 0
var completed := 0
var misses := 0
var elapsed := 0.0
var duration := 1.0
var walked := 0.0
var last := Vector2.ZERO
var freeze_at := Vector2.ZERO
var armed := true

func _ready() -> void:
    add_child(campus_art)
    dean.position = PEDESTAL
    dean.name = "ProfessorCoo"
    add_child(dean)
    var layer := CanvasLayer.new()
    layer.layer = 7
    add_child(layer)
    panel.name = "Attendance"
    layer.add_child(panel)
    panel.theme = UTownUIFont.make_theme()
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.anchor_left = 0.5
    panel.anchor_right = 0.5
    panel.offset_top = 4
    panel.offset_bottom = 4
    strip.bg_color = Color("222540")
    strip.set_border_width_all(2)
    strip.set_corner_radius_all(16)
    strip.shadow_size = 3
    strip.shadow_offset = Vector2(0,4)
    strip.shadow_color = Color("211b3e60")
    strip.content_margin_left = 16
    strip.content_margin_right = 16
    strip.content_margin_top = 3
    strip.content_margin_bottom = 3
    panel.add_theme_stylebox_override("panel",strip)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation",2)
    panel.add_child(column)
    column.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_child(label)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.clip_text = true
    label.add_theme_font_size_override("font_size",17)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    track.show_percentage = false
    track.custom_minimum_size.y = 5
    track.mouse_filter = Control.MOUSE_FILTER_IGNORE
    track.max_value = 1.0
    track.step = 0.001
    for kind in ["background","fill"]:
        var style := StyleBoxFlat.new()
        style.bg_color = Color("4b526c") if kind == "background" else Color("ffdb7b")
        style.set_corner_radius_all(3)
        track.add_theme_stylebox_override(kind,style)
    column.add_child(track)
    panel.hide()
    _resize()
    get_viewport().size_changed.connect(_resize)
    last = _xz(player.global_position)

func _resize() -> void:
    var span := minf(224.0, get_viewport().get_visible_rect().size.x*0.185)
    panel.offset_left = -span
    panel.offset_right = span
    panel.offset_bottom = panel.offset_top
    label.add_theme_font_size_override("font_size", 14 if span < 204 else 15)

func _xz(p: Vector3) -> Vector2:
    return Vector2(p.x,p.z)

func _enter(next: String, seconds: float) -> void:
    elapsed = 0
    duration = seconds
    state = next
    if next == "go":
        walked = 0
        sound.play_ui("release")
    elif next == "stop":
        freeze_at = last
    elif next == "warn":
        sound.play_ui("press")
    elif next == "caught":
        misses += 1
        sound.play_ui("error")
    elif next == "pass":
        completed += 1
        dean.celebrate()
        sound.play_ui("reward")

func _reset() -> void:
    marks = 0
    misses = 0
    walked = 0
    _enter("idle",1)

func _playing() -> bool:
    return not (get_tree().paused or player.movement_locked or life.interior_active or life.on_shuttle or life.bicycle_enabled)

func _physics_process(delta: float) -> void:
    var now := _xz(player.global_position)
    var moved := now.distance_to(last)
    last = now
    var dist := now.distance_to(_xz(PEDESTAL))
    var looking := -player.camera.global_basis.z.dot((dean.global_position+Vector3.UP*1.75-player.camera.global_position).normalized()) > 0.59
    var playable: bool = _playing() and hud.visible and not hud.get("show_full_help") and not narrator.panel.visible
    playable = playable and not $"../DDLStory".running and not $"../Challenge".sprint_active
    if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        playable = false
    _focus(playable and looking and armed and dist <= 8.75)
    if dist > 9.0 or life.interior_active or life.bicycle_enabled or life.on_shuttle:
        if state != "idle":
            _reset()
        armed = true
    if dist > 45.0:
        panel.hide()
        return
    if dist > 0.1:
        dean.face_target = atan2(now.x-PEDESTAL.x,now.y-PEDESTAL.z)
    # Looking away, photo mode and modal UI cannot earn steps or penalties.
    if not playable or not looking or not armed or dist > 8.75:
        panel.hide()
        freeze_at = now
        dean.animate(delta,state,marks)
        return
    if state == "idle" and dist <= 6.5:
        _enter("go",SLEEP[0])
    elif state != "idle":
        _advance(delta,moved)
    dean.animate(delta,state,marks)
    _caption()
    panel.visible = armed

func _advance(delta: float, moved: float) -> void:
    elapsed += delta
    if state == "go":
        # Never count teleports, scene hops or a one-frame reset as a lap.
        if moved <= UTownPlayer.RUN_SPEED*delta + 0.05:
            walked += moved
    elif state == "stop" and last.distance_to(freeze_at) > TOLERANCE:
        _enter("caught",1.55)
        return
    if elapsed < duration:
        return
    match state:
        "go":
            _enter("warn",0.63)
        "warn":
            _enter("stop",WAIT[marks])
        "stop":
            if walked < WALK:
                # No effort, no credit. Avoid endless alert sounds for idle visitors.
                _enter("absent",1.55)
            else:
                marks += 1
                if marks == 3:
                    _enter("pass",4.0)
                else:
                    sound.play_ui("confirm")
                    _enter("go",SLEEP[marks])
        "absent":
            if moved > 0.002:
                _enter("go",SLEEP[marks])
        "caught":
            _enter("go",SLEEP[marks])
        "pass":
            armed = false
            _reset()

func _caption() -> void:
    var words: String
    var c := Color("ffda74")
    match state:
        "idle":
            words = language.choose("走近鸽院长，参加摸鱼期末考","Approach the Dean of Slacking Off")
        "go":
            c = Color("6af7c6")
            if walked < WALK:
                words = language.choose("院长睡了！左右走两步","Asleep! Step left or right")
            else:
                words = language.choose("步数够了，快装成雕像","Steps counted! Now play statue")
        "warn":
            words = language.choose("它要醒了，松开方向键！","He’s waking up! Let go")
        "stop":
            c = Color("ff9685")
            words = language.choose("查考勤，别动！","Attendance check! Freeze")
        "absent":
            words = language.choose("双脚旷课！动一下重考","Feet absent. Move to retry")
        "caught":
            c = Color("ff9685")
            words = language.choose("抓现行！脚跟论文一样没收住","Caught! Illegal footnote. Retry")
        "pass":
            words = language.choose("满分！下学期你来当雕像。","A+! Next term, you’re the statue.")
    label.text = ("%d/3   " % marks if state != "idle" else "") + words
    label.add_theme_color_override("font_color",c)
    strip.border_color = c
    if track.visible != (state != "idle"):
        track.visible = state != "idle"
        panel.offset_bottom = panel.offset_top
    track.value = 1.0 - clampf(elapsed/duration,0.0,1.0)


# Keep the map, controls and active tasks accessible; suppress unrelated passive
# cards only while the player faces the dean. Never change their actual state.
var saved_layers := {}
var sports_home := Vector2.ZERO
var toy_layers := {}

func _focus(enabled: bool) -> void:
    if enabled == (not saved_layers.is_empty()):
        return
    var sports: CanvasLayer = $"../ScienceCampusActivities"
    if not enabled:
        for card in saved_layers:
            if is_instance_valid(card):
                card.visibility_layer = saved_layers[card]
        saved_layers.clear()
        for part in toy_layers:
            if is_instance_valid(part):
                part.layers = toy_layers[part]
        toy_layers.clear()
        sports.offset = sports_home
        return
    # Only suppress rendering. Arcade/photo/horror retain ownership of visibility.
    var toy: Node3D = $"../Arcade".held_toy
    if is_instance_valid(toy):
        for part in toy.get_children():
            if part is VisualInstance3D:
                toy_layers[part] = part.layers
                part.layers = 0
    sports_home = sports.offset
    # The sports card contains buttons: move the click targets with the art.
    sports.offset = sports_home + Vector2(0,get_viewport().get_visible_rect().size.y+500)
    var guide = $"../ExperienceGuide"
    var ddl = $"../DDLStory"
    for card in [guide.prompt_card,guide.objective_card,guide.zone_card,ddl.tracker_panel,
            $"../CourseworkUI".status_card,$"../Coins".wallet_card,$"../Arcade".status_card,
            $"../HUD/TourCard",$"../HUD/ChallengeCard",$"../HUD/CampusCard"]:
        if card != null:
            saved_layers[card] = card.visibility_layer
            card.visibility_layer = 0
