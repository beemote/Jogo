class_name Arquivo
## Gravação segura: cada arquivo tem duas cópias ("x" e "x.2") e a gravação cai sempre na mais velha.
## Se o aparelho desligar no meio, a outra cópia continua inteira. O que foi gravado é lido de volta e conferido.
## Primeira linha: "#número-da-gravação confere"; o resto é o texto. Arquivos antigos, sem essa linha, ainda abrem.
static var _n := {}   ## caminho -> [número da última gravação, cópia em que ela está]
static func _abre(c: String) -> Array:   ## [número, data, texto] ou vazio se não presta
	if not FileAccess.file_exists(c): return []
	var tx := FileAccess.get_file_as_string(c); if tx == "": return []
	if not tx.begins_with("#"): return [0, FileAccess.get_modified_time(c), tx]
	var i := tx.find("\n"); if i < 0: return []
	var q := tx.substr(1, i - 1).split(" "); var r := tx.substr(i + 1)
	return [int(q[0]), 0, r] if q.size() == 2 and q[1] == r.md5_text() else []
static func le(c: String) -> Dictionary:   ## a cópia inteira mais nova; ".tmp" é o que as versões antigas deixaram para trás
	var melhor := []; var fim := {}; var onde := 0
	for k in 3:
		var a := _abre(c + ["", ".2", ".tmp"][k]); if a.is_empty() or not melhor.is_empty() and (a[0] < melhor[0] or a[0] == melhor[0] and a[1] < melhor[1]): continue
		var j := JSON.new(); if j.parse(a[2]) != OK or not j.data is Dictionary: continue
		melhor = a; fim = j.data; onde = k
	_n[c] = [melhor[0] if not melhor.is_empty() else 0, onde]; return fim
static func grava(c: String, tx: String) -> bool:   ## confere o que ficou no disco antes de dizer que salvou
	if not _n.has(c): le(c)
	var n: int = _n[c][0] + 1; var k: int = 0 if _n[c][1] == 1 else 1
	for q in [k, 1 - k]:
		var f := FileAccess.open(c + ["", ".2"][q], FileAccess.WRITE); if f == null: continue
		f.store_string("#%d %s\n%s" % [n, tx.md5_text(), tx]); f.flush(); f.close(); var a := _abre(c + ["", ".2"][q])
		if not a.is_empty() and a[0] == n: _n[c] = [n, q]; return true
	return false
static func existe(c: String) -> bool: return ["", ".2", ".tmp"].any(func(x): return FileAccess.file_exists(c + x))
static func apaga(c: String) -> void:
	_n.erase(c); var d := DirAccess.open(c.get_base_dir())
	for x in ["", ".2", ".tmp"]:
		if not FileAccess.file_exists(c + x): continue
		if d: d.remove(c.get_file() + x)
		if FileAccess.file_exists(c + x): var f := FileAccess.open(c + x, FileAccess.WRITE); if f: f.close()   # não deixou apagar: esvazia
static func limpo(v):   ## número quebrado (infinito) estragaria o arquivo inteiro
	if v is float: return v if is_finite(v) else 0.0
	if v is Dictionary:
		var d := {}
		for k in v: d[k] = limpo(v[k])
		return d
	if v is Array: return v.map(limpo)
	return v
