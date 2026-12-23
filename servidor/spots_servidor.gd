extends Node
class_name SpotsServidor
# PONTOS DE PESCA VIVOS, OS MESMOS PARA TODOS — portado de server/src/spots.js do HTML (S6; fishing.json → ciclo). O servidor manda: no mar o
# cardume nasce FECHADO e abre por abertoMin com a Ração para Peixe (o item sai no servidor); depois some por sumidoMin e reaparece num
# lugar sorteado (pool do ponto e as posições dos pontos da mesma região/água); lago e rio nascem abertos; os "sempreAbertos" (laguinho do
# tutorial) nunca somem. Todos recebem o mesmo estado ("spots:estado") e a pesca só lança onde o cardume está aberto.

var mundo: MundoServidor
var st := {}   # id → { x, y, fase: "fechado" | "aberto" | "sumido", ate }

func _init(m: MundoServidor) -> void:
	mundo = m

static func FI() -> Dictionary:
	return Dados.tabelas.get("fishing", {})

static func agora() -> int:
	return int(Time.get_unix_time_from_system() * 1000)

func _ready() -> void:
	tick()
	var t := Timer.new()
	t.wait_time = 10.0
	t.timeout.connect(tick)
	add_child(t)
	t.start()

func nascer(sp: Dictionary) -> Dictionary:
	var Ci: Dictionary = FI().get("ciclo", {})
	var usados := PackedVector2Array()
	for id in st:
		if id != sp.id and st[id].fase != "sumido":
			usados.append(Vector2(float(st[id].x), float(st[id].y)))
	var todos := []
	for o in FI().get("spots", []):
		if o.get("region") == sp.get("region") and o.get("env") == sp.get("env"):
			if o.get("pool") is Array:
				todos.append_array(o.pool)
			else:
				todos.append([o.x, o.y])
	var livres := []
	for p in todos:   # laço simples (função anônima aqui deixava o servidor 3 s mais lento para subir)
		var v := Vector2(float(p[0]), float(p[1]))
		var ok := true
		for u in usados:
			if u.distance_squared_to(v) < 64:
				ok = false
				break
		if ok:
			livres.append(p)
	var lista: Array = livres if livres.size() else (todos if todos.size() else [[sp.x, sp.y]])
	var p: Array = lista[randi() % lista.size()]
	var fechado: bool = sp.get("env") in Ci.get("precisaRacao", ["Mar"])
	return {"x": p[0], "y": p[1], "fase": "fechado" if fechado else "aberto", "ate": 0 if fechado else agora() + int(float(Ci.get("abertoMin", 30)) * 60000)}

func tick() -> void:
	var Ci: Dictionary = FI().get("ciclo", {})
	var mud := []
	for sp in FI().get("spots", []):
		var s = st.get(sp.id)
		if s == null:
			st[sp.id] = nascer(sp)
			mud.append(sp.id)
		elif s.fase == "aberto" and s.ate and agora() > int(s.ate):
			if sp.id in Ci.get("sempreAbertos", []):
				s.ate = agora() + int(float(Ci.get("abertoMin", 30)) * 60000)
			else:
				s.fase = "sumido"
				s.ate = agora() + int(float(Ci.get("sumidoMin", 30)) * 60000)
				mud.append(sp.id)
		elif s.fase == "sumido" and agora() > int(s.ate):
			st[sp.id] = nascer(sp)
			mud.append(sp.id)
	if mud.size():
		avisar(mud)

func avisar(ids := []) -> void:
	var e := {}
	for id in (ids if ids.size() else st.keys()):
		e[id] = st[id]
	if mundo == null:
		return
	for o in mundo.conexoes.values():
		if o.get("pers") != null:
			Rede.avisar(o.id, "spots:estado", {"s": e, "tudo": ids.is_empty()})

func aberto(id) -> bool:
	var s = st.get(id)
	return s == null or s.fase == "aberto"

func lugar(id) -> Variant:
	var s = st.get(id)
	return [s.x, s.y] if s != null and s.fase != "sumido" else null

func abrir_teste(id) -> void:
	if st.has(id):
		st[id].fase = "aberto"
		st[id].ate = agora() + 3600000

# spot:racao — a ração sai no servidor e ele abre o cardume para todos
func racao(cx: Dictionary, m: Dictionary) -> Dictionary:
	var Ci: Dictionary = FI().get("ciclo", {})
	var sp = null
	for x in FI().get("spots", []):
		if x.id == m.get("spot"):
			sp = x
	var s = st.get(sp.id) if sp != null else null
	var item := str(Ci.get("racao", "ITM_RACAO_PEIXE_v01"))
	if s == null or s.fase == "sumido":
		return {"erro": "Chegue perto de um spot de pesca fechado no mar e use a ração."}
	if s.fase == "aberto":
		return {"erro": "Este spot já está aberto (fecha em %d min)." % ceili((int(s.ate) - agora()) / 60000.0) if s.ate else "Spot de lago/rio não precisa de ração."}
	var p = cx.get("pos")
	var dist := (float(sp.get("radius", 6)) + float(Dados.obter("servidor").get("spots", {}).get("racaoDistanciaTiles", 12))) * 32
	if p is Dictionary and Vector2(float(p.x), float(p.y)).distance_to(Vector2(float(s.x) * 32, float(s.y) * 32)) > dist:
		return {"erro": "Chegue perto do cardume."}
	var adm: bool = cx.get("conta") is Dictionary and cx.conta.get("admin", false)
	if sp.get("env") == "Mar" and not (p is Dictionary and p.get("barco")) and not cx.get("aBordo") and not cx.get("noBarco") and not adm:   # dono 30/10 (8.426): a pé a ração era gasta e a pesca não começava
		return {"erro": "No mar só se pesca de barco: suba no barco e jogue a ração de lá (a pé, pesque nos lagos e rios)."}
	if not Regras.tirar(cx.ch.inventory, item, 1):
		return {"erro": "Você não tem Ração para Peixe."}
	cx.sujo = true
	Rede.avisar(cx.id, "pers:itens", ItensServidor.foto(cx.ch))
	s.fase = "aberto"
	s.ate = agora() + int(float(Ci.get("abertoMin", 30)) * 60000)
	avisar([sp.id])
	return {"ok": true, "ate": s.ate}
