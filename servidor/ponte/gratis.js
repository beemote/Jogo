// Ponte do Ferrovento no plano gratuito da Cloudflare (Workers + Durable Objects). Mesmas regras de ponte.js.
// Cada mundo aberto é uma Sala; o código do mundo é o nome dela.
// Quadros com o anfitrião: [1][id16][dados] um · [2][id16] saiu/tira · [3][id16] chegou · [4][n][id16...][dados] vários
const LETRAS = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ", MAX_VISITAS = 12, ESPERA = 90000, MAX_RECADO = 1 << 20;
const sorteia = n => Array.from(crypto.getRandomValues(new Uint8Array(n)), b => LETRAS[b & 31]).join("");
const VALE = /^[2-9A-HJ-NP-Z]{6}$/;
function nao(texto) {   // ["nao", texto] no formato binário do Godot
  const L = ["nao", texto].map(t => new TextEncoder().encode(t)), tam = 8 + L.reduce((s, b) => s + 8 + Math.ceil(b.length / 4) * 4, 0);
  const r = new Uint8Array(tam), v = new DataView(r.buffer); v.setUint32(0, 28, true); v.setUint32(4, 2, true); let p = 8;
  for (const b of L) { v.setUint32(p, 4, true); v.setUint32(p + 4, b.length, true); r.set(b, p + 8); p += 8 + Math.ceil(b.length / 4) * 4; }
  return r;
}
function quadro(tipo, id, dados) { const r = new Uint8Array(3 + (dados ? dados.length : 0)); r[0] = tipo; r[1] = id & 255; r[2] = id >> 8; if (dados) r.set(dados, 3); return r; }
const manda = (ws, b) => { try { ws.send(b); } catch { } };
const fecha = (ws, c = 1000, t = "") => { try { ws.close(c, t); } catch { } };
const tchau = ws => setTimeout(() => fecha(ws), 1500);   // tempo de o último recado chegar

export default {
  async fetch(req, env) {
    const u = new URL(req.url);
    if (u.pathname !== "/abre" && u.pathname !== "/entra") return new Response("ponte ferrovento ok\n");
    if (req.headers.get("Upgrade") !== "websocket") return new Response("ponte", { status: 426 });
    const sala = c => env.SALA.get(env.SALA.idFromName(c), { locationHint: "sam" });   // perto do Brasil
    if (u.pathname === "/entra") {
      const c = (u.searchParams.get("c") || "").toUpperCase(); u.searchParams.set("c", VALE.test(c) ? c : ""); return sala(VALE.test(c) ? c : "nenhuma").fetch(new Request(u, req));
    }
    const antes = u.searchParams.get("codigo") || "", chave = u.searchParams.get("chave") || "";
    if (VALE.test(antes) && chave.length === 20) { const r = await sala(antes).fetch(new Request(u, req)); if (r.status === 101) return r; }
    for (let k = 0; k < 5; k++) {
      const c = sorteia(6); u.searchParams.set("codigo", c); u.searchParams.set("chave", sorteia(20)); u.searchParams.set("novo", "1");
      const r = await sala(c).fetch(new Request(u, req)); if (r.status === 101) return r;
    }
    return new Response("cheio", { status: 503 });
  },
};

export class Sala {
  constructor() { this.codigo = ""; this.chave = ""; this.dono = null; this.gente = new Map(); this.seq = 0; this.n = 0; }
  async fetch(req) {
    const u = new URL(req.url), abre = u.pathname === "/abre";
    if (abre && this.codigo && (u.searchParams.has("novo") || u.searchParams.get("chave") !== this.chave)) return new Response("ocupada", { status: 409 });
    const par = new WebSocketPair(), ws = par[1]; ws.accept(); try { ws.binaryType = "arraybuffer"; } catch { }
    if (abre) this.abre(ws, u.searchParams.get("codigo"), u.searchParams.get("chave")); else this.entra(ws);
    return new Response(null, { status: 101, webSocket: par[0] });
  }
  ouve(ws, recado, saiu) {
    let foi = false; const fim = () => { if (!foi) { foi = true; fecha(ws); saiu(); } };
    ws.addEventListener("message", e => { this.n++; const d = typeof e.data === "string" ? e.data : new Uint8Array(e.data); if (d.length <= MAX_RECADO) recado(d); });
    ws.addEventListener("close", fim); ws.addEventListener("error", fim);
  }
  abre(ws, codigo, chave) {
    clearTimeout(this.fim); clearInterval(this.pulso); const velho = this.dono; if (!this.codigo) { this.n = 0; this.desde = Date.now(); } this.codigo = codigo; this.chave = chave; this.dono = ws; if (velho) fecha(velho);
    this.pulso = setInterval(() => manda(ws, new Uint8Array([0])), 25000);   // ligação parada cai: um toque de vez em quando
    this.ouve(ws, m => this.doDono(ws, m), () => {
      if (this.dono !== ws) return;
      this.dono = null; clearInterval(this.pulso); for (const v of this.gente.values()) fecha(v, 1013, "volte"); this.gente.clear(); this.fim = setTimeout(() => this.acaba(), ESPERA);
    });
    manda(ws, JSON.stringify({ codigo, chave }));
  }
  entra(ws) {
    const recusa = t => { manda(ws, nao(t)); tchau(ws); };
    if (!this.codigo) return recusa("Nenhum mundo aberto com esse código");
    if (!this.dono) return fecha(ws, 1013, "volte");   // o anfitrião está voltando: o jogo tenta de novo sozinho
    if (this.gente.size >= MAX_VISITAS) return recusa("Esse mundo está cheio");
    do this.seq = this.seq % 65535 + 1; while (this.gente.has(this.seq));
    const id = this.seq; this.gente.set(id, ws);
    this.ouve(ws, m => { if (this.dono && typeof m !== "string" && this.gente.get(id) === ws) manda(this.dono, quadro(1, id, m)); },
      () => { if (this.gente.get(id) === ws) { this.gente.delete(id); if (this.dono) manda(this.dono, quadro(2, id)); } });
    manda(this.dono, quadro(3, id));
  }
  doDono(ws, m) {
    if (this.dono !== ws) return;
    if (typeof m === "string") { if (m === "fim") this.acaba(); return; }
    if (m.length < 3) return;
    const id = k => m[k] | m[k + 1] << 8;
    if (m[0] === 4) { const n = m[1]; if (m.length < 2 + n * 2) return; const c = m.slice(2 + n * 2); for (let k = 0; k < n; k++) { const v = this.gente.get(id(2 + k * 2)); if (v) manda(v, c); } return; }
    const v = this.gente.get(id(1)); if (!v) return;
    if (m[0] === 1) manda(v, m.slice(3)); else if (m[0] === 2) { this.gente.delete(id(1)); tchau(v); }
  }
  acaba() {
    if (this.codigo) console.log("sala fechou:", this.n, "recados em", Math.round((Date.now() - this.desde) / 1000), "s");
    clearTimeout(this.fim); clearInterval(this.pulso); const d = this.dono; this.codigo = ""; this.chave = ""; this.dono = null;
    for (const v of this.gente.values()) { manda(v, nao("O anfitrião fechou o mundo")); tchau(v); }
    this.gente.clear(); if (d) tchau(d);
  }
}
