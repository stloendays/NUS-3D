extends Node
## The weather controller still owns climate, fog and the base horizon colour.
@onready var world: UTownWorld = $"../../World"
@onready var lawn = $"../../GreenDining"
var gradient := ProceduralSkyMaterial.new()
var cooldown := 0.0

func _ready() -> void:
    var sky := Sky.new()
    gradient.sky_curve = 1.25
    gradient.sun_angle_max = 4.0
    gradient.sun_curve = 0.15
    sky.sky_material = gradient
    world.sky_environment.sky = sky
    # Avoid the extra specular contribution from a sky on the daylight palette.
    world.sky_environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
    # Roll off sunlit whites before they clip in the Compatibility renderer.
    world.sky_environment.tonemap_mode = Environment.TONE_MAPPER_REINHARDT
    world.sky_environment.tonemap_white = 2.45
    world.sky_environment.background_mode = Environment.BG_SKY
    _process(0)
    var rng := RandomNumberGenerator.new()
    rng.seed = 3507
    var petals := []
    var crowns := []
    for centre in world.generated_tree_positions:
        for i in 4:
            var angle := i*PI*0.5 + rng.randf()
            var p := centre + Vector3(1.3*cos(angle),rng.randf_range(4.8,6.1),1.3*sin(angle))
            crowns.append([p,Vector3(3.2,2.35,3.0),Color(["589e78","368570","7db760","a6c96d"][i]),0.0])
    for patch in 125:
        var hub := Vector3(rng.randf_range(-32,32),0.0,rng.randf_range(-34,30))
        var tone := Color(["ffe279","fff7df","ff7f61","ffadc6"][patch%4])
        for i in 6:
            var p := hub + Vector3(rng.randf_range(-1,1),0,rng.randf_range(-1,1))
            if not lawn.is_clear_lawn_point(Vector2(p.x,p.z),0.2):
                continue
            var h := rng.randf_range(0.14,0.28)
            petals.append([p+Vector3.UP*h*0.5,Vector3(0.04,h,0.04),Color("398559"),0.0])
            petals.append([p+Vector3(0.042,h*0.43,0),Vector3(0.06,0.19,0.08),Color("77bc60"),-0.8])
            for j in 4:
                var offset := Vector3(cos(j*PI*0.5),0,sin(j*PI*0.5))*0.055
                petals.append([p+offset+Vector3.UP*h,Vector3(0.10,0.07,0.1),tone,0.0])
            petals.append([p+Vector3.UP*(h+0.025),Vector3.ONE*0.082,Color("ffa52f"),0.0])
    _plant("FlowerMeadow",petals,38)
    _plant("PaintedCanopy",crowns,120)

func _plant(title: String, items: Array, limit: float) -> void:
    if items.is_empty():
        return
    var cluster := MultiMeshInstance3D.new()
    cluster.name = title
    var mat := StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.roughness = 1.0
    var mesh := SphereMesh.new()
    mesh.radial_segments = 7
    mesh.rings = 3
    mesh.material = mat
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.use_colors = true
    batch.mesh = mesh
    batch.instance_count = items.size()
    for i in items.size():
        var row: Array = items[i]
        batch.set_instance_transform(i,Transform3D(Basis(Vector3.BACK,row[3])*Basis.from_scale(row[1]),row[0]))
        batch.set_instance_color(i,row[2])
    cluster.multimesh = batch
    cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    cluster.visibility_range_end = limit
    add_child(cluster)

func _process(delta: float) -> void:
    # Use the interpolated lighting, not the selected preset or screen contents:
    # no exposure pumping when the player turns, or from lightning and UI.
    var sun := world.sunlight.light_energy
    var fill := world.sky_environment.ambient_light_energy
    var low_light := 1.0 - smoothstep(0.32, 1.30, sun + fill)
    var env := world.sky_environment
    # GLES3 blends the shadowed sun as a second sRGB pass, after tonemapping.
    # Compensate that pass only; shadow-free quality presets use one pass.
    var separate_sun := world.sunlight.shadow_enabled and RenderingServer.get_current_rendering_method() == "gl_compatibility"
    var exposure := lerpf(0.92, 1.32, low_light)
    if separate_sun:
        exposure *= lerpf(0.48, 0.66, low_light)
    env.tonemap_exposure = exposure
    # Decouple the illustrated sky from surface lighting and distance haze.
    env.background_energy_multiplier = lerpf(1.34, 0.96, low_light) / exposure
    env.fog_sky_affect = 0.12
    cooldown -= delta
    if cooldown > 0:
        return
    cooldown = 0.25
    var tint := world.sky_environment.background_color
    # Keep the horizon near the weather palette and pull cyan into the zenith.
    tint *= Color(0.82, 0.97, 1.0)
    if gradient.sky_horizon_color.is_equal_approx(tint):
        return
    gradient.sky_horizon_color = tint
    gradient.ground_horizon_color = tint
    gradient.ground_bottom_color = tint.darkened(0.6)
    gradient.sky_top_color = tint * Color(0.26,0.65,1.0)
