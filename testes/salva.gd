extends Node
## Prova do salvamento com o aplicativo morto no meio. Use testes/salva.sh.
var P
func arg(n: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % n): return a.get_slice("=", 1)
	return ""
func espera(s: float) -> void: await get_tree().create_timer(s).timeout
func retrato() -> String:
	var d := {}; for c in Jogo.CAMPOS: if not c in ["tempo", "lugar", "vida_salva", "chega", "contagem", "mercado"]: d[c] = Jogo.get(c)
	d["contagem"] = {}; for k in Jogo.contagem: if k != "segundos": d.contagem[k] = Jogo.contagem[k]
	return JSON.stringify(JSON.parse_string(JSON.stringify(d)), "", true)
func _ready() -> void:
	await espera(0.3); var ref := arg("out") + "/retrato.txt"
	match arg("parte"):
		"joga":
			P.inicio._escolhe(0); P.inicio._pronto(); await espera(0.5); print("missao inicial ", Jogo.missao, " pouso ", Jogo.no_pouso)
			Jogo.por("madeira", 1, 37); Jogo.por("minerio", 2, 12); Jogo.por("espada_b", 4); Jogo.equip.arma = Jogo.it("machado_a", 3); Jogo.bancos["porto_ipe"] = [Jogo.it("peito_placa", 5, 2, 3)]
			for k in 9: Jogo.missao += 1; Jogo.missao_mudou.emit()
			Jogo.xp("machado", 5000.0); Jogo.xp("c_madeira", 900.0); Jogo.reis = 4321.0; Jogo.sitio_sobe(); for k in 30: Jogo.conta("matar", "lobo", 1, 2)
			Jogo.conta("chefe", "g_touro", 1); Jogo.escolha["suprema"] = 17; Jogo.renome["porto_ipe"] = 55; Jogo.mudou.emit()
			await espera(float(arg("dorme")) if arg("dorme") != "" else 4.0); await get_tree().process_frame; var f := FileAccess.open(ref, FileAccess.WRITE); f.store_string(retrato()); f.close(); print("PRONTO"); await espera(60)
		"botao":   # botão Voltar do celular logo depois de ganhar algo, e saída para outro aplicativo
			P.inicio._escolhe(0); P.inicio._pronto(); await espera(0.5); P.hud.fechar(true)
			Jogo.reis = 777.0; get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST); print("voltar salvou ", Jogo.ver(0).get("reis"), " janela ", P.hud.jan_nome)
			Jogo.reis = 888.0; P.notification(NOTIFICATION_APPLICATION_FOCUS_OUT); print("sair da frente salvou ", Jogo.ver(0).get("reis"))
			Jogo.reis = 999.0; P.notification(NOTIFICATION_APPLICATION_PAUSED); print("pausa salvou ", Jogo.ver(0).get("reis"), " fecha sozinho: ", get_tree().quit_on_go_back)
			for c in Dados.CIDADES: Jogo.bancos[c] = []; for k in 96: Jogo.bancos[c].append(Jogo.it("espada_b", 8, 4, 4))
			for k in 32: Jogo.mochila.append(Jogo.it("espada_b", 8, 4, 4))
			for k in 2000: Jogo.mercado["porto_ipe|espada_%d|8|4|4" % k] = 1.23456
			var t1 := Time.get_ticks_usec(); P.salva_tudo(); print("cheio salvar us ", Time.get_ticks_usec() - t1, " tamanho ", FileAccess.get_file_as_string(Jogo.ARQ % 0).length()); get_tree().quit()
		"volta":
			var t0 := Time.get_ticks_usec(); print("ficha ", Jogo.ver(0).get("nome", "NENHUMA"), " ler us ", Time.get_ticks_usec() - t0); P.inicio._escolhe(0)
			if P.inicio and P.inicio.fase == "criar": print("FALHOU: pediu personagem novo"); get_tree().quit(1); return
			await espera(0.5); var a := FileAccess.get_file_as_string(ref); var b := retrato(); print("IGUAL" if a == b else "FALHOU: diferente"); if a != b: print(a, "\n", b)
			t0 = Time.get_ticks_usec(); P.salva_tudo(); print("salvar us ", Time.get_ticks_usec() - t0); get_tree().quit(0 if a == b else 1)
