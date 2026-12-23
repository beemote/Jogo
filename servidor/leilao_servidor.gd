extends RefCounted
class_name LeilaoServidor
# LEILÃO (NPC Leiloeiro) — portado de server/src/leilao.js do HTML: o jogador anuncia o ITEM MESMO (com raridade e atributos), com
# quantidade e preço por unidade; o anúncio aparece para todo mundo; a compra é automática (o item sai do anúncio e entra na mochila de quem
# comprou, o dinheiro sai de quem comprou e vai para a CAIXA de quem vendeu, menos a taxa). Categorias, filtro por nível e raridade, busca
# pelo nome. Tudo decidido AQUI, numa transação só. O dinheiro das vendas e os itens que voltam (anúncio cancelado ou vencido) ficam na caixa
# do Leiloeiro até o vendedor receber (vale mesmo offline). Regras: dados/servidor.json → leilao.

var banco: Banco
var social: SocialServidor
var H := {}

func _init(b: Banco, s: SocialServidor) -> void:
	banco = b
	social = s
	_pedidos()

static func L() -> Dictionary:
	return Dados.obter("servidor").get("leilao", {})

static func agora() -> int:
	return SocialServidor.agora()

static func it(id) -> Dictionary:
	var d = Dados.tabelas.items.items.get(id)
	return d if d is Dictionary else {}

static func nivel_de(d: Dictionary) -> int:
	return int(d.get("level", d.get("nivel", d.get("nivelMin", 0))))

static func raridade_de(d: Dictionary, meta) -> String:
	if meta is Dictionary and meta.get("rarity"):
		return str(meta.rarity)
	return str(d.get("rarity", d.get("raridade", "Comum")))

static func categoria_de(d: Dictionary) -> String:   # primeira regra que bate (servidor.json → leilao.categorias)
	for c in L().get("categorias", []):
		if d.get("slot") in c.get("slots", []) or d.get("use") in c.get("uses", []):
			return str(c.id)
		for k in c.get("campos", []):
			if d.get(k) != null and d.get(k) != false:
				return str(c.id)
	return str(L().get("categoriaPadrao", "outros"))

static func proibido(id, d: Dictionary) -> bool:
	var P: Dictionary = L().get("proibidos", {})
	if d.is_empty():
		return true
	if d.get("use") in P.get("uses", []) or id in P.get("ids", []):
		return true
	for k in P.get("campos", []):
		if Combate._b(d.get(k)):
			return true
	return false

# cabe na mochila? (mesmas regras do jogo: item com atributos não empilha)
static func cabe(inv: Array, id, meta, qtd: int) -> bool:
	var st := 1 if meta != null else maxi(1, int(it(id).get("stack", 1)))
	var q := qtd
	if meta == null:
		for s in inv:
			if q > 0 and s is Dictionary and s.id == id and s.get("meta") == null:
				q -= maxi(0, st - int(s.get("qty", 1)))
	for s in inv:
		if q > 0 and s == null:
			q -= st
	return q <= 0

static func _meta(v) -> Variant:
	return JSON.parse_string(v) if v is String and v != "" else null

func paraCaixa(pid: int, item, meta, qtd: int, bronze: int, motivo: String, t: int) -> bool:
	return banco.executar("INSERT INTO leilao_caixa (persId, itemId, meta, qtd, bronze, motivo, criado) VALUES (?, ?, ?, ?, ?, ?, ?)", [pid, item, meta, qtd, bronze, motivo, t])

func avisar(pid, texto: String) -> void:
	social.empurra(pid, "aviso", {"texto": texto, "leilao": true})

# anúncios vencidos: o item volta para a caixa do vendedor
func vencer() -> void:
	var t := agora()
	var l := banco.linhas("SELECT * FROM leilao WHERE qtd > 0 AND expira <= ?", [t])
	if l.is_empty():
		return
	banco.transacao(func():
		for a in l:
			paraCaixa(int(a.persId), a.itemId, a.meta, int(a.qtd), 0, "vencido", t)
			banco.executar("UPDATE leilao SET qtd = 0, fim = ?, fimMotivo = ? WHERE id = ?", [t, "vencido", int(a.id)])
		return true)
	for a in l:
		avisar(int(a.persId), "Seu anúncio de %s venceu: o item voltou para a caixa do Leiloeiro." % it(a.itemId).get("name", a.itemId))

