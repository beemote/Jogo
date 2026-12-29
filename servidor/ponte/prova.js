// Confere uma ponte no ar: bun prova.js wss://endereco   (abre um mundo, entra com o código e troca recados)
const base = process.argv[2], T = 15000;
const morre = t => { console.error("FALHOU:", t); process.exit(1); };
setTimeout(() => morre("demorou demais"), T);
const bin = u => { const w = new WebSocket(u); w.binaryType = "arraybuffer"; w.onerror = () => morre("não ligou em " + u.split("?")[0]); return w; };
const dono = bin(base + "/abre"); let visita, t0;
dono.onmessage = e => {
  if (typeof e.data === "string") { const { codigo } = JSON.parse(e.data); console.log("código", codigo); visita = bin(base + "/entra?c=" + codigo); visita.onopen = () => { t0 = Date.now(); visita.send(new Uint8Array([1, 2, 3])); }; visita.onmessage = v => { const b = new Uint8Array(v.data); if (b.join() !== "7,8,9") morre("recado trocado"); console.log("ida e volta em", Date.now() - t0, "ms"); visita.onmessage = visita.onerror = dono.onerror = null; dono.send("fim"); console.log("PONTE OK"); setTimeout(() => process.exit(0), 300); }; return; }
  const b = new Uint8Array(e.data);
  if (b[0] === 1) { if (b.slice(3).join() !== "1,2,3") morre("recado trocado"); dono.send(new Uint8Array([1, b[1], b[2], 7, 8, 9])); }
};
