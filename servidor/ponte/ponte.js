// Ponte do Ferrovento: liga quem entra com o código ao aparelho de quem abriu o mundo.
// Não guarda nada nem entende o jogo, só repassa. Roda com: bun ponte.js   (porta em PORT, 8080)
// Anfitrião: /abre[?codigo=..&chave=..]   Visita: /entra?c=CODIGO   Saúde: /
// Quadros com o anfitrião: [1][id16][dados] um · [2][id16] saiu/tira · [3][id16] chegou · [4][n][id16...][dados] vários
const LETRAS = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ", MAX_VISITAS = 12, MAX_SALAS = 500, MAX_POR_IP = 8, ESPERA = 90000, MAX_FILA = 4 << 20;
const salas = new Map(), erros = new Map();
let seq = 0;
const sorteia = n => Array.from(crypto.getRandomValues(new Uint8Array(n)), b => LETRAS[b & 31]).join("");
const ip = (r, s) => r.headers.get("fly-client-ip") || r.headers.get("cf-connecting-ip") || r.headers.get("x-real-ip") || (r.headers.get("x-forwarded-for") || "").split(",")[0].trim() || s.requestIP(r)?.address || "?";
function variante(...L) {   // ["nao", texto] no formato binário do Godot
  const p = []; const u = n => { const b = Buffer.alloc(4); b.writeUInt32LE(n); p.push(b); };
  u(28); u(L.length); for (const t of L) { const b = Buffer.from(t); u(4); u(b.length); p.push(b, Buffer.alloc((4 - b.length % 4) % 4)); }
  return Buffer.concat(p);
}
function quadro(tipo, id, dados) { const b = Buffer.allocUnsafe(3 + (dados ? dados.length : 0)); b[0] = tipo; b.writeUInt16LE(id, 1); if (dados) b.set(dados, 3); return b; }
function manda(ws, b) { if (ws.getBufferedAmount() > MAX_FILA) ws.close(1013, "lento"); else ws.sendBinary(b); }
const tchau = v => setTimeout(() => v.close(), 1500);   // tempo de o último recado chegar
function fecha_sala(s) { clearTimeout(s.fim); salas.delete(s.codigo); for (const v of s.gente.values()) { v.sendBinary(variante("nao", "O anfitrião fechou o mundo")); tchau(v); } s.gente.clear(); }

const srv = Bun.serve({
  port: Number(process.env.PORT || 8080),
  fetch(req, server) {
    const u = new URL(req.url), quem = ip(req, server);
    if (u.pathname === "/abre") {
      let s = salas.get(u.searchParams.get("codigo") || ""); if (s && s.chave !== u.searchParams.get("chave")) s = null;
      if (!s && (salas.size >= MAX_SALAS || [...salas.values()].filter(x => x.ip === quem).length >= MAX_POR_IP)) return new Response("cheio", { status: 503 });
      return server.upgrade(req, { data: { dono: true, sala: s, ip: quem } }) ? undefined : new Response("ponte", { status: 426 });
    }
    if (u.pathname === "/entra") {
      const e = erros.get(quem) || 0; if (e > 30) return new Response("espere", { status: 429 });
      const c = (u.searchParams.get("c") || "").toUpperCase(); const ok = salas.has(c); if (!ok) erros.set(quem, e + 1);
      return server.upgrade(req, { data: { dono: false, codigo: c, ip: quem } }) ? undefined : new Response("ponte", { status: 426 });
    }
    return new Response(`ponte ferrovento ok ${salas.size}\n`);
  },
  websocket: {
    maxPayloadLength: 1 << 21, idleTimeout: 30, sendPings: true, perMessageDeflate: false,
    open(ws) {
      const d = ws.data;
      if (d.dono) {
        let s = d.sala; if (s && salas.get(s.codigo) !== s) s = null;
        if (!s) { let c; do c = sorteia(6); while (salas.has(c)); s = { codigo: c, chave: sorteia(20), ip: d.ip, gente: new Map() }; salas.set(c, s); }
        clearTimeout(s.fim); const velho = s.dono; s.dono = ws; d.sala = s; if (velho) velho.close();
        ws.sendText(JSON.stringify({ codigo: s.codigo, chave: s.chave })); return;
      }
      const s = salas.get(d.codigo); if (!s) { ws.sendBinary(variante("nao", "Nenhum mundo aberto com esse código")); tchau(ws); return; }
      if (!s.dono) { ws.close(1013, "volte"); return; }   // o anfitrião está voltando: o jogo tenta de novo sozinho
      if (s.gente.size >= MAX_VISITAS) { ws.sendBinary(variante("nao", "Esse mundo está cheio")); tchau(ws); return; }
      do seq = seq % 65535 + 1; while (s.gente.has(seq)); d.id = seq; d.sala = s; s.gente.set(seq, ws); manda(s.dono, quadro(3, seq));
    },
    message(ws, m) {
      const d = ws.data, s = d.sala; if (!s) return;
      if (!d.dono) { if (s.dono && typeof m !== "string" && s.gente.get(d.id) === ws) manda(s.dono, quadro(1, d.id, m)); return; }
      if (s.dono !== ws) return;
      if (typeof m === "string") { if (m === "fim") fecha_sala(s); return; }
      if (m.length < 3) return;
      if (m[0] === 4) { const n = m[1]; if (m.length < 2 + n * 2) return; const c = m.subarray(2 + n * 2); for (let k = 0; k < n; k++) { const v = s.gente.get(m.readUInt16LE(2 + k * 2)); if (v) manda(v, c); } return; }
      const v = s.gente.get(m.readUInt16LE(1)); if (!v) return;
      if (m[0] === 1) manda(v, m.subarray(3)); else if (m[0] === 2) { s.gente.delete(v.data.id); tchau(v); }
    },
    close(ws) {
      const d = ws.data, s = d.sala; if (!s) return;
      if (!d.dono) { if (s.gente.get(d.id) === ws) { s.gente.delete(d.id); if (s.dono) manda(s.dono, quadro(2, d.id)); } return; }
      if (s.dono !== ws) return;
      s.dono = null; for (const v of s.gente.values()) v.close(1013, "volte"); s.gente.clear(); s.fim = setTimeout(() => fecha_sala(s), ESPERA);
    },
  },
});
setInterval(() => erros.clear(), 60000);
console.log("Ponte aberta na porta", srv.port);