static func publico(a: Dictionary) -> Dictionary:
	var d := it(a.itemId)
	var meta = _meta(a.meta)
	return {"id": int(a.id), "itemId": a.itemId, "meta": meta, "qtd": int(a.qtd), "precoUnit": int(a.precoUnit), "vendedor": a.persNome, "vendedorId": int(a.persId), "expira": int(a.expira),
		"nome": str(d.get("name", a.itemId)), "nivel": nivel_de(d), "raridade": raridade_de(d, meta), "categoria": categoria_de(d)}

static func _int(v, padrao := -1) -> int:
	return int(v) if (v is int or v is float) and float(v) == floorf(float(v)) else padrao

func tratar(cx: Dictionary, m: Dictionary, t: String) -> Dictionary:
	var f = H.get(t)
	if f == null:
		return {"erro": "Pedido desconhecido."}
	if cx.get("ch") == null:
		return {"erro": "Personagem ainda não carregado."}
	return f.call(m, cx)

func _pedidos() -> void:
	H["leilao:regras"] = func(_m, _cx):
		var cats := []
		for c in L().get("categorias", []):
			cats.append({"id": c.id, "nome": c.nome})
		cats.append({"id": L().get("categoriaPadrao", "outros"), "nome": L().get("nomePadrao", "Outros")})
		return {"categorias": cats, "raridades": L().get("raridades", ["Comum", "Incomum", "Raro", "Épico", "Heroico", "Lendário", "Ancestral"]), "duracaoHoras": L().get("duracaoHoras", 48),
			"duracoesHoras": L().get("duracoesHoras", [L().get("duracaoHoras", 48)]), "taxaPct": L().get("taxaPct", 0), "maxAnuncios": L().get("maxAnuncios", 20)}
	H["leilao:listar"] = func(m, _cx):
		vencer()
		var busca := str(m.get("busca", "") if m.get("busca") != null else "").strip_edges().to_lower().left(40)
		var cat := str(m.get("categoria", "") if m.get("categoria") != null else "")
		var rar := str(m.get("raridade", "") if m.get("raridade") != null else "")
		var nmin := _int(m.get("nivelMin"), 0)
		var nmax := _int(m.get("nivelMax"), 9999)
		var pag := maxi(0, _int(m.get("pagina"), 0))
		var por_pag := int(L().get("porPagina", 40))
		var todos := banco.linhas("SELECT * FROM leilao WHERE qtd > 0 AND expira > ? ORDER BY precoUnit ASC, id ASC", [agora()]).map(publico).filter(func(a):
			return (busca == "" or busca in a.nome.to_lower()) and (cat == "" or a.categoria == cat) and (rar == "" or a.raridade == rar) and a.nivel >= nmin and a.nivel <= nmax)
		return {"anuncios": todos.slice(pag * por_pag, (pag + 1) * por_pag), "total": todos.size(), "pagina": pag, "porPagina": por_pag}
	H["leilao:meus"] = func(_m, cx):
		vencer()
		var pid := int(cx.pers.id)
		return {"anuncios": banco.linhas("SELECT * FROM leilao WHERE persId = ? AND qtd > 0 ORDER BY id DESC", [pid]).map(publico),
			"caixa": banco.linhas("SELECT * FROM leilao_caixa WHERE persId = ? ORDER BY id", [pid]).map(func(c):
				return {"id": int(c.id), "itemId": c.itemId, "meta": _meta(c.meta), "qtd": int(c.qtd), "bronze": int(c.bronze), "motivo": c.motivo, "nome": it(c.itemId).get("name", c.itemId) if c.itemId else null})}
	H["leilao:vender"] = func(m, cx):
		vencer()
		var R := L()
		var slot := _int(m.get("slot"))
		var qtd := _int(m.get("qtd"))
		var preco := _int(m.get("precoUnit"))
		if slot < 0 or qtd < 1 or qtd > int(R.get("qtdMax", 9999)):
			return {"erro": "Quantidade inválida."}
		if preco < int(R.get("precoMin", 1)) or preco > int(R.get("precoMax", 1000000000)):
			return {"erro": "Preço por unidade inválido (de %d a %d de ouro)." % [int(R.get("precoMin", 1)), int(R.get("precoMax", 1000000000))]}
		var pid := int(cx.pers.id)
		var n := int(banco.valor("SELECT COUNT(*) FROM leilao WHERE persId = ? AND qtd > 0", [pid]))
		if n >= int(R.get("maxAnuncios", 20)):
			return {"erro": "Você já tem %d anúncios (máximo %d)." % [n, int(R.get("maxAnuncios", 20))]}
		var inv: Array = cx.ch.get("inventory", [])
		var s = inv[slot] if slot < inv.size() else null
		if not s is Dictionary or not s.get("id") is String:
			return {"erro": "Esse espaço da mochila está vazio."}
		var d := it(s.id)
		if d.is_empty():
			return {"erro": "Item desconhecido."}
		if proibido(s.id, d):
			return {"erro": "%s não pode ir a leilão." % d.get("name", s.id)}
		if int(s.get("qty", 1)) < qtd:
			return {"erro": "Você só tem %d." % int(s.get("qty", 1))}
		var hs: Array = R.get("duracoesHoras", [])
		var horas := _int(m.get("horas")) if _int(m.get("horas")) in hs.map(func(x): return int(x)) else int(R.get("duracaoHoras", 48))   # a duração que o vendedor escolheu
		var t := agora()
		var sid: String = s.id
		var meta = s.get("meta")
		var anuncio := [0]
		var erro := social.em_transacao([pid], func():
			anuncio[0] = banco.inserir("INSERT INTO leilao (persId, persNome, itemId, meta, qtdInicial, qtd, precoUnit, criado, expira) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
				[pid, cx.pers.nome, sid, JSON.stringify(meta) if meta != null else null, qtd, qtd, preco, t, t + horas * 3600000])
			if anuncio[0] == 0:
				return "Erro no servidor."
			return social.mexer(pid, func(ch):   # por último
				var x = ch.inventory[slot] if slot < ch.inventory.size() else null
				if not x is Dictionary or x.id != sid or int(x.get("qty", 1)) < qtd:
					return "A mochila mudou: tente de novo."
				if int(x.get("qty", 1)) > qtd:
					x.qty = int(x.get("qty", 1)) - qtd
				else:
					ch.inventory[slot] = null
				return ""))
		if erro != "":
			return {"erro": erro}
		banco.registrar("leilao:anunciar", cx.conta.id, cx.ip, "%s: %s ×%d a %d/un (anúncio %d)" % [cx.pers.nome, sid, qtd, preco, anuncio[0]])
		return {"ok": true, "id": anuncio[0]}
	H["leilao:comprar"] = func(m, cx):
		vencer()
		var a = banco.linha("SELECT * FROM leilao WHERE id = ?", [_int(m.get("id"), 0)])
		var qtd := _int(m.get("qtd"))
		if not a is Dictionary or int(a.qtd) < 1 or int(a.expira) <= agora():
			return {"erro": "Esse anúncio não existe mais."}
		var pid := int(cx.pers.id)
		if int(a.persId) == pid:
			return {"erro": "Esse anúncio é seu (cancele em \"Meus anúncios\")."}
		if qtd < 1:
			return {"erro": "Quantidade inválida."}
		if qtd > int(a.qtd):
			return {"erro": "Só restam %d." % int(a.qtd)}
		var total := qtd * int(a.precoUnit)
		var meta = _meta(a.meta)
		if int(cx.ch.get("currency", {}).get("bronze", 0)) < total:
			return {"erro": "Dinheiro insuficiente."}
		if meta != null and qtd > 1:
			return {"erro": "Item com atributos: compre um de cada vez."}
		if not cabe(cx.ch.get("inventory", []), a.itemId, meta, qtd):
			return {"erro": "Mochila sem espaço para esse item."}
		var recebe := floori(total * (1 - float(L().get("taxaPct", 0)) / 100.0))
		var t := agora()
		var nome := str(it(a.itemId).get("name", a.itemId))
		var erro := social.em_transacao([pid], func():
			banco.executar("UPDATE leilao SET qtd = qtd - ?, fim = CASE WHEN qtd - ? = 0 THEN ? ELSE fim END, fimMotivo = CASE WHEN qtd - ? = 0 THEN ? ELSE fimMotivo END WHERE id = ? AND qtd >= ?", [qtd, qtd, t, qtd, "vendido", int(a.id), qtd])
			if int(banco.valor("SELECT changes()")) != 1:
				return "Alguém comprou antes: tente de novo."
			paraCaixa(int(a.persId), null, null, 0, recebe, "venda: %s ×%d para %s" % [nome, qtd, cx.pers.nome], t)
			banco.executar("INSERT INTO leilao_vendas (anuncioId, vendedorId, compradorId, itemId, meta, qtd, precoUnit, total, recebido, quando) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
				[int(a.id), int(a.persId), pid, a.itemId, a.meta, qtd, int(a.precoUnit), total, recebe, t])
			return social.mexer(pid, func(ch):   # por último
				var b := int(ch.get("currency", {}).get("bronze", 0))
				if b < total:
					return "Dinheiro insuficiente."
				ch.currency.bronze = b - total
				return "" if CorreioServidor.por(ch.inventory, a.itemId, meta, qtd) == qtd else "Mochila sem espaço para esse item."))
		if erro != "":
			return {"erro": erro}
		banco.registrar("leilao:comprar", cx.conta.id, cx.ip, "%s comprou %s ×%d de %s por %d (anúncio %d)" % [cx.pers.nome, a.itemId, qtd, a.persNome, total, int(a.id)])
		avisar(int(a.persId), "Leilão: %s comprou %d× %s. O dinheiro está na caixa do Leiloeiro." % [cx.pers.nome, qtd, nome])
		return {"ok": true, "total": total}
	H["leilao:cancelar"] = func(m, cx):
		var a = banco.linha("SELECT * FROM leilao WHERE id = ?", [_int(m.get("id"), 0)])
		if not a is Dictionary or int(a.persId) != int(cx.pers.id) or int(a.qtd) < 1:
			return {"erro": "Anúncio não encontrado."}
		var t := agora()
		banco.transacao(func():
			banco.executar("UPDATE leilao SET qtd = 0, fim = ?, fimMotivo = ? WHERE id = ?", [t, "cancelado", int(a.id)])
			return paraCaixa(int(a.persId), a.itemId, a.meta, int(a.qtd), 0, "cancelado", t))
		banco.registrar("leilao:cancelar", cx.conta.id, cx.ip, "%s: anúncio %d" % [cx.pers.nome, int(a.id)])
		return {"ok": true}
	H["leilao:receber"] = func(_m, cx):   # caixa → mochila e bolso (o que não couber fica na caixa)
		vencer()
		var pid := int(cx.pers.id)
		var l := banco.linhas("SELECT * FROM leilao_caixa WHERE persId = ? ORDER BY id", [pid])
		if l.is_empty():
			return {"erro": "A caixa está vazia."}
		var inv: Array = cx.ch.get("inventory", []).duplicate(true)   # plano numa cópia da mochila
		var plano := []
		var bronze := 0
		var itens := 0
		var ficou := 0
		for c in l:
			var meta = _meta(c.meta)
			var com_item: bool = c.itemId != null and int(c.qtd) > 0
			if com_item and not cabe(inv, c.itemId, meta, int(c.qtd)):
				ficou += 1
				if int(c.bronze) > 0:
					plano.append({"c": c, "so": "bronze"})
					bronze += int(c.bronze)
				continue
			if com_item:
				CorreioServidor.por(inv, c.itemId, meta, int(c.qtd))
				itens += int(c.qtd)
			bronze += int(c.bronze)
			plano.append({"c": c, "so": "tudo"})
		if plano.is_empty():
			return {"erro": "Mochila sem espaço para o que está na caixa."}
		var erro := social.em_transacao([pid], func():
			for p in plano:
				if p.so == "tudo":
					banco.executar("DELETE FROM leilao_caixa WHERE id = ?", [int(p.c.id)])
				else:
					banco.executar("UPDATE leilao_caixa SET bronze = 0 WHERE id = ?", [int(p.c.id)])
			return social.mexer(pid, func(ch):   # por último
				for p in plano:
					var c: Dictionary = p.c
					if int(c.bronze) > 0:
						ch.currency.bronze = int(ch.get("currency", {}).get("bronze", 0)) + int(c.bronze)
					if p.so == "tudo" and c.itemId != null and int(c.qtd) > 0:
						if CorreioServidor.por(ch.inventory, c.itemId, _meta(c.meta), int(c.qtd)) != int(c.qtd):
							return "Mochila sem espaço: tente de novo."
				return ""))
		if erro != "":
			return {"erro": erro}
		banco.registrar("leilao:receber", cx.conta.id, cx.ip, "%s: %d ouro, %d itens%s" % [cx.pers.nome, bronze, itens, ", %d na caixa (mochila cheia)" % ficou if ficou else ""])
		return {"ok": true, "bronze": bronze, "itens": itens, "ficou": ficou}
