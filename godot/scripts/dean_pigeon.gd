extends Node3D
## A single toy-theatre rig. +Z is the front. No external models or textures.
const INK = "24304c"
const CREAM = "fff3cd"
const GOLD = "ffb72f"
const MINT = "4be3ac"
const POP = "ff5750"
const INDIGO = "424990"
var mats := {}
var sphere := SphereMesh.new()
var cube := BoxMesh.new()
var head := Node3D.new()
var torso := Node3D.new()
var wings: Array[Node3D] = []
var eyes: Array[Node3D] = []
var lids: Array[Node3D] = []
var brows: Array[Node3D] = []
var hat := Node3D.new()
var tassel := Node3D.new()
var dial := StandardMaterial3D.new()
var chips: Array[MeshInstance3D] = []
var confetti := MultiMeshInstance3D.new()
var time := 0.0
var burst_time := 0.0
var face_target := 0.0

func _paint(hex: String) -> StandardMaterial3D:
    if not mats.has(hex):
        var m := StandardMaterial3D.new()
        m.albedo_color = Color(hex)
        m.roughness = 0.79
        m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
        mats[hex] = m
    return mats[hex]

func _part(parent: Node3D, kind: Mesh, at: Vector3, size: Vector3, hex: String) -> MeshInstance3D:
    var obj := MeshInstance3D.new()
    obj.mesh = kind
    obj.position = at
    obj.scale = size
    obj.material_override = _paint(hex)
    obj.visibility_range_end = 75.0
    parent.add_child(obj)
    return obj

func _oval(parent: Node3D, at: Vector3, size: Vector3, hex: String) -> MeshInstance3D:
    return _part(parent, sphere, at, size, hex)

func _box(parent: Node3D, at: Vector3, size: Vector3, hex: String) -> MeshInstance3D:
    return _part(parent, cube, at, size, hex)

func _ready() -> void:
    sphere.radial_segments = 16
    sphere.rings = 8
    _platform()
    # The bird's feet stay planted on the book cover as its head bobs.
    add_child(torso)
    torso.position.y = 0.52
    _oval(torso, Vector3(0,0.71,0), Vector3(1.60,1.53,1.34), INDIGO)
    _oval(torso, Vector3(0,0.70,0.29), Vector3(1.25,1.33,0.94), CREAM)
    _oval(torso, Vector3(0,1.23,0), Vector3(1.47,0.49,1.42), "169a91")
    _oval(torso, Vector3(0,1.20,0.04), Vector3(1.47,0.29,1.48), "52d9bd")
    torso.add_child(head)
    head.position.y = 1.66
    _oval(head, Vector3.ZERO, Vector3(1.64,1.42,1.44), "8398d5")
    _oval(head, Vector3(0,-0.15,0.37), Vector3(1.43,0.99,0.91), "d6e5f3")
    for s in [-1.0,1.0]:
        var foot := _oval(self, Vector3(s*0.32,0.51,0.32), Vector3(0.42,0.19,0.50), "f78836")
        foot.rotation.y = s*0.2
        var wing := Node3D.new()
        torso.add_child(wing)
        wing.position = Vector3(s*0.68,1.06,0.0)
        _oval(wing,Vector3(0,-0.34,0.02),Vector3(0.47,0.96,0.8),INK)
        _oval(wing,Vector3(0,-0.30,0.09),Vector3(0.50,0.78,0.78),"546cb6")
        _oval(wing,Vector3(0,-0.51,0.14),Vector3(0.48,0.22,0.73),GOLD)
        wings.append(wing)
        # Ruby bow tie, cheeks and round, thick-rimmed spectacles.
        _oval(torso,Vector3(s*0.16,1.05,0.77),Vector3(0.37,0.26,0.17),"e7444c").rotation.z = s*0.32
        _oval(head,Vector3(s*0.51,-0.14,0.693),Vector3(0.25,0.11,0.092),"ff9980")
        var socket := Node3D.new()
        head.add_child(socket)
        socket.position = Vector3(s*0.317,0.076,0.701)
        socket.rotation.y = s*0.24
        _oval(socket,Vector3.ZERO,Vector3(0.677,0.675,0.20),INK)
        _oval(socket,Vector3(0,0,0.042),Vector3(0.585,0.584,0.203),"fffae5")
        var pupil := Node3D.new()
        socket.add_child(pupil)
        pupil.position = Vector3(-s*0.065,-0.018,0.137)
        _oval(pupil,Vector3.ZERO,Vector3(0.205,0.271,0.075),INK)
        _oval(pupil,Vector3(-0.041,0.06,0.031),Vector3.ONE*0.065,"ffffff")
        eyes.append(pupil)
        lids.append(_oval(socket, Vector3(0,-0.04,0.15),Vector3(0.33,0.053,0.06),INK))
        brows.append(_oval(socket,Vector3(0,0.318,0.06),Vector3(0.366,0.095,0.15),INK))
    _oval(torso,Vector3(0,1.04,0.826),Vector3.ONE*0.21,POP)
    _oval(head,Vector3(0,-0.228,0.873),Vector3(0.385,0.15,0.32),"c45b28")
    _oval(head,Vector3(0,-0.155,0.895),Vector3(0.435,0.182,0.38),GOLD)
    head.add_child(hat)
    hat.position.y = 0.586
    _oval(hat,Vector3.ZERO,Vector3(1.31,0.46,1.25),INK)
    _box(hat,Vector3(0,0.16,0),Vector3(1.48,0.09,1.48),GOLD).rotation.y = 0.76
    _box(hat,Vector3(0,0.218,0),Vector3(1.50,0.096,1.5),INK).rotation.y = 0.76
    _oval(hat,Vector3(0,0.28,0),Vector3(0.16,0.09,0.16),GOLD)
    _box(hat,Vector3(0.435,0.273,0.046),Vector3(0.91,0.037,0.043),GOLD).rotation.y = -0.094
    hat.add_child(tassel)
    tassel.position = Vector3(0.89,0.264,0.083)
    _box(tassel, Vector3(0,-0.22,0),Vector3(0.036,0.47,0.036),GOLD)
    _oval(tassel, Vector3(0,-0.491,0),Vector3(0.127,0.233,0.127),GOLD)
    _make_confetti()
    animate(0.0,"idle",0)

