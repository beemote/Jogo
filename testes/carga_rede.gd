extends SceneTree
## Muita gente no mesmo servidor: quanto processador e quanta banda. godot --headless -s res://testes/carga_rede.gd -- --porta=N --n=60 --mapas=4
class Robo:
	var ws := WebSocketPeer.new()
	var i := 0
	var f := 0
	var pos := Vector2.ZERO
	var zona := ""
	var rx := 0
var R: Array = []
var t := 0.0
var lat: Array = []
func arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + n + "="): return a.get_slice("=", 1)
	return d
func _initialize() -> void:
	Engine.max_fps = 30; var zs := ["porto_ipe", "lumiar"]
	for k in int(arg("n", "60")): var r := Robo.new(); r.i = k; r.zona = zs[k % int(arg("mapas", "2"))]; r.ws.inbound_buffer_size = 1 << 19; r.ws.max_queued_packets = 4096; r.ws.connect_to_url("ws://127.0.0.1:" + arg("porta", "7799")); R.append(r)
func m(r: Robo, a: Array) -> void: r.ws.put_packet(var_to_bytes(a))
func _process(d: float) -> bool:
	t += d; var tique := int(t * 10) != int((t - d) * 10)
	for r in R:
		r.ws.poll(); if r.ws.get_ready_state() != WebSocketPeer.STATE_OPEN: continue
		if r.f == 0: r.f = 1; m(r, ["entra", "robo%d" % r.i, "x", true, 1])
		while r.ws.get_available_packet_count() > 0:
			var b: PackedByteArray = r.ws.get_packet(); if t > 10: r.rx += b.size()
			var x = bytes_to_var(b)
			if x[0] == "dentro": m(r, ["nome", 0, "Robo %d" % r.i])
			if x[0] == "nome": m(r, ["joga", 0, "Robo %d" % r.i]); m(r, ["canal", r.zona, {"visual": {}, "equip": {}, "forca": 1}, e(r), []]); r.f = 2
			if x[0] == "pong" and t > 10: lat.append(Time.get_ticks_msec() - x[1])
		if r.f == 2 and tique: m(r, ["e", e(r)]); if randf() < 0.1: m(r, ["r", ["h", "esp_corte", Vector3.ZERO]])
		if r.f == 2 and randf() < 0.02: m(r, ["ping", Time.get_ticks_msec()])
	if t > 30:
		var s := 0; for r in R: s += r.rx
		lat.sort(); print("ligados ", R.filter(func(r): return r.f == 2).size(), "  recebe por jogador %.1f KB/s" % (s / 20.0 / R.size() / 1024), "  demora mediana ", lat[lat.size() / 2], " ms, pior 5%% " % [], lat[int(lat.size() * 0.95)], " ms"); return true
	return false
func e(r: Robo) -> PackedFloat32Array: r.pos = Vector2(cos(t + r.i), sin(t + r.i)) * 20; return PackedFloat32Array([r.pos.x, 2, r.pos.y, t, 100, 100, 50, 16, 5, 1, 10, 0.2])
