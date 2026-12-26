// Compoe as musicas de cada arena (partituras em JSON) para o kit ferramentas-som/musica.mjs (pasta do usuario ou FERRAMENTAS_SOM).
// Forma de 32 compassos: A B A' B'. Uso: node musicas.mjs <pasta dos wav>
import { homedir as casa } from "node:os";
import fs from "node:fs"; import path from "node:path"; import { execFile } from "node:child_process"; import { promisify } from "node:util"; import { fileURLToPath } from "node:url";
const AQUI = path.dirname(fileURLToPath(import.meta.url)), SAIDA = path.resolve(process.argv[2] || "."), run = promisify(execFile);
const N = ["C","C#","D","D#","E","F","F#","G","G#","A","A#","B"], IX = { Db: "C#", Eb: "D#", Gb: "F#", Ab: "G#", Bb: "A#" };
const raiz = (c) => { const r = c.match(/^[A-G][#b]?/)[0]; return IX[r] || r; };
const nota = (c, o, s = 0) => { const k = N.indexOf(raiz(c)) + s; return N[((k % 12) + 12) % 12] + (o + Math.floor(k / 12)); };
const R8 = Array(8).fill("-:1").join(" ");
const x = (s, n) => Array(n).fill(s).join(" ");
// baixo: padrao de [semitons, duracao] por compasso
const baixo = (ch, pad, o = 2) => ch.map((c) => pad.map(([s, d]) => s === null ? `-:${d}` : `${nota(c, o, s)}:${d}`).join(" ")).join(" | ");
const ac = (ch) => ch.map((c) => c + ":1").join(" | ");
const T = {};

{ // menu: caixinha de musica e relogio
  const A = ["Am","F","C","G","Am","F","Dm","E"], B = ["F","G","Em","Am","F","G","E","E"], all = [...A, ...B];
  const mA = "E5:4 A5:4 B5:4 C6:4 | A5:2. F5:4 | G5:4 E5:4 C5:4 E5:4 | D5:2. B4:4 | C5:4 E5:4 A5:4 C6:4 | C6:4. B5:8 A5:2 | F5:4 A5:4 D6:4 C6:4 | B5:2 G#5:2";
  const mB = "A5:4 C6:4 F5:2 | B5:4 D6:4 G5:2 | G5:4 B5:4 E5:2 | A5:2. E5:4 | F5:4 A5:4 C6:4 F6:4 | E6:4 D6:4 B5:2 | G#5:4 B5:4 E6:2 | D6:4 B5:4 G#5:2";
  T.menu = { bpm: 88, faixas: [
    { instrumento: "caixinha_de_musica", volume: 88, reverb: 0.7, notas: `${mA} | ${mB}` },
    { instrumento: "harpa", volume: 52, reverb: 0.6, pan: -0.3, acordes: ac(all), estilo: "arpejo" },
    { instrumento: "cordas_lentas", volume: 58, reverb: 0.7, acordes: ac(all) },
    { instrumento: "contrabaixo", volume: 60, notas: baixo(all, [[0, "2."], [7, "4"]]) },
    { bateria: "claves:4 bloco:4 claves:4 bloco:4", volume: 38 } ] };
}
{ // terraco (Ha-jun): synth de madrugada
  const A = ["Dm","Dm","Bb","C","Dm","Dm","Gm","A"], B = ["Bb","C","Dm","F","Bb","C","A","A"], all = [...A, ...B, ...A, ...B];
  const mA = "D5:8 F5:8 A5:4 G5:8 F5:8 G5:8 A5:8 | -:8 D5:8 F5:8 A5:8 C6:4 A5:4 | A#5:8 A5:8 F5:4 D5:8 F5:8 G5:8 F5:8 | E5:4. G5:8 C5:4 E5:4 | D5:8 F5:8 A5:4 G5:8 F5:8 G5:8 A5:8 | D6:4 C6:8 A5:8 F5:4 A5:4 | A#5:8 A5:8 G5:8 A#5:8 D6:4 A#5:4 | A5:4 C#6:4 E6:4 C#6:4";
  const mB = "D6:4. C6:8 A#5:4 F5:4 | E6:4. D6:8 C6:4 G5:4 | F6:4 E6:8 D6:8 A5:4 D6:4 | C6:2 A5:4 C6:4 | D6:4. C6:8 A#5:4 D6:4 | E6:4 G6:4 E6:4 C6:4 | C#6:8 E6:8 A5:8 C#6:8 E6:8 G6:8 E6:8 C#6:8 | A6:2 E6:4 C#6:4";
  T.rooftop = { bpm: 152, faixas: [
    { instrumento: "sintetizador_serra", volume: 78, reverb: 0.4, notas: `${mA} | ${mB} | ${R8} | ${mB}` },
    { instrumento: "guitarra_distorcida", volume: 66, pan: 0.2, notas: `${R8} ${R8} ${mA} | ${R8}` },
    { instrumento: "sintetizador_quadrado", volume: 40, pan: -0.4, reverb: 0.5, acordes: ac(all), oitava: 4, estilo: "arpejo", passo: "16" },
    { instrumento: "pad_quente", volume: 55, acordes: ac(all) },
    { instrumento: "baixo_sintetizado", volume: 92, notas: baixo(all, [[0,"8"],[0,"8"],[12,"8"],[0,"8"],[0,"8"],[12,"8"],[0,"8"],[7,"8"]]) },
    { bateria: x("bumbo+chimbal:8 chimbal:8 caixa+chimbal:8 bumbo+chimbal:8 bumbo+chimbal:8 chimbal:8 caixa+chimbal:8 chimbal_aberto:8", 7) + " bumbo:8 caixa:16 caixa:16 caixa:8 tom_agudo:8 tom_agudo:8 tom_medio:8 tom_grave:8 prato:8", volume: 88 } ] };
}
{ // cais (Seo-ah): cordas de tempestade
  const A = ["Em","C","D","Bm","Em","C","Am","B"], B = ["C","D","Em","G","Am","C","B","B"], all = [...A, ...B, ...A, ...B];
  const mA = "E5:4. F#5:8 G5:4 B5:4 | C6:4. B5:8 G5:2 | A5:4. G5:8 F#5:4 D5:4 | F#5:2 B4:4 D5:4 | E5:4. F#5:8 G5:4 B5:4 | E6:4. D6:8 C6:4 G5:4 | A5:4 C6:4 B5:4 A5:4 | B5:2 D#5:4 F#5:4";
  const mB = "G5:8 C6:8 E6:4 D6:4 C6:4 | A5:8 D6:8 F#6:4 E6:4 D6:4 | G6:4. F#6:8 E6:4 B5:4 | D6:2 B5:4 G5:4 | C6:8 B5:8 A5:4 E6:4 C6:4 | G6:4 E6:4 C6:4 E6:4 | D#6:4. E6:8 F#6:4 D#6:4 | B5:2 F#5:4 B5:4";
  T.pier = { bpm: 138, faixas: [
    { instrumento: "violino", volume: 92, reverb: 0.5, notas: `${mA} | ${mB} | ${R8} | ${mB}` },
    { instrumento: "trompa", volume: 86, reverb: 0.5, pan: 0.2, notas: `${R8} ${R8} ${mA.replace(/([A-G]#?)(\d):/g, (_, n, o) => n + (o - 1) + ":")} | ${R8}` },
    { instrumento: "cordas", volume: 66, acordes: ac(all), estilo: "pulsado", passo: "8" },
    { instrumento: "harpa", volume: 50, pan: -0.4, acordes: ac(all), oitava: 4, estilo: "arpejo", passo: "16" },
    { instrumento: "baixo_palheta", volume: 84, notas: baixo(all, [[0,"4."],[0,"8"],[7,"4"],[12,"8"],[7,"8"]]) },
    { instrumento: "timpano", volume: 74, notas: baixo(all, [[0,"4"],[null,"4"],[null,"4"],[0,"8"],[0,"8"]]) },
    { bateria: x("bumbo+chimbal:8 chimbal:8 chimbal:8 bumbo+chimbal:8 caixa+chimbal:8 chimbal:8 bumbo+chimbal:8 chimbal:8", 7) + " bumbo:8 tom_agudo:8 tom_agudo:8 tom_medio:8 caixa:8 tom_medio:8 tom_grave:8 prato:8", volume: 80 } ] };
}
{ // oficina (Kyung-min): cravo e engrenagens
  const A = ["Gm","D7","Gm","Cm","Eb","Bb","Cm","D7"], B = ["Eb","F","Bb","Gm","Cm","Gm","D7","D7"], all = [...A, ...B, ...A, ...B];
  const mA = "G5:8 A#5:8 D6:8 A#5:8 G5:8 F#5:8 G5:8 A5:8 | F#5:8 A5:8 C6:8 A5:8 F#5:8 E5:8 F#5:8 D5:8 | G5:8 A#5:8 D6:8 G6:8 F6:8 D6:8 A#5:8 G5:8 | D#6:8 D6:8 C6:8 G5:8 C6:4 D#6:4 | G6:8 F6:8 D#6:8 A#5:8 G5:8 A#5:8 D#6:4 | F6:8 D6:8 A#5:8 F5:8 D5:8 F5:8 A#5:4 | C6:8 D6:8 D#6:8 G6:8 D#6:8 C6:8 A5:8 G5:8 | F#5:8 A5:8 D6:8 F#6:8 D6:2";
  const mB = "A#5:4. G5:8 D#6:4 A#5:4 | C6:4. A5:8 F6:4 C6:4 | D6:4 F6:4 A#6:4 F6:4 | G6:4. F6:8 D6:2 | D#6:4. D6:8 C6:4 G5:4 | A#5:4. A5:8 G5:4 D6:4 | F#6:8 G6:8 A6:8 F#6:8 D6:8 C6:8 A5:8 F#5:8 | D6:2 -:2";
  T.workshop = { bpm: 144, faixas: [
    { instrumento: "cravo", volume: 86, reverb: 0.3, notas: `${mA} | ${R8} ${mA} | ${R8}` },
    { instrumento: "violoncelo", volume: 92, reverb: 0.4, pan: 0.15, notas: `${R8} ${mB.replace(/([A-G]#?)(\d):/g, (_, n, o) => n + (o - 1) + ":")} | ${R8} ${mB.replace(/([A-G]#?)(\d):/g, (_, n, o) => n + (o - 1) + ":")}` },
    { instrumento: "sinos_tubulares", volume: 60, reverb: 0.7, notas: `${R8} ${R8} ${R8} ${B.map((c) => nota(c, 4) + ":1").join(" | ")}` },
    { instrumento: "pizzicato", volume: 74, pan: -0.3, acordes: ac(all), oitava: 4, estilo: "pulsado", passo: "4" },
    { instrumento: "baixo_dedo", volume: 90, notas: baixo(all, [[0,"8"],[null,"8"],[7,"8"],[0,"8"],[null,"8"],[0,"8"],[7,"8"],[12,"8"]]) },
    { bateria: x("bumbo+bloco:8 claves:8 bloco:8 claves:8 caixa+bloco:8 claves:8 bumbo+bloco:8 claves:8", 3) + " bumbo+bloco:8 claves:8 bumbo+bloco:8 claves:8 caixa+bloco:8 caixa:8 caixa+bloco:8 chimbal_aberto:8", volume: 82 } ] };
}
{ // feira (Tae-ho): funk de metais
  const A = ["Cm7","Cm7","Fm7","Cm7","Ab","G7","Cm7","G7"], B = ["Fm7","Bb7","Ebmaj7","Ab","Fm7","G7","Cm7","Cm7"], all = [...A, ...B, ...A, ...B];
  const mA = "C5:8 D#5:8 -:8 F5:8 F#5:8 G5:8 -:4 | A#5:8 G5:8 F5:8 D#5:8 C5:4 -:4 | F5:8 G#5:8 -:8 A#5:8 C6:4 G#5:8 F5:8 | G5:4. D#5:8 C5:4 -:4 | C6:8 A#5:8 G#5:8 G5:8 G#5:4 C6:4 | B5:8 D6:8 G5:8 B5:8 D6:4 F5:4 | D#5:8 G5:8 C6:4 A#5:8 G5:8 F5:8 D#5:8 | D5:8 F5:8 G5:8 B5:8 D6:4 -:4";
  const mB = "C6:4. G#5:8 F5:4 G#5:4 | D6:4. A#5:8 F5:4 A#5:4 | D#6:4 D6:8 A#5:8 G5:4 A#5:4 | C6:2 G#5:4 C6:4 | F6:4. D#6:8 C6:4 G#5:4 | G6:4 F6:8 D6:8 B5:4 G5:4 | C6:8 D#6:8 G6:4 F6:8 D#6:8 C6:8 A#5:8 | C6:4 -:8 C6:8 C6:4 -:4";
  T.market = { bpm: 116, faixas: [
    { instrumento: "trompete", volume: 88, reverb: 0.3, notas: `${mA} | ${mB} | ${R8} | ${mB}` },
    { instrumento: "sax_tenor", volume: 88, reverb: 0.3, pan: 0.2, notas: `${R8} ${R8} ${mA.replace(/([A-G]#?)(\d):/g, (_, n, o) => n + (o - 1) + ":")} | ${R8}` },
    { instrumento: "guitarra_limpa", volume: 58, pan: -0.35, acordes: ac(all), oitava: 4, estilo: "pulsado", passo: "16" },
    { instrumento: "orgao", volume: 40, acordes: ac(all) },
    { instrumento: "baixo_dedo", volume: 98, notas: baixo(all, [[0,"8"],[0,"16"],[0,"16"],[null,"8"],[10,"8"],[12,"8"],[null,"16"],[10,"16"],[7,"8"],[0,"8"]]) },
    { bateria: x("bumbo+chimbal:8 chimbal:16 bumbo:16 caixa+chimbal:8 chimbal:16 caixa:16 chimbal:16 bumbo:16 bumbo+chimbal:8 caixa+chimbal:8 chimbal_aberto:8", 7) + " bumbo+chimbal:8 chimbal:8 caixa+chimbal:8 bumbo:8 conga_agudo:16 conga_agudo:16 conga_grave:8 caixa:16 caixa:16 prato:8", volume: 90 } ] };
}
{ // cripta: tambores e coro
  const A = ["Cm","Cm","Ab","Bb","Cm","Cm","Fm","G"], B = ["Ab","Bb","Cm","Eb","Fm","Db","G","G"], all = [...A, ...B, ...A, ...B];
  const mA = "C4:2 D#4:4 G4:4 | G#4:4. G4:8 D#4:2 | C5:2 G#4:4 D#4:4 | F4:4. D4:8 A#3:2 | C4:2 D#4:4 G4:4 | C5:4. A#4:8 G4:2 | G#4:4 C5:4 F5:4 D#5:4 | D5:2 B4:2";
  const mB = "D#5:2 C5:4 G#4:4 | F5:2 D5:4 A#4:4 | G5:4. F5:8 D#5:4 C5:4 | D#5:2 A#4:2 | C5:4 G#4:4 F4:4 G#4:4 | F5:4. D#5:8 C#5:2 | D5:4 G5:4 F5:4 D5:4 | B4:2 G4:2";
  T.dungeon = { bpm: 132, faixas: [
    { instrumento: "coro", volume: 96, reverb: 0.8, notas: `${mA} | ${mB} | ${R8} | ${mB}` },
    { instrumento: "guitarra_distorcida", volume: 74, notas: baixo(all, [[0,"8"],[0,"16"],[0,"16"],[0,"8"],[0,"8"],[1,"8"],[0,"8"],[7,"8"],[6,"8"]]) },
    { instrumento: "trombone", volume: 88, pan: 0.2, notas: `${R8} ${R8} ${mA} | ${R8}` },
    { instrumento: "cordas_tremolo", volume: 70, reverb: 0.5, acordes: ac(all), oitava: 4 },
    { instrumento: "baixo_palheta", volume: 88, notas: baixo(all, [[0,"8"],[0,"8"],[0,"8"],[0,"8"],[1,"8"],[0,"8"],[7,"8"],[6,"8"]]) },
    { instrumento: "taiko", volume: 92, notas: baixo(all, [[0,"4"],[0,"8"],[0,"8"],[0,"4"],[7,"8"],[7,"8"]]) },
    { bateria: x("bumbo:8 chimbal:8 bumbo:8 chimbal:8 caixa:8 chimbal:8 bumbo:8 chimbal:8", 7) + " bumbo:16 bumbo:16 bumbo:8 tom_grave:8 tom_grave:8 caixa:8 tom_medio:8 tom_grave:8 prato_chines:8", volume: 88 } ] };
}
{ // campanario (So-ri): orgao, coro e sinos
  const A = ["Fm","Db","Eb","C","Fm","Db","Bbm","C"], B = ["Db","Eb","Fm","Ab","Bbm","Fm","C","C"], all = [...A, ...B, ...A, ...B];
  const mA = "F5:8 G#5:8 C6:4 A#5:8 G#5:8 G5:8 G#5:8 | F5:4 C#6:4 C6:4 G#5:4 | G5:8 A#5:8 D#6:4 C#6:8 C6:8 A#5:8 G5:8 | C6:4. A#5:8 G5:4 E5:4 | F5:8 G#5:8 C6:4 F6:8 D#6:8 C#6:8 C6:8 | C#6:4 G#5:4 F6:4 C#6:4 | A#5:8 C6:8 C#6:8 F6:8 E6:4 C#6:4 | C6:4 E6:4 G6:4 E6:4";
  const mB = "F6:2 C#6:4 G#5:4 | G6:2 D#6:4 A#5:4 | G#6:4. G6:8 F6:4 C6:4 | D#6:2 C6:4 D#6:4 | F6:4. D#6:8 C#6:4 A#5:4 | C6:4. A#5:8 G#5:4 F5:4 | G5:8 C6:8 E6:8 G6:8 E6:8 C6:8 G5:8 E5:8 | C6:2 E6:4 G6:4";
  T.belfry = { bpm: 150, faixas: [
    { instrumento: "orgao", volume: 84, reverb: 0.6, notas: `${mA} | ${mB} | ${mA} | ${mB}` },
    { instrumento: "guitarra_distorcida", volume: 64, pan: 0.25, notas: `${R8} ${R8} ${R8} ${mB.replace(/([A-G]#?)(\d):/g, (_, n, o) => n + (o - 1) + ":")}` },
    { instrumento: "coro", volume: 78, reverb: 0.8, acordes: ac(all), oitava: 4 },
    { instrumento: "sinos_tubulares", volume: 92, reverb: 0.7, notas: all.map((c, i) => i % 2 ? "-:1" : nota(c, 4) + ":1").join(" | ") },
    { instrumento: "cordas", volume: 70, pan: -0.25, acordes: ac(all), estilo: "pulsado", passo: "8" },
    { instrumento: "baixo_palheta", volume: 92, notas: baixo(all, [[0,"8"],[0,"8"],[0,"8"],[0,"8"],[0,"8"],[0,"8"],[7,"8"],[12,"8"]]) },
    { instrumento: "taiko", volume: 84, notas: baixo(all, [[0,"4."],[0,"8"],[null,"4"],[0,"8"],[0,"8"]]) },
    { bateria: x("bumbo+chimbal:8 bumbo:8 caixa+chimbal:8 bumbo:8 bumbo+chimbal:8 bumbo:8 caixa+chimbal:8 bumbo:8", 7) + " bumbo:8 caixa:16 caixa:16 tom_agudo:8 tom_agudo:8 tom_medio:8 tom_medio:8 tom_grave:8 prato:8", volume: 84 } ] };
}
T.vitoria = { bpm: 132, loop: false, cauda: 1.6, faixas: [
  { instrumento: "trompete", volume: 92, reverb: 0.4, notas: "G4:8t C5:8t E5:8t G5:4 E5:8 G5:8 C6:4 | C6:1" },
  { instrumento: "metais", volume: 80, notas: "C4+E4+G4:2 F4+A4+C5:4 G4+B4+D5:4 | C4+E4+G4+C5:1" },
  { instrumento: "timpano", volume: 90, notas: "C3:2 F2:4 G2:4 | C3:1" },
  { bateria: "caixa:16 caixa:16 caixa:16 caixa:16 caixa:4 caixa:8 caixa:8 caixa:4 | prato+bumbo:1", volume: 80 } ] };

const nomes = Object.keys(T);
await Promise.all(nomes.map(async (n) => {
  const t = T[n]; const p = path.join(AQUI, "partituras", n + ".json");
  fs.writeFileSync(p, JSON.stringify({ titulo: n, tempos_por_compasso: 4, repetir: 1, loop: true, ...t }, null, 1));
  const r = await run("node", [path.join(process.env.FERRAMENTAS_SOM || path.join(casa(), "ferramentas-som"), "musica.mjs"), "--partitura", p, "--saida", path.join(SAIDA, "mus_" + n + ".wav"), "--midi", path.join(AQUI, "partituras", n + ".mid"), "--volume", "0.8"]);
  console.log((r.stdout + r.stderr).split("\n").slice(0, 2).join(" "));
}));
