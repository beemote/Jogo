extends RefCounted
class_name RegrasCercado
# REGRAS DO CERCADO DE ANIMAIS NA FAZENDA — portado de src/regras/cercado.js do HTML (dono 18/10): a fazenda é dividida em quadras de 8×8
# (8×8 = 1, 16×16 = 4, 32×32 = 16, guilda = 64); cada quadra é plantação ou cercado; a janela do espantalho troca a QUANTIDADE de cercado
# (farm.json → cercado.opcoes); as quadras do prédio/poço/placa ficam sempre plantação; limite de animais: cercado.maxAnimais. F = farm.json.

static func cfg(F: Dictionary) -> Dictionary:
	var C: Dictionary = F.get("cercado", {})
	return {"maxAnimais": int(C.get("maxAnimais", 6)), "opcoes": C.get("opcoes", {"P": [0, 1], "M": [0, 0.5, 1], "G": [0, 0.25, 0.5, 0.75, 1], "GUILDA": [0, 0.25, 0.5, 0.75, 1]})}

static func layout(F: Dictionary, kind, size) -> Dictionary:   # quadras: tamanho, grade e as travadas (prédio, poço, placa); {} = sem quadras
	var Ly: Dictionary = F.get("plots", {}).get(kind, {}).get("layout", {})
	var Q = Ly.get("quadras")
	if not Q is Dictionary:
		return {}
	var s := float(Q.get("tam")) if Q.get("tam") else float(size) / float(Q.get("grade", 8))
	var g := maxi(1, roundi(float(size) / s))
	var locked := {}
	var lock := func(r) -> void:
		if not r is Array:
			return
		for j in range(int(r[1]), int(r[1]) + int(r[3])):
			for i in range(int(r[0]), int(r[0]) + int(r[2])):
				locked["%d,%d" % [floori(i / s), floori(j / s)]] = true
	for p in Ly.get("predios", []):
		lock.call(p.get("terra"))
		lock.call(p.get("colisao"))
	for w in Ly.get("agua", []):
		lock.call(w.get("colisao"))
	lock.call(Ly.get("placa", {}).get("colisao") if Ly.get("placa") is Dictionary else null)
	return {"g": g, "s": s, "locked": locked, "nome": Ly.get("predios", [{}])[0].get("nome") if Ly.get("predios", []).size() else null}

static func quadras(F: Dictionary, kind, size, frac: float) -> Array:
	var L := layout(F, kind, size)
	if L.is_empty():
		return []
	var g: int = L.g
	var out := []
	if g >= 4:
		var m := g / 2
		var n := roundi(frac * 4)
		for q in [[0, 0], [1, 0], [0, 1], [1, 1]].slice(0, n):
			for y in range(q[1] * m, (q[1] + 1) * m):
				for x in range(q[0] * m, (q[0] + 1) * m):
					out.append("%d,%d" % [x, y])
	else:
		for k in roundi(frac * g * g):
			out.append("%d,%d" % [k % g, k / g])
	return out.filter(func(k): return not L.locked.has(k))

static func fracao_atual(F: Dictionary, h: Dictionary) -> Variant:
	var q: Dictionary = h.get("quadras", {}) if h.get("quadras") is Dictionary else {}
	var atual: Array = q.keys().filter(func(k): return q[k] == "cercado")
	atual.sort()
	for f in cfg(F).opcoes.get(h.kind, []):
		var l := quadras(F, h.kind, h.size, float(f))
		l.sort()
		if l == atual:
			return f
	return null

static func nome(f: float) -> String:
	return "Nenhum" if f == 0 else ("Tudo" if f == 1 else ("Metade" if f == 0.5 else ("1/4" if f == 0.25 else ("3/4" if f == 0.75 else "%d%%" % roundi(f * 100)))))
