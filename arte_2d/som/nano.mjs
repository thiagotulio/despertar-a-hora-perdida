// Sons do Jin Mu-gyeol. Uso: node nano.mjs <pasta>
import path from "node:path"; import { homedir as casa } from "node:os"; import { pathToFileURL as url } from "node:url";
const { rng, gravarWav, normalizar, fades, resumo, SR } = await import(url(path.join(process.env.FERRAMENTAS_SOM || path.join(casa(), "ferramentas-som"), "lib/wav.mjs")).href);
const S = SR || 44100, dir = process.argv[2]; const R = rng(707);
const buf = (s) => new Float32Array(Math.round(s * S));
function salva(nome, b, vol = 0.8) { for (let i = 0; i < b.length; i++) b[i] = Math.tanh(b[i] * 1.3); const c = [b]; normalizar(c, vol); fades(c, 0.001, 0.04); gravarWav(path.join(dir, nome + ".wav"), c); console.log(resumo(nome, c)); }
// enxame: muitas asinhas desafinadas, com cliques de metal por cima
let b = buf(0.9);
for (let k = 0; k < 9; k++) { const f = 150 + R() * 190, m = 5 + R() * 9, p = R() * 6; let ph = R(); for (let i = 0; i < b.length; i++) { const t = i / S; ph = (ph + f * (1 + 0.06 * Math.sin(t * m * 6.28 + p)) / S) % 1; b[i] += (ph * 2 - 1) * 0.12 * (0.6 + 0.4 * Math.sin(t * m * 9 + p)) * Math.min(1, t / 0.06) * Math.exp(-Math.max(0, t - 0.4) / 0.22); } }
for (let k = 0; k < 16; k++) { const t0 = Math.floor(R() * 0.7 * S), f = 3000 + R() * 3500; for (let i = 0; i + t0 < b.length && i < 0.03 * S; i++) b[i + t0] += Math.sin(i / S * 6.283 * f) * 0.3 * Math.exp(-i / S / 0.005); }
salva("nano_enxame", b, 0.7);
// copia: tres bipes que sobem e um varrido digital em degraus
b = buf(0.5);
[880, 1175, 1760].forEach((f, k) => { const t0 = Math.floor(k * 0.06 * S); for (let i = 0; i + t0 < b.length; i++) { const t = i / S; b[i + t0] += (Math.sin(t * 6.283 * f) + 0.3 * Math.sign(Math.sin(t * 6.283 * f))) * 0.45 * Math.exp(-t / 0.06) * Math.min(1, i / 40); } });
{ let ph = 0; for (let i = 0; i < 0.3 * S; i++) { const t = i / S; ph += Math.floor(4 + t * 40) * 170 / S; b[i] += Math.sin(ph * 6.283) * 0.25 * Math.exp(-t / 0.12); } }
salva("nano_copia", b, 0.7);
// metal liquido: pancada curta com anel que escorrega para baixo
b = buf(0.4);
[1, 1.51, 2.23, 3.4].forEach((p, k) => { let ph = 0; for (let i = 0; i < b.length; i++) { const t = i / S; ph += 520 * p * (0.75 + 0.5 * Math.exp(-t / 0.05)) / S; b[i] += Math.sin(ph * 6.283) * 0.5 / (k + 1) * Math.exp(-t / (0.09 - k * 0.015)); } });
{ let ph = 0; for (let i = 0; i < b.length; i++) { const t = i / S; ph += (70 + 150 * Math.exp(-t / 0.02)) / S; b[i] += Math.sin(ph * 6.283) * 0.9 * Math.exp(-t / 0.06) + (R() * 2 - 1) * 0.6 * Math.exp(-t / 0.012); } }
salva("nano_metal", b, 0.8);
