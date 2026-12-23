extends RefCounted
class_name RegrasPacotes
# REGRAS DOS PACOTES — portado de src/regras/pacotes.js do HTML (dono 14/10): o pacote é feito na Máquina de Pacotes de uma cidade (origem)
# e pode ser entregue em QUALQUER Guilda de Transportes (menos na própria cidade de origem); o pagamento cresce com a distância (valor base
# da dificuldade × multiplicador); a produção leva poucos segundos. packages.json → regras. D = os dados do jogo.

static func cfg(D: Dictionary) -> Dictionary:
	var R: Dictionary = D.get("packages", {}).get("regras", {})
	return {"producaoSeg": R.get("producaoSeg", 5), "tilesPorMult": R.get("tilesPorMult", 400), "multMax": R.get("multMax", 5), "multMin": R.get("multMin", 1), "multMaxDist": R.get("multMaxDist", R.get("multMax", 5)), "zonaMult": R.get("zonaMult", {}),
		"faixas": R.get("faixas", [{"ate": 300, "rota": "Curta"}, {"ate": 600, "rota": "Média"}, {"ate": 900, "rota": "Longa"}, {"ate": 1e9, "rota": "Muito longa"}])}

static func cidade(D: Dictionary, regiao) -> Variant:
	var t = D.get("world", {}).get("net", {}).get("towns", {}).get(regiao)
	return Vector2(float(t[0]), float(t[1])) if t is Array else null

static func distancia(D: Dictionary, a, b) -> Variant:
	var A = cidade(D, a)
	var B = cidade(D, b)
	return roundi(A.distance_to(B)) if A != null and B != null else null

static func viagem(D: Dictionary, origem, entrega) -> Dictionary:
	if not origem or not entrega or origem == entrega:
		return {}
	var d = distancia(D, origem, entrega)
	if d == null:
		return {}
	var C := cfg(D)
	# dono 31/10 (HTML 8.445): distância (até multMaxDist) × zona do destino (paz/neutra/PvP — regras.zonaMult), no máximo multMax
	var md := minf(float(C.multMaxDist), maxf(float(C.multMin), 1 + float(d) / float(C.tilesPorMult)))
	var zona = null
	for rg in D.get("regions", {}).get("regions", []):
		if rg.get("id") == entrega:
			zona = rg.get("zone")
	var zm := float(C.zonaMult.get(zona, 1)) if zona != null else 1.0
	var mult := minf(float(C.multMax), maxf(float(C.multMin), roundf(md * zm * 20) / 20))
	var rota: String = C.faixas[-1].rota
	for f in C.faixas:
		if d < float(f.ate):
			rota = f.rota
			break
	return {"tiles": d, "mult": mult, "zona": zona, "rota": rota}

static func valor_ouro(D: Dictionary, p: Dictionary, origem, entrega) -> Variant:
	var v := viagem(D, origem, entrega)
	if v.is_empty() or p.is_empty():
		return null
	var dif = D.get("packages", {}).get("difficulty", {}).get(str(p.get("difficulty")))
	var base := float(dif.get("base")) if dif is Dictionary and dif.get("base") != null else float(p.get("rewardGold", 0))
	return roundi(base * v.mult)

static func cidades_entrega(D: Dictionary) -> Array:
	var out := []
	for p in D.get("packages", {}).get("packages", []):
		if not p.origin in out:
			out.append(p.origin)
	return out

static func eh_peixe(id) -> bool:
	return str(id).begins_with("ITM_PEIXE_")

static func confere(p: Dictionary, inv: Array) -> Dictionary:
	var linhas := []
	for r in p.get("receita", []):
		var l: Dictionary = r.duplicate()
		var tem := 0
		for s in inv:
			if not s is Dictionary:
				continue
			if r.get("grupo") == "peixe":
				if eh_peixe(s.id):
					tem += 1
			elif s.id == r.get("item") and s.get("meta") == null:
				tem += int(s.get("qty", 1))
		l.tem = tem
		linhas.append(l)
	return {"linhas": linhas, "ok": linhas.all(func(l): return int(l.tem) >= int(l.qtd))}

static func consome(p: Dictionary, inv: Array) -> void:
	for r in p.get("receita", []):
		if r.get("grupo") == "peixe":
			var n := int(r.qtd)
			for i in inv.size():
				if n <= 0:
					break
				if inv[i] is Dictionary and eh_peixe(inv[i].id):
					inv[i] = null
					n -= 1
		else:
			Regras.tirar(inv, r.item, int(r.qtd))

static func da_maquina(D: Dictionary, origem) -> Array:
	var vis := {}
	var out := []
	for p in D.get("packages", {}).get("packages", []):
		if p.origin == origem and not vis.has(p.name):
			vis[p.name] = true
			out.append(p)
	return out
