extends RefCounted
class_name AdminServidor
# PAINEL DO ADMINISTRADOR NO SERVIDOR (server/src/admin.js do HTML; no Godot o painel abre de dentro do jogo para contas de administrador).
# TODO comando confere AQUI se a conta é de administrador — e fica anotado em registros. Mudança num personagem ONLINE vale na hora (memória do
# servidor + aviso ao aparelho dele); OFFLINE grava direto no banco (social.mexer).
#   • resumo (online, contas, banidos, alertas de segurança 24 h, denúncias/reportes abertos) · buscar personagem/conta · ver personagem
#   • dar/tirar item, ouro, nível · banir/desbanir (com prazo), silenciar no chat, expulsar
#   • denúncias (resolver com nota) · reportes de bug/melhoria (corrigido/aberto) · registros (por tipo)
#   • banco: backups (lista, fazer agora), reset SÓ dos jogadores, restaurar jogadores de um backup (com palavra de confirmação)
#   • DADOS DO JOGO (regras): ler um arquivo de dados/ e publicar a versão editada — fica em dados_jogo e vale na hora para o servidor; os
#     aparelhos recebem a versão nova ao entrar ("dados:hashes" → "dados:pegar")
var banco: Banco
var mundo: MundoServidor
var social: SocialServidor
var backup: Backup
var vivo: Vivo
var correio: CorreioServidor   # a resposta ao reporte vai por carta do Correio

func _init(b: Banco, mu: MundoServidor, so: SocialServidor, bk: Backup, v: Vivo) -> void:
	banco = b
	mundo = mu
	social = so
	backup = bk
	vivo = v

static func agora() -> int:
	return int(Time.get_unix_time_from_system() * 1000)

func online() -> Array:
	return mundo.conexoes.values().filter(func(c): return c.get("pers") != null and c.get("ch") is Dictionary)

func cx_de(pid) -> Variant:
	for c in online():
		if int(c.pers.id) == int(pid):
			return c
	return null

const H := ["admin:resumo", "admin:buscar", "admin:personagem", "admin:darItem", "admin:tirarItem", "admin:dinheiro", "admin:nivelPers", "admin:banir",
	"admin:desbanir", "admin:expulsar", "admin:silenciar", "admin:denuncias", "admin:denuncia:resolver", "admin:reportes", "admin:reporte:marcar", "admin:reporte:responder",
	"admin:registros", "admin:backups", "admin:backupFazer", "admin:resetJogadores", "admin:restaurarJogadores", "admin:dados:lista", "admin:dados:ler",
	"admin:dados:publicar", "admin:dados:voltar"]

