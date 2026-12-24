extends RefCounted
class_name Mapa
# O MAPA ASSADO (Etapa 3): lê mapa/indice.json e mapa/pedacos/b_<bx>_<by>.json.gz (gerados por tools/assar_mapa.mjs a partir do
# WorldGen do HTML — o mapa é idêntico ao do HTML). Usado pelo JOGO (desenhar) e pelo SERVIDOR (colisão, água, onde nascem os monstros).
#   var m := Mapa.new()
#   var p := m.pedaco(cx, cy)   → { cx, cy, x0, y0, G, G2, D, BR, BRV, R1, R2 (PackedInt32Array: gid de cada ladrilho; vazio = sem a camada),
#                                  COL, BCOL, nomob (PackedByteArray), V (vértices 33×33), packs (bioma de cada ladrilho), est, props, npcs, mobs,
#                                  rg/rr (região de cada ladrilho; rr = a que manda nos monstros/recursos), lf (perto de fazenda: bit 1 = margem
#                                  farm.semMonstros, bit 2 = margem 4), semMob (pedaço colado numa vila), centro { rid, pack } }
#   m.regiao(px, py), m.regiao_res(px, py), m.perto_fazenda(px, py, bit), m.vilas()  — usados pelo servidor dos monstros (Etapa 5)
# Coordenadas: ladrilho = 32 px do mundo; pedaço = 32×32 ladrilhos; bloco (arquivo) = 8×8 pedaços.

const T := 32
var indice: Dictionary = {}
var CH := 32
var _blocos := {}          # "bx,by" → { "cx,cy": pedaço cru }
var _ordem: Array = []     # blocos do mais antigo ao mais novo (cache limitado)
var max_blocos := 12
var _pedacos := {}         # "cx,cy" → pedaço já decodificado
var _ordem_p: Array = []
var max_pedacos := 400

func _init(caminho := "res://mapa") -> void:
	var t := FileAccess.get_file_as_string(caminho + "/indice.json")
	var j = JSON.parse_string(t) if t != "" else null
	indice = j if j is Dictionary else {}
	CH = int(indice.get("CH", 32))
	set_meta("pasta", caminho)

func pronto() -> bool:
	return not indice.is_empty()

func largura_tiles() -> int:
	return int(indice.get("larguraTiles", 0))

func altura_tiles() -> int:
	return int(indice.get("alturaTiles", 0))

func _bloco(bx: int, by: int) -> Dictionary:
	var k := "%d,%d" % [bx, by]
	if _blocos.has(k):
		return _blocos[k]
	var arq: String = get_meta("pasta") + "/pedacos/b_%d_%d.json.gz" % [bx, by]
	var d := {}
	if FileAccess.file_exists(arq):
		var bruto := FileAccess.get_file_as_bytes(arq).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		var j = JSON.parse_string(bruto.get_string_from_utf8())
		if j is Dictionary:
			d = j.get("pedacos", {})
	_blocos[k] = d
	_ordem.append(k)
	while _ordem.size() > max_blocos:
		_blocos.erase(_ordem.pop_front())
	return d

static func _u32(s) -> PackedInt32Array:
	return Marshalls.base64_to_raw(s).to_int32_array() if s is String else PackedInt32Array()

static func _u8(s) -> PackedByteArray:
	return Marshalls.base64_to_raw(s) if s is String else PackedByteArray()