func _platform() -> void:
    # Three pages of an extremely short thesis.
    for i in 2:
        var book := Node3D.new()
        add_child(book)
        book.rotation.y = [0.14,-0.07][i]
        book.position.y = 0.126 + i*0.2
        var hue: String = ["0f7687","d44f46"][i]
        _box(book, Vector3.ZERO,Vector3(2.06,0.153,1.37),CREAM)
        for side in [-1,1]:
            _box(book,Vector3(0,side*0.086,0),Vector3(2.16,0.027,1.45),hue)
        _box(book,Vector3(-1.02,0,0),Vector3(0.137,0.182,1.44),hue)
        _box(book,Vector3(0.54,0,0.718),Vector3(0.145,0.188,0.12),GOLD)
    var ring := TorusMesh.new()
    ring.inner_radius = 1.47
    ring.outer_radius = 1.55
    ring.rings = 48
    ring.ring_segments = 6
    var band := _part(self,ring,Vector3(0,0.05,0),Vector3(1,0.35,1),CREAM)
    dial.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    band.material_override = dial
    var safety := StaticBody3D.new()
    safety.name = "Books"
    var shape := CylinderShape3D.new()
    shape.height = 2.5
    shape.radius = 0.92
    var hit := CollisionShape3D.new()
    hit.position.y = 1.25
    hit.shape = shape
    add_child(safety)
    safety.add_child(hit)
    for i in 3:
        chips.append(_oval(self,Vector3((i-1)*0.29,0.30,0.764),Vector3(0.18,0.18,0.16),INK))

func _make_confetti() -> void:
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.use_colors = true
    mm.mesh = cube
    mm.instance_count = 42
    confetti.multimesh = mm
    confetti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var paper := StandardMaterial3D.new()
    paper.vertex_color_use_as_albedo = true
    paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    confetti.material_override = paper
    for i in mm.instance_count:
        mm.set_instance_color(i,Color([POP,GOLD,CREAM,MINT,"997cff"][i%5]))
    add_child(confetti)
    confetti.hide()

func celebrate() -> void:
    burst_time = 1.8

func animate(dt: float, pose: String, marks: int) -> void:
    time += dt
    var nap := pose == "go"
    var stern := pose == "caught" or pose == "stop"
    var cheer := pose == "pass"
    var blink := nap or (pose == "idle" and fmod(time,3.0) < 0.14)
    var swing := sin(time*3.5)
    var alpha := 1.0-exp(-dt*13.0)
    head.rotation.z = lerp_angle(head.rotation.z,0.33 if nap else (-0.2 if stern else 0.06*swing),alpha)
    head.rotation.x = lerp_angle(head.rotation.x,0.34 if nap else -0.08 if cheer else 0.02*swing,alpha)
    head.position.y = 1.66 + 0.045*swing - (0.14 if nap else 0.0)
    torso.rotation.y = lerp_angle(torso.rotation.y,face_target,alpha)
    hat.position.y = 0.586 + (0.68*absf(sin(time*5.5)) if cheer else 0.0)
    hat.rotation.z = 0.21*sin(time*5.5) if cheer else -0.09
    tassel.rotation.z = 0.3*sin(time*4.5) - head.rotation.z
    dial.albedo_color = Color(POP if stern else GOLD if pose in ["warn","idle"] else MINT)
    for i in 2:
        var sign_x := -1.0 if i == 0 else 1.0
        wings[i].rotation.z = lerp_angle(wings[i].rotation.z,sign_x*(2.30+0.46*sin(time*12.0) if cheer else 1.50 if stern else 0.21+0.1*swing),alpha)
        eyes[i].visible = not blink
        lids[i].visible = blink
        brows[i].rotation.z = sign_x*(0.43 if stern else -0.18)
    for i in 3:
        chips[i].material_override = _paint(GOLD if i < marks else INK)
    burst_time = maxf(0,burst_time-dt)
    confetti.visible = burst_time > 0
    if confetti.visible:
        var t := 1.8-burst_time
        for i in confetti.multimesh.instance_count:
            var a := i*2.40
            var p := Vector3(cos(a),0,sin(a))*(0.25+t*(1.04+i%4*0.34))
            p.y = 2.1+t*(3.8+float(i%7)*0.4)-5.5*t*t
            var basis_spin := Basis.from_euler(Vector3(t*8.0,a,t*6.0+a))
            basis_spin = basis_spin.scaled(Vector3(0.078,0.113,0.027) if p.y > 0.05 else Vector3.ZERO)
            confetti.multimesh.set_instance_transform(i,Transform3D(basis_spin,p))
