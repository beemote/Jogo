class_name Boneco extends SubViewportContainer
## Personagem vivo dentro de uma janela: veste na hora o que está equipado e gira com o dedo.
var palco := SubViewport.new()
var corpo: Node3D
var esq: Skeleton3D
var anim: AnimationPlayer
var ultimo := ""
var gira := 0.35
var solta := 0.0

func _init(tam := Vector2(210, 400)) -> void:
	stretch = true; custom_minimum_size = tam; mouse_filter = MOUSE_FILTER_STOP; palco.own_world_3d = true; palco.transparent_bg = true; palco.msaa_3d = Viewport.MSAA_4X; add_child(palco)
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("2a2430"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a8a8c8"); e.ambient_light_energy = 0.7; w.environment = e; palco.add_child(w)
	for d in [[-35, 35, "ffe8c8", 1.4], [-15, -140, "9ab8ff", 0.6]]: var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(d[0], d[1], 0); l.light_color = Color(d[2]); l.light_energy = d[3]; palco.add_child(l)
	var k := Camera3D.new(); palco.add_child(k); k.fov = 28; k.position = Vector3(0, 1.25, 4.9); k.rotation.x = -0.052
	corpo = Pecas.cena("gente").instantiate(); palco.add_child(corpo); esq = corpo.find_children("*", "Skeleton3D", true, false)[0]; anim = Pecas.anima(corpo); corpo.rotation.y = gira
func veste(visual: Dictionary, eq: Dictionary) -> void:
	var a := var_to_str([visual, eq]); if a == ultimo: return
	var troca := ultimo != ""; ultimo = a; Jogador.pinta(corpo, visual, eq)
	for x in esq.get_children(): if x is BoneAttachment3D: esq.remove_child(x); x.queue_free()
	Jogador.arma(esq, eq, {}); anim.play("parado" + Jogador.pegada(eq), 0.2 if troca else 0.0)
	if troca: solta = TAU   # dá uma volta para mostrar a peça nova
func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseMotion and e.button_mask & 1) or e is InputEventScreenDrag: gira += e.relative.x * 0.012; solta = 0.0; accept_event()
func _process(d: float) -> void:
	if solta > 0.0: var p := minf(solta, (2.0 + solta * 1.6) * d); solta -= p; gira += p
	corpo.rotation.y = gira
