extends SceneTree
## M30 contract: procedural pigeon flock, proximity-gated E scare, flight and cooldown.

func _initialize() -> void:
    call_deferred("_run")


func _fail(reason: String) -> void:
    push_error("M30 pigeon mayhem: " + reason)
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

    var pigeons: NUS3DPigeonMayhem = game.get_node_or_null("PigeonMayhem") as NUS3DPigeonMayhem
    var player: UTownPlayer = game.get_node_or_null("Player") as UTownPlayer
    var life: UTownCampusLife = game.get_node_or_null("CampusLife") as UTownCampusLife
    if pigeons == null or player == null or life == null:
        _fail("pigeon controller or existing player/campus-life service is missing")
        return
    if pigeons.birds.size() != 5:
        _fail("expected five procedural pigeons, found %d" % pigeons.birds.size())
        return
    var help_label: Label = game.get_node_or_null("HUD/Help") as Label
    if help_label == null or not help_label.text.contains("[E] startle pigeons"):
        _fail("the new E interaction is missing from the in-game control guide")
        return

    var initial_positions: Array[Vector3] = []
    for bird_value in pigeons.birds:
        var bird: Dictionary = bird_value
        var node: Node3D = bird.get("root") as Node3D
        if node == null or node.get_child_count() < 1:
            _fail("pigeon visual hierarchy is incomplete")
            return
        initial_positions.append(node.global_position)

    # The E action is proximity-gated and leaves distant flocks alone.
    player.global_position = Vector3(500.0, 0.18, 500.0)
    var key := InputEventKey.new()
    key.keycode = KEY_E
    key.pressed = true
    pigeons._unhandled_input(key)
    if pigeons.scare_count != 0:
        _fail("a distant flock was counted as startled")
        return

    # Return to the flock and trigger the actual player action.
    player.global_position = initial_positions[0] + Vector3(0.0, 0.0, 1.0)
    pigeons._unhandled_input(key)
    if pigeons.scare_count != 1:
        _fail("E did not trigger a nearby flock scare")
        return
    var flying: int = 0
    for bird_value in pigeons.birds:
        var bird: Dictionary = bird_value
        if str(bird.get("state", "")) == "flying":
            flying += 1
    if flying < 1:
        _fail("nearby pigeons did not enter the flying state")
        return

    var previous_message: String = life.message
    pigeons._unhandled_input(key)
    if pigeons.scare_count != 1:
        _fail("scare cooldown allowed repeated activation")
        return
    if previous_message.is_empty() or life.message.is_empty():
        _fail("scare interaction did not provide player-facing feedback")
        return

    life.interior_active = true
    pigeons.scare_cooldown = 0.0
    pigeons._unhandled_input(key)
    if pigeons.scare_count != 1:
        _fail("pigeon scare ran while the player was indoors")
        return
    life.interior_active = false

    pigeons._process(0.18)
    var moved: bool = false
    for index in range(pigeons.birds.size()):
        var bird: Dictionary = pigeons.birds[index]
        var node: Node3D = bird.get("root") as Node3D
        if node.global_position.distance_to(initial_positions[index]) > 0.08:
            moved = true
            break
    if not moved:
        _fail("scared flock did not move in the game world")
        return

    print("PASS: M30 pigeon flock spawn, E scare, proximity, cooldown, indoor gate and flight motion")
    game.queue_free()
    await process_frame
    quit(0)
