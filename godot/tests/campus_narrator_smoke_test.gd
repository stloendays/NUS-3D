extends SceneTree
## Exercise the actual successful E/G/Q handlers, the two cases and the witness memory.
func _initialize() -> void:
    call_deferred("_run")

func _fail(reason: String) -> void:
    push_error("M34 campus narrator: " + reason)
    quit(1)

func _run() -> void:
    NUS3DServices.ensure_scene_services(self)
    var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
    if packed == null:
        _fail("main scene could not load")
        return
    var game: Node3D = packed.instantiate() as Node3D
    root.add_child(game)
    await process_frame
    await process_frame
    NUS3DServices.enter_test_playmode(game)
    var narrator: NUS3DCampusNarrator = game.get_node_or_null("CampusNarrator") as NUS3DCampusNarrator
    var player: UTownPlayer = game.get_node_or_null("Player") as UTownPlayer
    var life: UTownCampusLife = game.get_node_or_null("CampusLife") as UTownCampusLife
    var pigeons: NUS3DPigeonMayhem = game.get_node_or_null("PigeonMayhem") as NUS3DPigeonMayhem
    var chaos: NUS3DCampusPhysicsChaos = game.get_node_or_null("PhysicsChaos") as NUS3DCampusPhysicsChaos
    var coins: UTownCoins = game.get_node_or_null("Coins") as UTownCoins
    if narrator == null or player == null or life == null or pigeons == null or chaos == null or coins == null:
        _fail("scene services missing")
        return
    player.set_physics_process(false)
    player.movement_locked = false
    life.set_process(false)
    game.get_node("CampusAmbientActivities").set_process(false)
    game.get_node("CampusDailyLife").set_process(false)
    game.get_node("CampusEvents").set_process(false)
    pigeons.set_process(false)
    chaos.set_process(false)
    coins.set_process(false)
    narrator.set_process(false)
    var balance_before: int = coins.balance
    var claims_before: Dictionary = coins.claimed_rewards.duplicate(true)
    var e := InputEventKey.new()
    e.keycode = KEY_E
    e.pressed = true
    var g := InputEventKey.new()
    g.keycode = KEY_G
    g.pressed = true
    player.global_position = Vector3(500.0, 0.18, 500.0)
    pigeons._unhandled_input(e)
    chaos._unhandled_input(g)
    if narrator.stage != NUS3DCampusNarrator.Stage.IDLE:
        _fail("out-of-range actions opened a case")
        return
    player.global_position = Vector3(0.0, 0.18, 0.0)
    for bird_value in pigeons.birds:
        var bird: Dictionary = bird_value
        var actor: Node3D = bird["root"] as Node3D
        actor.global_position = player.global_position + Vector3(3.0, 0.0, 0.0)
        bird["state"] = "idle"
    pigeons._unhandled_input(e)
    if narrator.route != "pigeon" or narrator.stage != NUS3DCampusNarrator.Stage.PROP:
        _fail("successful flock action did not start the pigeon case")
        return
    _kick(chaos, player, g, "CampusFootball")
    if narrator.stage != NUS3DCampusNarrator.Stage.WITNESS:
        _fail("prop demonstration did not advance the pigeon case")
        return
    var ambient: Array[Dictionary] = []
    var story: Dictionary = {}
    for state_value in life.pedestrians:
        var state: Dictionary = state_value
        if bool(state.get("ambient", false)):
            ambient.append(state)
        elif story.is_empty():
            story = state
    if ambient.size() < 2 or story.is_empty():
        _fail("existing roster missing")
        return
    _talk(life, player, story)
    if narrator.endings.size() != 0:
        _fail("story NPC counted as an ambient witness")
        return
    _talk(life, player, ambient[0])
    if not narrator.endings.has("pigeon") or narrator.last_kind != "pigeon_ending":
        _fail("first secret ending missing")
        return
    narrator._process(7.0)
    _talk(life, player, ambient[0])
    if narrator.last_kind != "recall" or narrator.witnesses.size() != 1:
        _fail("witness did not remember the previous case")
        return
    # A second distinct route needs a chair, not any repeated kick.
    _kick(chaos, player, g, "CampusFootball")
    if narrator.stage != NUS3DCampusNarrator.Stage.CHAIR:
        _fail("football should open the chair examination")
        return
    _kick(chaos, player, g, "CampusWheelieBin")
    if narrator.stage != NUS3DCampusNarrator.Stage.CHAIR:
        _fail("wrong prop passed the chair examination")
        return
    _kick(chaos, player, g, "CampusPlasticChair")
    if narrator.stage != NUS3DCampusNarrator.Stage.WITNESS:
        _fail("chair kick did not unlock the witness stage")
        return
    life.interior_active = true
    narrator._on_talked(str(ambient[1]["name"]))
    life.interior_active = false
    if narrator.endings.size() != 1:
        _fail("blocked input completed a case")
        return
    _talk(life, player, ambient[1])
    if not narrator.endings.has("chair") or narrator.endings.size() != 2:
        _fail("second secret ending missing")
        return
    if narrator.hint.text.find("2/2") < 0:
        _fail("ending counter missing")
        return
    _kick(chaos, player, g, "CampusPlasticChair")
    if narrator.stage != NUS3DCampusNarrator.Stage.IDLE or narrator.endings.size() != 2:
        _fail("completed case was replayed as a new ending")
        return
    if coins.balance != balance_before or coins.claimed_rewards != claims_before:
        _fail("narrator modified the existing economy")
        return
    narrator.endings.clear()
    narrator._on_prop_kicked("CampusFootball")
    narrator._process(91.0)
    if narrator.stage != NUS3DCampusNarrator.Stage.IDLE or narrator.last_kind != "timeout":
        _fail("expired optional case failed to reset")
        return
    print("PASS: M34 real action signals, two unique endings, ambient witness recall, timeout and economy isolation")
    game.queue_free()
    await process_frame
    quit(0)

func _kick(chaos: NUS3DCampusPhysicsChaos, player: UTownPlayer, key: InputEventKey, target: String) -> void:
    for value in chaos.props:
        var prop: Dictionary = value
        var body: RigidBody3D = prop["body"] as RigidBody3D
        body.global_position = player.global_position + (Vector3(0.0, 0.5, -2.0) if str(body.name) == target else Vector3(60.0, 0.5, 60.0))
        body.linear_velocity = Vector3.ZERO
    chaos.kick_cooldown = 0.0
    chaos._unhandled_input(key)

func _talk(life: UTownCampusLife, player: UTownPlayer, target: Dictionary) -> void:
    for index in range(life.pedestrians.size()):
        var state: Dictionary = life.pedestrians[index]
        var actor: Node3D = state["node"] as Node3D
        actor.global_position = player.global_position + Vector3(90.0 + index * 3.0, 0.0, 90.0)
    var npc: Node3D = target["node"] as Node3D
    npc.global_position = player.global_position + Vector3(1.0, 0.0, 0.0)
    life.talk_to_nearest()
