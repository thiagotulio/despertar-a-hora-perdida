// Sons do zelador: campainha do elevador e casca estalando. Uso: node casulo.mjs <pasta>
import path from "node:path"; import { homedir as casa } from "node:os"; import { pathToFileURL as url } from "node:url";
const { rng, gravarWav, normalizar, fades, resumo, SR } = await import(url(path.join(process.env.FERRAMENTAS_SOM || path.join(casa(), "ferramentas-som"), "lib/wav.mjs")).href);
const S = SR || 44100, dir = process.argv[2]; const R = rng(77);
const buf = (s) => new Float32Array(Math.round(s * S));
function baque(b, { f0, f1, dur, a = 1, t0 = 0, drive = 1 }) { let ph = 0; const n = dur * S; for (let i = 0; i < n * 5 && i + t0 * S < b.length; i++) { const t = i / S; const f = f1 + (f0 - f1) * Math.exp(-t / (dur * 0.25)); ph += 2 * Math.PI * f / S; b[Math.floor(i + t0 * S)] += Math.tanh(Math.sin(ph) * drive) * a * Math.exp(-t / dur) * Math.min(1, i / 40); } }
function ruido(b, { fa, fb, dur, a = 1, t0 = 0, q = 1.2, atk = 0.001 }) { let l = 0, bp = 0; for (let i = 0; i + t0 * S < b.length; i++) { const t = i / S; if (t > dur * 6) break; const f = fb + (fa - fb) * Math.exp(-t / dur); const g = 2 * Math.sin(Math.PI * Math.min(f, 9000) / S); const x = R() * 2 - 1; l += g * bp; const h = x - l - bp / q; bp += g * h; b[Math.floor(i + t0 * S)] += bp * a * Math.min(1, t / atk) * Math.exp(-Math.max(0, t - atk) / dur); } }
function anel(b, { f, dur, a = 1, t0 = 0, par = [1, 2.76, 5.4, 8.9] }) { par.forEach((p, k) => { for (let i = 0; i + t0 * S < b.length; i++) { const t = i / S; b[Math.floor(i + t0 * S)] += Math.sin(2 * Math.PI * f * p * t) * a / (k + 1) * Math.exp(-t * (1 + k * 0.8) / dur) * Math.min(1, i / 30); } }); }
function eco(b, s, g, n = 3) { const d = Math.round(s * S); for (let k = 0; k < n; k++) for (let i = b.length - 1; i >= d; i--) b[i] += b[i - d] * g * Math.pow(0.6, k); }
function salva(nome, b, vol = 0.9) { for (let i = 0; i < b.length; i++) b[i] = Math.tanh(b[i] * 1.3); const c = [b]; normalizar(c, vol); fades(c, 0.0005, 0.03); gravarWav(path.join(dir, nome + ".wav"), c); console.log(resumo(nome, c)); }
let b;
b = buf(1.3); anel(b, { f: 988, dur: 0.35, a: 0.8, par: [1, 2, 3.01] }); anel(b, { f: 784, dur: 0.5, a: 0.8, t0: 0.28, par: [1, 2, 3.01] }); eco(b, 0.12, 0.2); salva("casulo_ding", b, 0.7);
b = buf(0.6); baque(b, { f0: 150, f1: 48, dur: 0.09, a: 0.9, drive: 3 }); for (let k = 0; k < 11; k++) ruido(b, { fa: 1800 + R() * 3500, fb: 500, dur: 0.009 + R() * 0.012, a: 1.1, t0: R() * 0.32, q: 3 }); salva("casulo_casca", b, 0.85);
