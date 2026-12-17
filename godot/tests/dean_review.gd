extends RefCounted
## Drive the real scene in 60 Hz position samples; never set its score or phase.
var board
var player: UTownPlayer
var tree: SceneTree
var render := false

func tick(frames: int, step: float = 0) -> void:
    for i in frames:
        player.position.x += step
        board._physics_process(1.0/60.0)

func until(phase: String) -> bool:
    for i in 300:
        if board.state == phase:
            return true
        tick(1)
    return false

func capture(title: String) -> bool:
    for i in 3:
        await tree.process_frame
    var rect: Rect2 = board.panel.get_global_rect()
    print("M35 ",title," ",board.label.text," ",rect)
    if not board.panel.is_visible_in_tree() or rect.end.y > 66 or rect.size.y < 20:
        return false
    for card in [board.hud.get_node("Info"),board.hud.get_node("Minimap")]:
        if card.is_visible_in_tree() and rect.intersects(card.get_global_rect()):
            return false
    if not render:
        return true
    await RenderingServer.frame_post_draw
    var img := tree.root.get_texture().get_image()
    var path := ProjectSettings.globalize_path("res://review_previews")
    if img == null or img.is_empty() or DirAccess.make_dir_recursive_absolute(path) != OK:
        return false
    if img.save_png(path.path_join("M35_"+title+".png")) != OK:
        return false
    if title in ["NAP", "NIGHT", "STORM"]:
        return _readable(img, title)
    return true

# Sample the middle two thirds of the actual viewport, excluding the HUD rails.
# Count near-white RGB, not just one bright channel on saturated cartoon art.
func _readable(img: Image, title: String) -> bool:
    var count := 0
    var white := 0
    var brightness := 0.0
    for y in range(floori(img.get_height()/6.0), floori(img.get_height()*5.0/6.0), 4):
        for x in range(0, img.get_width(), 4):
            var pixel := img.get_pixel(x, y)
            count += 1
            if mini(pixel.r8, mini(pixel.g8, pixel.b8)) >= 250:
                white += 1
            brightness += pixel.get_luminance()
    var clipped := float(white) / count
    var level := brightness / count
    print("M35 ", title, " near-white fraction=", clipped, " mean screen brightness=", level)
    if clipped > 0.06 or level < 0.20:
        push_error("M35 " + title + " lighting outside readable range")
        return false
    return true

func run(game: Node3D) -> String:
    tree = game.get_tree()
    render = DisplayServer.get_name() != "headless"
    player = game.get_node("Player")
    board = game.get_node("Attendance")
    player.set_physics_process(false)
    board.set_physics_process(false)
    var spawn := player.global_position
    if render:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    var toy: MeshInstance3D = game.get_node("Arcade").held_toy_body
    var original_layers: int = board.toy_layers.get(toy, toy.layers)
    if original_layers == 0:
        return "missing arcade toy"
    tick(3)
    if not await capture("WELCOME"):
        return "spawn prompt: lock=%s, hud=%s" % [player.movement_locked,board.hud.visible]
    player.position = Vector3(1.65,0.06,-3.0)
    tick(18)
    if board.state != "go" or board.dean.eyes[0].visible or not await capture("NAP"):
        return "approach, nap or HUD"
    if toy.layers != 0:
        return "toy obscures the exam"
    var world: UTownWorld = game.get_node("World")
    var weather: UTownWeather = game.get_node("Weather")
    var initial_time := world.lighting_mode
    var initial_weather := weather.mode
    var day := world.sky_environment.tonemap_exposure
    for sample in [[1,0,"GOLDEN"],[2,0,"DUSK"],[3,0,"NIGHT"],[3,4,"STORM"]]:
        world.set_lighting_mode(sample[0])
        weather.set_mode(sample[1])
        weather._advance_atmosphere(2.0)
        board.campus_art._process(0.26)
        if not await capture(sample[2]):
            return "missing lighting preview: " + str(sample[2])
        if sample[0] == 3 and world.sky_environment.tonemap_exposure <= day:
            return "missing low-light compensation"
    world.set_lighting_mode(initial_time)
    weather.set_mode(initial_weather)
    weather._advance_atmosphere(7.0)
    board.campus_art._process(0.26)
    board.hud.visible = false
    var t: float = board.elapsed
    tick(45)
    if toy.layers != original_layers or t != board.elapsed or board.panel.visible or not board.saved_layers.is_empty():
        return "photo mode must suspend play"
    board.hud.visible = true
    if not until("absent") or board.marks != 0:
        return "idle credit"
    tick(100)
    tick(2,0.04)
    if not until("stop"):
        return "retry did not start"
    tick(8,0.05)
    if board.state != "caught" or board.misses != 1 or not await capture("CAUGHT"):
        return "movement must fail the round"
    for n in 3:
        if not until("go"):
            return "go phase missing"
        tick(20,0.05 if n != 1 else -0.05)
        if not until("warn") or not until("stop"):
            return "missing warning"
        tick(16)
        if board.dean.lids[0].visible:
            return "sleeping on watch"
        if not until("pass" if n == 2 else "go") or board.marks != n+1:
            return "mark %d not earned" % (n+1)
    tick(23)
    if not board.dean.confetti.visible or not await capture("HONOURS"):
        return "missing celebration"
    tick(250)
    if board.completed != 1 or board.armed:
        return "one win per visit"
    player.position.z = 4
    tick(2)
    if toy.layers != original_layers or not board.armed or board.marks != 0 or not board.saved_layers.is_empty():
        return "failed to rearm"
    player.global_position = spawn
    print("PASS: M35 invitation, hold, absence, catch, three legal rounds, one win, rearm and HUD")
    return ""
