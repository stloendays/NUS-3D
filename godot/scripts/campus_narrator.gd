extends CanvasLayer
class_name NUS3DCampusNarrator
## Optional, offline comic side stories. Observe successful actions, never consume input.
## All state is scene-local; no account, inventory, affinity or economy writes.

enum Stage { IDLE, CHAIR, PROP, WITNESS }
const CASE_SECONDS: float = 90.0
const LINE_SECONDS: float = 6.0
const RECALL_COOLDOWN: float = 5.0
const CHAIR_ID: String = "CampusPlasticChair"
const CHAIR_ROUTE: String = "chair"
const PIGEON_ROUTE: String = "pigeon"

@onready var player: UTownPlayer = $"../Player"
@onready var life: UTownCampusLife = $"../CampusLife"
@onready var physics: NUS3DCampusPhysicsChaos = $"../PhysicsChaos"
@onready var pigeons: NUS3DPigeonMayhem = $"../PigeonMayhem"
@onready var hud: CanvasLayer = $"../HUD"
@onready var language: NUS3DGameLanguage = get_node_or_null("/root/GameLanguage") as NUS3DGameLanguage

var stage: Stage = Stage.IDLE
var route: String = ""
var case_remaining: float = 0.0
var line_remaining: float = 0.0
var recall_remaining: float = 0.0
var endings: Dictionary = {}
var witnesses: Dictionary = {}
var last_kind: String = ""
var line_zh: String = ""
var line_en: String = ""
var panel: PanelContainer
var heading: Label
var subtitle: Label
var hint: Label

func _ready() -> void:
    _build_panel()
    physics.prop_kicked.connect(_on_prop_kicked)
    pigeons.flock_startled.connect(_on_flock_startled)
    life.talked_to.connect(_on_talked)
    get_viewport().size_changed.connect(_layout_panel)
    if language != null:
        language.language_changed.connect(_on_language_changed)
    _update_text()


func _playable() -> bool:
    return not get_tree().paused and hud.visible and not player.movement_locked \
        and not life.interior_active and not life.on_shuttle and not life.bicycle_enabled


func _process(delta: float) -> void:
    line_remaining = maxf(0.0, line_remaining - delta)
    recall_remaining = maxf(0.0, recall_remaining - delta)
    if stage != Stage.IDLE:
        case_remaining = maxf(0.0, case_remaining - delta)
        if case_remaining <= 0.0:
            _clear_case()
            _say("timeout", "调查因缺乏椅子方面的证据而结束。随时可以重新开始。",
                "The inquiry has adjourned for lack of furniture-based evidence. Try again anytime.")
    _refresh_visibility()


func _on_prop_kicked(prop_id: String) -> void:
    if not _playable():
        return
    if stage == Stage.IDLE:
        if endings.has(CHAIR_ROUTE):
            _free_play("kick", "物理引擎坚持认为这是正常的大学生活。",
                "The physics engine insists this is a normal university experience.")
            return
        _start_case(CHAIR_ROUTE, Stage.WITNESS if prop_id == CHAIR_ID else Stage.CHAIR)
        if stage == Stage.WITNESS:
            _say("chair_evidence", "椅子已完成口试。现在找一位同学签字证明它出席了。",
                "The chair has completed its oral exam. Find a student to certify its attendance.")
        else:
            _say("chair_start", "突击口试！学院决定让一把塑料椅参加考试。请让它动起来。",
                "Surprise oral exam! The faculty has nominated a plastic chair. Make it move.")
    elif stage == Stage.CHAIR and prop_id == CHAIR_ID:
        stage = Stage.WITNESS
        _say("chair_evidence", "椅子的答辩令人震撼。请找一位同学作为见证人。",
            "A moving defence, literally. Find a student to witness the chair's examination.")
    elif stage == Stage.PROP:
        stage = Stage.WITNESS
        _say("pigeon_evidence", "物理实验通过。鸽子委员会要求一份人类证词。",
            "Physics demonstration accepted. The Pigeon Council now requires a human witness.")
    else:
        _free_play("kick", "记录员正在努力把这一切写成一篇严肃论文。",
            "The clerk is trying very hard to turn this into a serious paper.")


func _on_flock_startled(count: int) -> void:
    if count <= 0 or not _playable():
        return
    if stage == Stage.IDLE:
        if endings.has(PIGEON_ROUTE):
            _free_play("flock", "鸽子委员会拒绝接受续集申请。",
                "The Pigeon Council has rejected the sequel application.")
            return
        _start_case(PIGEON_ROUTE, Stage.PROP)
        _say("pigeon_start", "%d 只鸽子提出投诉。请踢动任意道具，证明你是在做物理实验。" % count,
            "%d pigeons have filed a complaint. Kick a prop to prove this was a physics experiment." % count)
    else:
        _free_play("flock", "有趣。旁白也不知道为什么校园里有这么多支线任务。",
            "Interesting. Even the narrator cannot explain why there are so many side quests.")


