extends Node
# TESTE DA ETAPA 6, PARTE 3e (servidor de verdade): PACOTES E PEIXES NO CHÃO — morreu carregando um peixe: o SERVIDOR solta no chão (sai da
# mochila, todos veem "chao:add"); longe não pega; perto pega (volta para a mochila, os outros recebem "chao:del"); pegar de novo recusa;
# o jogo mostra o item no chão e a dica "Pegar … (F)". Rodar: testes/rodar.sh etapa6h

var ok := 0
var falhas := 0
var processos := []
var avisos := []
var inv: Array = []

func conf(nome: String, v: bool, detalhe = "") -> void:
	if v:
		ok += 1
		print("OK    " + nome)
	else:
		falhas += 1
		print("FALHA " + nome + " — " + str(detalhe).left(800))

func esperar(f: Callable, s := 8.0) -> bool:
	var fim := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fim:
		if f.call():
			return true
		await get_tree().process_frame
	return false

func _ready() -> void:
	await get_tree().process_frame
	OS.set_environment("ELY_LADOS_TESTE", "1")
	OS.set_environment("ELY_ADMINS", "chefe@teste.com")
	var pasta := OS.get_user_data_dir().path_join("teste_etapa6h_%d" % randi())
	DirAccess.make_dir_recursive_absolute(pasta)
	var porta := 22600 + randi() % 300
	processos.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--servidor", "--porta=%d" % porta, "--banco=" + pasta.path_join("b.db"), "--limite-contas=100", "--limite-login=100"]))
	Rede.mensagem.connect(func(t, d):
		avisos.append({"t": t, "d": d})
		if t == "pers:itens":
			inv = d.get("inventory", inv))
	for i in 60:
		if await Rede.conectar("ws://127.0.0.1:%d" % porta, 2.0):
			break
		await get_tree().create_timer(0.5).timeout
	await Rede.pedir("conta:criar", {"email": "chefe@teste.com", "senha": "senha12345"})
	var p: Dictionary = await Rede.pedir("pers:criar", {"nome": "Pescador", "classe": "ini_guerreiro", "faccao": "aerith"})
	var e: Dictionary = await Rede.pedir("pers:entrar", {"id": p.personagem.id})
	inv = e.estado.itens.inventory
	var x0 := float(e.estado.x)
	var y0 := float(e.estado.y)
	await Rede.pedir("admin:ir", {"x": x0, "y": y0})
	await Rede.pedir("admin:dar", {"item": "ITM_PEIXE_F01_v01"})
	await esperar(func(): return Regras.contar(inv, "ITM_PEIXE_F01_v01") == 1, 3.0)
	conf("carregando 1 peixe", Regras.contar(inv, "ITM_PEIXE_F01_v01") == 1)
	await Rede.pedir("admin:morrer")
	conf("morreu: o servidor solta o peixe no chão (chao:add) e tira da mochila", await esperar(func(): return avisos.any(func(a): return a.t == "chao:add"), 3.0) and await esperar(func(): return Regras.contar(inv, "ITM_PEIXE_F01_v01") == 0, 3.0))
	var drop: Dictionary = avisos.filter(func(a): return a.t == "chao:add")[0].d.l[0]
	conf("o peixe está perto de onde morreu (%d, %d)" % [drop.x, drop.y], Vector2(float(drop.x), float(drop.y)).distance_to(Vector2(x0, y0)) < 60 and drop.kind == "peixe", drop)
	var lista: Dictionary = await Rede.pedir("chao:lista")
	conf("a lista do chão tem o peixe", lista.get("l", []).any(func(d): return int(d.id) == int(drop.id)), lista)
	await get_tree().create_timer(3.2).timeout
	var rn: Dictionary = await Rede.pedir("jog:renascer")
	conf("renasceu na vila", rn.get("ok", false), rn)
	await Rede.pedir("admin:ir", {"x": float(drop.x) + 400, "y": float(drop.y)})
	conf("longe do peixe: \"Chegue mais perto\"", "perto" in str((await Rede.pedir("chao:pegar", {"id": drop.id})).get("erro", "")))
	await Rede.pedir("admin:ir", {"x": float(drop.x) + 10, "y": float(drop.y)})
	var pg: Dictionary = await Rede.pedir("chao:pegar", {"id": drop.id})
	conf("perto: pega o peixe (volta para a mochila com o peso)", pg.get("ok", false) and await esperar(func(): return Regras.contar(inv, "ITM_PEIXE_F01_v01") == 1, 3.0), pg)
	conf("todos recebem chao:del", avisos.any(func(a): return a.t == "chao:del" and int(a.d.id) == int(drop.id)))
	conf("pegar de novo: \"Já não está aqui\"", "não está" in str((await Rede.pedir("chao:pegar", {"id": drop.id})).get("erro", "")))
	await Rede.pedir("admin:dar", {"item": "ITM_ARMA_ESPADA_N01"})
	await esperar(func(): return Regras.contar(inv, "ITM_ARMA_ESPADA_N01") == 1, 3.0)
	var ie := inv.find(inv.filter(func(s): return s is Dictionary and s.id == "ITM_ARMA_ESPADA_N01")[0])
	conf("item que não cai (espada) não sai pelo chao:soltar", (await Rede.pedir("chao:soltar", {"x": float(drop.x), "y": float(drop.y), "itens": [{"lugar": "inventory", "idx": ie}]})).has("erro"))
	# no jogo: o item aparece e a dica "Pegar"
	var k := inv.find(inv.filter(func(s): return s is Dictionary and s.id == "ITM_PEIXE_F01_v01")[0])
	var lx := float(drop.x) + 1600   # longe da vila (sem NPC perto)
	var ly := float(drop.y)
	await Rede.pedir("admin:ir", {"x": lx, "y": ly})
	var s1: Dictionary = await Rede.pedir("chao:soltar", {"x": lx, "y": ly, "itens": [{"lugar": "inventory", "idx": k}]})
	conf("chao:soltar (barco afundou): o peixe vai para o chão", s1.get("ok", false), s1)
	var est: Dictionary = e.estado
	est.cid = est.skin
	est.x = float(s1.l[0].x) + 10 if s1.get("ok") else lx
	est.y = float(s1.l[0].y) if s1.get("ok") else ly
	est.chao = (await Rede.pedir("chao:lista")).l
	var jogo := Jogo.new()
	add_child(jogo)
	jogo.iniciar(est)
	await get_tree().process_frame
	await get_tree().process_frame
	conf("o jogo desenha o peixe no chão e mostra \"Pegar … (F)\"", jogo.chao.itens.size() == 1 and jogo._dica.visible and jogo._dica.text.begins_with("Pegar"), [jogo.chao.itens.size(), jogo._dica.text])
	jogo.interagir()
	conf("F pega (o item some do chão)", await esperar(func(): return jogo.chao.itens.is_empty(), 3.0))
	for pid in processos:
		OS.kill(pid)
	print("\n%d/%d conferências OK" % [ok, ok + falhas])
	get_tree().quit(1 if falhas else 0)
