extends RefCounted
class_name TesteColeta
# ajuda dos testes de coleta (etapa6d, etapa6f)

# um ponto de coleta de nível 1 perto de um Teleportador: [região do teleportador, ponto, tipo]
static func achar_ponto(mapa: Mapa, D: Dictionary) -> Array:
	var TP: Dictionary = D.cities.teleportadores.pos
	var P: Dictionary = D.game.teleporteRegioes
	for rid in TP:
		var x := float(TP[rid][0]) * 32 + 16
		var y := (float(TP[rid][1]) + float(P.get("chegadaTiles", 2))) * 32 + 6
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				var p = mapa.pedaco(int(x / 32) / 32 + dx, int(y / 32) / 32 + dy)
				if p == null:
					continue
				for o in p.props:
					var kind := ColetaServidor.tipo_da_peca(o.id)
					if kind == "" or Vector2(float(o.x), float(o.y)).distance_to(Vector2(x, y)) > 150:
						continue
					var reg = null
					for r in D.regions.regions:
						if r.id == mapa.regiao_res(float(o.x), float(o.y)):
							reg = r
					if reg != null and not Coleta.no_de(D.resources, reg, kind, o.id, 1).has("erro"):
						return [rid, o, kind, Vector2(x, y)]
	return []