func tratar(cx: Dictionary, m: Dictionary, t: String) -> Variant:
	if cx.get("conta") == null:
		return {"erro": "Entre na conta primeiro."}
	if not cx.conta.get("admin", false):
		banco.registrar("seguranca:admin-negado", cx.conta.get("id"), cx.get("ip"), t.left(40))
		return {"erro": "Só o administrador."}
	var a := int(cx.conta.id)
	match t:
		"admin:resumo":
			var on := online().map(func(c): return {"persId": c.pers.id, "nome": c.pers.nome, "classe": c.pers.classe, "nivel": int(c.ch.get("level", 1)), "mapa": c.pos.mapa if c.get("pos") is Dictionary else "",
				"x": roundi(float(c.pos.x) / 32) if c.get("pos") is Dictionary else 0, "y": roundi(float(c.pos.y) / 32) if c.get("pos") is Dictionary else 0, "conta": c.conta.get("email", "convidado"), "ip": c.get("ip", "")})
			var dia := agora() - 86400000
			return {"ok": true, "online": on, "contas": int(banco.valor("SELECT COUNT(*) FROM contas")), "personagens": int(banco.valor("SELECT COUNT(*) FROM personagens WHERE apagado = 0")),
				"banidos": int(banco.valor("SELECT COUNT(*) FROM contas WHERE bloqueado = 1")), "itens": Dados.tabelas.items.items.size(),
				"seguranca24h": int(banco.valor("SELECT COUNT(*) FROM registros WHERE tipo LIKE 'seguranca:%' AND quando > ?", [dia])),
				"seguranca24hTipos": banco.linhas("SELECT tipo, COUNT(*) n, COUNT(DISTINCT contaId) contas, MAX(quando) ultimo FROM registros WHERE tipo LIKE 'seguranca:%' AND quando > ? GROUP BY tipo ORDER BY n DESC", [dia]),
				"denunciasAbertas": int(banco.valor("SELECT COUNT(*) FROM denuncias WHERE estado = 'aberta'")), "reportesAbertos": int(banco.valor("SELECT COUNT(*) FROM reportes WHERE estado = 'aberto'"))}
		"admin:buscar":
			var tx := "%" + str(m.get("texto", "")).strip_edges().left(60) + "%"
			var l := banco.linhas("SELECT p.id, p.nome, p.classe, p.nivel, p.atualizado, p.apagado, c.id contaId, c.email, c.convidado, c.bloqueado, c.banAte, c.banMotivo, c.mudoAte FROM personagens p JOIN contas c ON c.id = p.contaId WHERE p.nome LIKE ? OR COALESCE(c.email, '') LIKE ? ORDER BY p.atualizado DESC LIMIT 100", [tx, tx])
			for x in l:
				x.online = cx_de(x.id) != null
			return {"ok": true, "personagens": l}
		"admin:personagem":
			var p = banco.linha("SELECT p.*, c.email, c.convidado, c.bloqueado, c.banAte, c.banMotivo, c.mudoAte FROM personagens p JOIN contas c ON c.id = p.contaId WHERE p.id = ?", [int(m.get("id", 0))])
			if not p is Dictionary:
				return {"erro": "Personagem não encontrado."}
			var c = cx_de(p.id)
			var d = JSON.parse_string(str(p.get("dados", ""))) if p.get("dados") else null
			var ch = c.ch if c else (d.get("character") if d is Dictionary else null)
			return {"ok": true, "personagem": {"id": p.id, "nome": p.nome, "classe": p.classe, "nivel": int(ch.get("level", p.nivel)) if ch is Dictionary else p.nivel, "contaId": p.contaId, "email": p.email,
				"convidado": bool(p.convidado), "bloqueado": bool(p.bloqueado), "banAte": p.banAte, "banMotivo": p.banMotivo, "mudoAte": p.mudoAte, "online": c != null,
				"pos": c.pos if c else (d.get("position") if d is Dictionary else null)},
				"character": {"level": ch.get("level"), "xp": ch.get("xp"), "currency": ch.get("currency"), "inventory": ch.get("inventory", []), "bankItems": ch.get("bankItems", []),
					"shipHold": ch.get("shipHold", []), "boatFish": ch.get("boatFish", []), "vehicleCargo": ch.get("vehicleCargo", []), "equipment": ch.get("equipment", {}), "professions": ch.get("professions", {})} if ch is Dictionary else null}
		"admin:darItem":
			var id := str(m.get("itemId", ""))
			var it = Dados.tabelas.items.items.get(id)
			if not it is Dictionary:
				return {"erro": "Item não existe no jogo."}
			var qtd := clampi(int(m.get("qtd", 1)) if (m.get("qtd") is int or m.get("qtd") is float) else 1, 1, 9999)
			var dado := [0]
			var e := social.mexer(m.get("id"), func(ch):
				if not ch.get("inventory") is Array:
					ch.inventory = []
				var falta := qtd
				while falta > 0 and Regras.cabe(Dados.tabelas, ch.inventory, id, 1):
					var n := mini(falta, maxi(1, int(it.get("stack", 1))))
					while n > 0 and not Regras.cabe(Dados.tabelas, ch.inventory, id, n):
						n -= 1
					if n <= 0:
						break
					Regras.por(Dados.tabelas, ch.inventory, id, n)
					falta -= n
				dado[0] = qtd - falta
				return "")
			if e != "":
				return {"erro": e}
			_avisar_itens(m.get("id"))
			banco.registrar("admin:dar-item", a, cx.get("ip"), "pers %s: %s ×%d%s" % [str(m.get("id")), id, dado[0], (" (%d não couberam: mochila cheia)" % (qtd - dado[0])) if dado[0] < qtd else ""])
			return {"ok": true, "entregues": dado[0], "sobrou": qtd - dado[0]}
		"admin:tirarItem":
			var lugar := str(m.get("lugar", ""))
			if not lugar in ["inventory", "bankItems", "houseChest", "shipHold", "boatFish", "vehicleCargo"]:
				return {"erro": "Lugar inválido."}
			var tirado := {}
			var e2 := social.mexer(m.get("id"), func(ch):
				var arr = ch.get(lugar)
				var i := int(m.get("slot", -1))
				if not arr is Array or i < 0 or i >= arr.size() or not arr[i] is Dictionary:
					return ""
				var q := maxi(1, int(m.get("qtd", arr[i].get("qty", 1))))
				tirado.merge({"id": arr[i].id, "qtd": mini(q, int(arr[i].get("qty", 1)))})
				if int(arr[i].get("qty", 1)) > q:
					arr[i].qty = int(arr[i].qty) - q
				elif lugar in ["shipHold", "boatFish", "vehicleCargo"]:
					arr.remove_at(i)
				else:
					arr[i] = null
				return "")
			if e2 != "":
				return {"erro": e2}
			if tirado.is_empty():
				return {"erro": "Esse espaço está vazio."}
			_avisar_itens(m.get("id"))
			banco.registrar("admin:tirar-item", a, cx.get("ip"), "pers %s: %s ×%d de %s" % [str(m.get("id")), tirado.id, tirado.qtd, lugar])
			return {"ok": true, "tirado": tirado}
		"admin:dinheiro":
			if not (m.get("bronze") is int or m.get("bronze") is float) or int(m.bronze) < 0 or int(m.bronze) > 2000000000:
				return {"erro": "Valor inválido."}
			var e3 := social.mexer(m.get("id"), func(ch):
				if not ch.get("currency") is Dictionary:
					ch.currency = {}
				ch.currency.bronze = int(m.bronze)
				return "")
			if e3 != "":
				return {"erro": e3}
			_avisar_itens(m.get("id"))
			banco.registrar("admin:dinheiro", a, cx.get("ip"), "pers %s: ouro = %d" % [str(m.get("id")), int(m.bronze)])
			return {"ok": true}
		"admin:nivelPers":
			var cap := int(Dados.tabelas.game.get("levelCap", 60))
			var n := int(m.get("nivel", 0)) if (m.get("nivel") is int or m.get("nivel") is float) else 0
			if n < 1 or n > cap:
				return {"erro": "Nível de 1 a %d." % cap}
			var e4 := social.mexer(m.get("id"), func(ch):
				ch.level = n
				ch.xp = 0
				return "")
			if e4 != "":
				return {"erro": e4}
			banco.executar("UPDATE personagens SET nivel = ? WHERE id = ?", [n, int(m.get("id", 0))])
			var c4 = cx_de(m.get("id"))
			if c4:
				mundo.anunciar_nivel(c4)
				Rede.avisar(c4.id, "aviso", {"texto": "O administrador mudou o seu nível para %d: entre de novo para ver tudo certo." % n})
			banco.registrar("admin:nivel", a, cx.get("ip"), "pers %s: nível %d" % [str(m.get("id")), n])
			return {"ok": true}
		"admin:banir":
			var conta = banco.linha("SELECT * FROM contas WHERE id = ?", [int(m.get("contaId", 0))])
			if not conta is Dictionary:
				return {"erro": "Conta não encontrada."}
			if int(conta.admin):
				return {"erro": "Não dá para banir um administrador."}
			var horas := float(m.get("horas", 0)) if (m.get("horas") is int or m.get("horas") is float) else 0.0
			var ate = agora() + int(horas * 3600000) if horas > 0 else null
			var motivo := str(m.get("motivo", "")).left(200)
			if motivo == "":
				motivo = "sem motivo informado"
			banco.executar("UPDATE contas SET bloqueado = 1, banAte = ?, banMotivo = ? WHERE id = ?", [ate, motivo, int(conta.id)])
			banco.executar("DELETE FROM sessoes WHERE contaId = ?", [int(conta.id)])   # sai de todos os aparelhos
			for o in Rede.conexoes.values():
				if o.get("conta") is Dictionary and int(o.conta.id) == int(conta.id):
					Rede.derrubar(o.id, "Sua conta foi banida%s: %s" % [(" até " + Time.get_datetime_string_from_unix_time(int(ate) / 1000, true)) if ate != null else "", motivo], 4012)
			banco.registrar("admin:banir", a, cx.get("ip"), "conta %d (%s) %s: %s" % [int(conta.id), str(conta.get("email", "convidado")), "%.1f h" % horas if ate != null else "para sempre", motivo])
			return {"ok": true}
		"admin:desbanir":
			if not banco.executar("UPDATE contas SET bloqueado = 0, banAte = NULL, banMotivo = NULL WHERE id = ?", [int(m.get("contaId", 0))]):
				return {"erro": "Conta não encontrada."}
			banco.registrar("admin:desbanir", a, cx.get("ip"), "conta %s" % str(m.get("contaId")))
			return {"ok": true}
		"admin:expulsar":
			var c5 = cx_de(m.get("id"))
			if c5 == null:
				return {"erro": "Esse personagem não está online."}
			banco.registrar("admin:expulsar", a, cx.get("ip"), "pers %s (%s): %s" % [str(m.get("id")), c5.pers.nome, str(m.get("motivo", ""))])
			Rede.derrubar(c5.id, "Você foi desconectado pelo administrador%s" % ((": " + str(m.motivo).left(200)) if m.get("motivo") else "."), 4012)
			return {"ok": true}
		"admin:silenciar":   # minutos = 0 tira o silêncio
			var conta2 = banco.linha("SELECT * FROM contas WHERE id = ?", [int(m.get("contaId", 0))])
			if not conta2 is Dictionary:
				return {"erro": "Conta não encontrada."}
			var mn := maxf(0, float(m.get("minutos", 0)) if (m.get("minutos") is int or m.get("minutos") is float) else 0.0)
			var ate2 = agora() + int(mn * 60000) if mn > 0 else null
			var mot2 = str(m.get("motivo", "")).left(200) if m.get("motivo") else null
			banco.executar("UPDATE contas SET mudoAte = ?, mudoMotivo = ? WHERE id = ?", [ate2, mot2 if ate2 != null else null, int(conta2.id)])
			for o in online():
				if int(o.conta.id) == int(conta2.id):
					Rede.avisar(o.id, "aviso", {"texto": ("Você foi silenciado no chat por %d min%s" % [int(mn), (": " + str(mot2)) if mot2 else "."]) if ate2 != null else "Você pode falar no chat de novo."})
			banco.registrar("admin:silenciar", a, cx.get("ip"), "conta %d: %s" % [int(conta2.id), ("%d min" % int(mn)) if ate2 != null else "liberada"])
			return {"ok": true, "ate": ate2}
		"admin:denuncias":
			var est = m.get("estado") if m.get("estado") in ["aberta", "resolvida"] else null
			var l2 := banco.linhas("SELECT * FROM denuncias %s ORDER BY id DESC LIMIT 300" % ("WHERE estado = ?" if est else ""), [est] if est else [])
			for dn in l2:
				dn.provas = JSON.parse_string(str(dn.provas)) if dn.get("provas") else null
				dn.alvoOnline = cx_de(dn.get("alvoId", 0)) != null
			return {"ok": true, "denuncias": l2, "abertas": int(banco.valor("SELECT COUNT(*) FROM denuncias WHERE estado = 'aberta'"))}
		"admin:denuncia:resolver":
			banco.executar("UPDATE denuncias SET estado = 'resolvida', resolvidoPor = ?, resolvidoEm = ?, nota = ? WHERE id = ?", [str(cx.conta.get("email", a)), agora(), str(m.get("nota", "")).left(300), int(m.get("id", 0))])
			banco.registrar("admin:denuncia", a, cx.get("ip"), "denúncia %s resolvida" % str(m.get("id")))
			return {"ok": true}
		"admin:reportes":
			var w := []
			var v := []
			if m.get("estado") in ["aberto", "corrigido"]:
				w.append("estado = ?")
				v.append(m.estado)
			if m.get("tipo") in ["bug", "melhoria"]:
				w.append("tipo = ?")
				v.append(m.tipo)
			var l3 := banco.linhas("SELECT * FROM reportes %s ORDER BY id DESC LIMIT 500" % (("WHERE " + " AND ".join(w)) if w.size() else ""), v)
			for r in l3:
				r.onde = JSON.parse_string(str(r.onde)) if r.get("onde") else null
			return {"ok": true, "reportes": l3, "abertos": int(banco.valor("SELECT COUNT(*) FROM reportes WHERE estado = 'aberto'"))}
		"admin:reporte:marcar":
			var corr: bool = m.get("estado") != "aberto"
			if corr:
				banco.executar("UPDATE reportes SET estado = 'corrigido', resolvidoPor = ?, resolvidoEm = ?, nota = ? WHERE id = ?", [str(cx.conta.get("email", a)), agora(), str(m.get("nota", "")).left(500), int(m.get("id", 0))])
			else:
				banco.executar("UPDATE reportes SET estado = 'aberto', resolvidoPor = NULL, resolvidoEm = NULL WHERE id = ?", [int(m.get("id", 0))])
			banco.registrar("admin:reporte", a, cx.get("ip"), "reporte %s → %s" % [str(m.get("id")), "corrigido" if corr else "aberto"])
			return {"ok": true}
		"admin:reporte:responder":   # a resposta chega ao jogador pelo Correio (e o jogo avisa toda vez que ele entrar com carta não lida)
			var texto := correio.limpa_texto(m.get("texto", ""), 800)
			if texto == "":
				return {"erro": "Escreva a resposta."}
			var rp = banco.linhas("SELECT * FROM reportes WHERE id = ?", [int(m.get("id", 0))])
			if rp.is_empty():
				return {"erro": "Reporte não encontrado."}
			var r0: Dictionary = rp[0]
			var pe = banco.linhas("SELECT id, nome FROM personagens WHERE id = ? AND apagado = 0", [int(r0.get("persId", 0))]) if r0.get("persId") != null else []
			if pe.is_empty():
				return {"erro": "O personagem que reportou não existe mais."}
			var tipo_txt := "bug" if r0.tipo == "bug" else "melhoria"
			var corpo := "Sobre o seu reporte de %s (%s):\n\"%s\"\n\nResposta da equipe:\n%s" % [tipo_txt, Time.get_datetime_string_from_unix_time(int(r0.quando) / 1000, true), str(r0.texto).left(200), texto]
			var assunto := "Resposta ao seu reporte #%d" % int(r0.id)
			correio.sistema({"id": int(pe[0].id), "nome": str(pe[0].nome)}, assunto, corpo, [], "Equipe Elyndra")
			banco.executar("UPDATE reportes SET resposta = ?, respondidoEm = ?, respondidoPor = ? WHERE id = ?", [texto, agora(), str(cx.conta.get("email", a)), int(r0.id)])
			if m.get("corrigido"):
				banco.executar("UPDATE reportes SET estado = 'corrigido', resolvidoPor = ?, resolvidoEm = ?, nota = ? WHERE id = ?", [str(cx.conta.get("email", a)), agora(), "respondido por carta", int(r0.id)])
			banco.registrar("admin:reporte", a, cx.get("ip"), "reporte %d respondido por carta para %s%s" % [int(r0.id), pe[0].nome, " (corrigido)" if m.get("corrigido") else ""])
			return {"ok": true, "para": str(pe[0].nome), "online": cx_de(int(pe[0].id)) != null}
		"admin:registros":
			var lim := clampi(int(m.get("limite", 100)) if (m.get("limite") is int or m.get("limite") is float) else 100, 1, 1000)
			var tipo := (str(m.tipo).left(40) + "%") if m.get("tipo") is String else "%"
			return {"ok": true, "registros": banco.linhas("SELECT * FROM registros WHERE tipo LIKE ? ORDER BY id DESC LIMIT ?", [tipo, lim])}
		"admin:backups":
			return backup.estado().merged({"ok": true})
		"admin:backupFazer":
			return backup.fazer("manual", a)
		"admin:resetJogadores":
			if m.get("confirmar") != "RESETAR JOGADORES":
				return {"erro": "Para resetar, escreva RESETAR JOGADORES na caixa."}
			return await backup.resetar(a)
		"admin:restaurarJogadores":
			if m.get("confirmar") != "RESTAURAR":
				return {"erro": "Para restaurar, escreva RESTAURAR na caixa."}
			return await backup.restaurar(str(m.get("arquivo", "")), a)
		"admin:dados:lista":
			var l4 := []
			for f in DadosJogo.arquivos():
				var linha = banco.linha("SELECT atualizado, autor FROM dados_jogo WHERE arquivo = ?", [f])
				l4.append({"arquivo": f, "editado": linha is Dictionary, "autor": linha.autor if linha is Dictionary else null, "atualizado": linha.atualizado if linha is Dictionary else null})
			return {"ok": true, "arquivos": l4}
		"admin:dados:ler":
			var f2 := str(m.get("arquivo", ""))
			if not f2 in DadosJogo.arquivos():
				return {"erro": "Arquivo desconhecido."}
			var r2 := DadosJogo.parte(JSON.stringify(Dados.obter(f2), "  "), int(m.get("parte", 0)) if (m.get("parte") is int or m.get("parte") is float) else 0)   # em partes
			r2.ok = true
			return r2
		"admin:dados:publicar":   # a versão editada de UM arquivo de regras (JSON inteiro): vale na hora no servidor e vai aos aparelhos ao entrar
			var f3 := str(m.get("arquivo", ""))
			if not f3 in DadosJogo.arquivos():
				return {"erro": "Arquivo desconhecido."}
			var i3 := int(m.get("parte", 0)) if (m.get("parte") is int or m.get("parte") is float) else 0
			var n3 := int(m.get("partes", 1)) if (m.get("partes") is int or m.get("partes") is float) else 1
			if i3 == 0:
				cx.dadosEnvio = ""
			cx.dadosEnvio = str(cx.get("dadosEnvio", "")) + str(m.get("conteudo", ""))   # o texto chega em partes
			if str(cx.dadosEnvio).length() > 30000000:
				cx.dadosEnvio = ""
				return {"erro": "Grande demais."}
			if i3 < n3 - 1:
				return {"ok": true, "parte": i3}
			var tx3: String = cx.dadosEnvio
			cx.dadosEnvio = ""
			var j = JSON.parse_string(tx3)
			if not j is Dictionary:
				return {"erro": "JSON inválido: confira vírgulas, aspas e chaves."}
			var e5 := DadosJogo.publicar(banco, f3, j, str(cx.conta.get("email", a)))
			if e5 != "":
				return {"erro": e5}
			banco.registrar("admin:dados-publicar", a, cx.get("ip"), f3)
			for o in online():
				if o.id != cx.id:
					Rede.avisar(o.id, "aviso", {"texto": "O jogo foi atualizado pelo administrador: entre de novo para receber as mudanças."})
			return {"ok": true}
		"admin:dados:voltar":   # tira a edição: volta ao arquivo original do jogo
			var f4 := str(m.get("arquivo", ""))
			if not f4 in DadosJogo.arquivos():
				return {"erro": "Arquivo desconhecido."}
			DadosJogo.voltar(banco, f4)
			banco.registrar("admin:dados-voltar", a, cx.get("ip"), f4)
			return {"ok": true}
	return {"erro": "Comando desconhecido."}

func _avisar_itens(pid) -> void:
	var c = cx_de(pid)
	if c:
		Rede.avisar(c.id, "pers:itens", ItensServidor.foto(c.ch))