# null = fora do mapa ou bloco ainda não assado
func pedaco(cx: int, cy: int) -> Variant:
	if cx < 0 or cy < 0 or cx >= int(indice.get("pedacosX", 0)) or cy >= int(indice.get("pedacosY", 0)):
		return null
	var k := "%d,%d" % [cx, cy]
	if _pedacos.has(k):
		return _pedacos[k]
	var b := int(indice.get("bloco", 8))
	var cru = _bloco(cx / b, cy / b).get(k)
	if cru == null:
		return null
	var p := {"cx": cx, "cy": cy, "x0": cx * CH, "y0": cy * CH}
	for c in ["G", "G2", "D", "BR", "BRV", "R1", "R2"]:
		p[c] = _u32(cru.get(c))
	for c in ["COL", "CB", "BCOL", "nomob", "V"]:   # COL = tudo que barra, por casa (monstro/servidor) · CB = só terreno, água e muro (o herói bate nisso + na forma exata das peças)
		p[c] = _u8(cru.get(c))
	var lista: Array = cru.get("packs", [])
	var idx := _u8(cru.get("pk"))
	var packs := []
	packs.resize(CH * CH)
	for i in CH * CH:
		packs[i] = lista[idx[i]] if idx.size() else (lista[0] if lista.size() else "")
	p.packs = packs
	for par in [["rg", "rgs"], ["rr", "rrs"]]:   # região de cada ladrilho (índice na lista; rr ausente = igual a rg)
		var l: Array = cru.get(par[1], [])
		var ix := _u8(cru.get(par[0]))
		p[par[1]] = l
		p[par[0]] = ix
	if p.rrs.is_empty():
		p.rrs = p.rgs
		p.rr = p.rg
	p.lf = _u8(cru.get("lf"))
	p.semMob = bool(cru.get("semMob", 0))
	p.centro = cru.get("centro", {})
	p.est = cru.get("est", {})
	p.props = cru.get("props", [])
	p.npcs = cru.get("npcs", [])
	p.mobs = cru.get("mobs", [])
	_pedacos[k] = p
	_ordem_p.append(k)
	while _ordem_p.size() > max_pedacos:
		_pedacos.erase(_ordem_p.pop_front())
	return p

# ---- perguntas que o jogo e o servidor fazem (em pixels do mundo)
func _no_pedaco(px: float, py: float) -> Array:   # [pedaço, índice do ladrilho] ou []
	var tx := floori(px / T)
	var ty := floori(py / T)
	if tx < 0 or ty < 0 or tx >= largura_tiles() or ty >= altura_tiles():
		return []
	var p = pedaco(tx / CH, ty / CH)
	return [] if p == null else [p, (ty - p.y0) * CH + (tx - p.x0)]

func bloqueado(px: float, py: float) -> bool:     # colisão a pé (fora do mapa = bloqueado)
	var r := _no_pedaco(px, py)
	return true if r.is_empty() else r[0].COL[r[1]] != 0

func parede(px: float, py: float) -> bool:         # só terreno, água e muro (as peças barram pela forma exata, no cliente)
	var r := _no_pedaco(px, py)
	return true if r.is_empty() else (r[0].CB[r[1]] if r[0].CB.size() else r[0].COL[r[1]]) != 0

func agua_aberta(px: float, py: float) -> bool:    # onde o barco anda (BCOL = 0)
	var r := _no_pedaco(px, py)
	return false if r.is_empty() else r[0].BCOL[r[1]] == 0

func agua(px: float, py: float) -> bool:           # como isWaterAt do HTML: o vértice do canto do ladrilho é água
	var tx := floori(px / T)
	var ty := floori(py / T)
	var p = pedaco(floori(float(tx) / CH), floori(float(ty) / CH)) if tx >= 0 and ty >= 0 else null
	if p == null:
		return false
	return p.V[(ty - p.y0) * (CH + 1) + (tx - p.x0)] == 0

func _reg(px: float, py: float, chave: String) -> String:
	var r := _no_pedaco(px, py)
	if r.is_empty():
		return ""
	var l: Array = r[0][chave + "s"]
	if l.is_empty():
		return ""
	var ix: PackedByteArray = r[0][chave]
	return str(l[ix[r[1]]] if ix.size() else l[0])

func regiao(px: float, py: float) -> String:       # regionAt do HTML
	return _reg(px, py, "rg")

func regiao_res(px: float, py: float) -> String:   # resRegionAt do HTML (terra dentro de um "mar" usa a região de terra mais perto)
	return _reg(px, py, "rr")

func perto_fazenda(px: float, py: float, bit := 1) -> bool:   # livreFazenda do HTML (bit 1 = margem semMonstros, bit 2 = margem 4)
	var r := _no_pedaco(px, py)
	return false if r.is_empty() or r[0].lf.is_empty() else (r[0].lf[r[1]] & bit) != 0

func andavel(px: float, py: float) -> bool:        # terra sem colisão (monstro de terra não entra na água)
	var r := _no_pedaco(px, py)
	return not r.is_empty() and r[0].COL[r[1]] == 0 and r[0].BCOL[r[1]] != 0

func vilas() -> Array:                             # WorldGen.towns: { id, x, y, r, area, capital } (em ladrilhos)
	return indice.get("towns", [])