func _on_talked(speaker: String) -> void:
    if not _playable():
        return
    var index: int = life._nearest_pedestrian()
    if index < 0 or index >= life.pedestrians.size():
        return
    var actor: Dictionary = life.pedestrians[index]
    if not bool(actor.get("ambient", false)) or str(actor.get("name", "")) != speaker:
        return
    var key: String = str(actor.get("nav_key", ""))
    if key.is_empty():
        return
    if stage == Stage.WITNESS:
        witnesses[key] = route
        _finish_case()
    elif witnesses.has(key) and line_remaining <= 0.0 and recall_remaining <= 0.0:
        recall_remaining = RECALL_COOLDOWN
        if str(witnesses[key]) == CHAIR_ROUTE:
            _say("recall", "同学：我记得你。那把椅子的成绩已经超过我了。",
                "Student: I remember you. That chair now has a better grade than I do.")
        else:
            _say("recall", "同学：又见面了。鸽子委员会还在讨论你的案件。",
                "Student: You again. The Pigeon Council is still debating your case.")


func _start_case(case_id: String, next_stage: Stage) -> void:
    route = case_id
    stage = next_stage
    case_remaining = CASE_SECONDS


func _finish_case() -> void:
    var completed: String = route
    endings[completed] = true
    _clear_case()
    if completed == CHAIR_ROUTE:
        _say("chair_ending", "隐藏结局：荣誉家具学博士。椅子通过答辩，你获得了旁听资格。",
            "SECRET ENDING: Doctor of Furniture. The chair passed its defence. You may attend the graduation.")
    else:
        _say("pigeon_ending", "隐藏结局：鸽子事务大使。委员会宣布你获得临时外交豁免。",
            "SECRET ENDING: Ambassador of Pigeon Affairs. The Council grants you temporary diplomatic immunity.")
    var sound: NUS3DUISound = get_node_or_null("/root/UISound") as NUS3DUISound
    if sound != null:
        sound.play_ui("reward")


func _clear_case() -> void:
    stage = Stage.IDLE
    route = ""
    case_remaining = 0.0


func _free_play(kind: String, zh: String, en: String) -> void:
    # Repeated actions never interrupt case instructions or an ending.
    if stage == Stage.IDLE and line_remaining <= 0.0:
        _say(kind, zh, en)


func _say(kind: String, zh: String, en: String) -> void:
    last_kind = kind
    line_zh = zh
    line_en = en
    line_remaining = LINE_SECONDS
    _update_text()
    _refresh_visibility()


func _task_hint() -> String:
    match stage:
        Stage.CHAIR:
            return _t("任务：靠近塑料椅，按 G 踢动。", "CASE: Approach the plastic chair and press G.")
        Stage.PROP:
            return _t("任务：靠近任意物理道具，按 G。", "CASE: Approach any physics prop and press G.")
        Stage.WITNESS:
            return _t("任务：与一位普通同学交谈 [Q]。", "CASE: Speak to an ambient student [Q].")
    if endings.size() > 0:
        return _t("本次校园游览的隐藏结局：%d/2", "Secret endings this campus visit: %d/2") % endings.size()
    return ""


func _t(zh: String, en: String) -> String:
    return language.choose(zh, en) if language != null else en


func _on_language_changed(_locale: String) -> void:
    _update_text()


func _update_text() -> void:
    if panel == null:
        return
    heading.text = _t("校园旁白", "THE CAMPUS NARRATOR")
    subtitle.text = _t(line_zh, line_en)
    hint.text = _task_hint()
    hint.visible = not hint.text.is_empty()


func _refresh_visibility() -> void:
    if panel == null:
        return
    panel.visible = _playable() and (stage != Stage.IDLE or line_remaining > 0.0)
    subtitle.visible = line_remaining > 0.0


func _build_panel() -> void:
    panel = PanelContainer.new()
    panel.name = "NarratorCard"
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.theme = UTownUIFont.make_theme()
    panel.anchor_left = 0.5
    panel.anchor_right = 0.5
    panel.anchor_top = 0.0
    panel.anchor_bottom = 0.0
    var skin := StyleBoxFlat.new()
    skin.bg_color = Color("#f6f3e8")
    skin.bg_color.a = 0.96
    skin.border_color = Color("#b6aa8c")
    skin.set_border_width_all(1)
    skin.set_corner_radius_all(12)
    skin.content_margin_left = 14.0
    skin.content_margin_right = 14.0
    skin.content_margin_top = 8.0
    skin.content_margin_bottom = 8.0
    panel.add_theme_stylebox_override("panel", skin)
    add_child(panel)
    var column := VBoxContainer.new()
    column.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_theme_constant_override("separation", 4)
    panel.add_child(column)
    heading = _add_label(column, 12, Color("#67573c"))
    subtitle = _add_label(column, 15, Color("#26332f"))
    hint = _add_label(column, 12, Color("#475b52"))
    _layout_panel()
    panel.hide()


func _add_label(parent: VBoxContainer, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    parent.add_child(label)
    return label


func _layout_panel() -> void:
    var width: float = get_viewport().get_visible_rect().size.x
    var half: float = minf(250.0, width * 0.24)
    panel.offset_left = -half
    panel.offset_right = half
    panel.offset_top = 16.0
    panel.offset_bottom = 16.0
