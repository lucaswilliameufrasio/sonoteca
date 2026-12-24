// Resume results/runs.jsonl em Markdown. Uso: node bench/report.mjs > bench/RESULTADO.md
import { readFileSync } from "node:fs";
const rows = readFileSync(new URL("../results/runs.jsonl", import.meta.url), "utf8").trim().split("\n").map((l) => JSON.parse(l));
const KINDS = { blood: "Blood", rust: "Rust + sqlx", raw: "Rust + tokio-postgres" };
const ROUTES = { health: "Sem banco", track: "Uma faixa", artist: "60 faixas do artista", history: "Últimas 50 execuções", play: "Registrar execução", save: "Salvar faixa" };
const MODES = { closed: "Carga máxima, 4 núcleos, 64 conexões", core1: "Um núcleo só, 64 conexões", c1: "1 conexão", c16: "16 conexões", c256: "256 conexões", c1000: "1.000 conexões", fixed: "Ritmo fixo (30.000 req/s em uma faixa, 8.000 em registrar execução)" };
const mid = (xs) => { const s = [...xs].sort((a, b) => a - b), m = s.length >> 1; return s.length % 2 ? s[m] : (s[m - 1] + s[m]) / 2; };
const n = (x, d = 0) => x.toLocaleString("pt-BR", { minimumFractionDigits: d, maximumFractionDigits: d });
const line = (...c) => console.log(`| ${c.join(" | ")} |`);
const head = (...c) => { line(...c); line(...c.map(() => "---")); };
const bad = rows.reduce((a, r) => a + (r.bad ?? 0) + (r.errors ?? 0), 0);
const rounds = new Set(rows.map((r) => r.round)).size;
console.log(`# Medição (gerada por \`node bench/report.mjs\`)\n\nMediana de ${rounds} rodadas; entre parênteses, da menor à maior. Respostas com erro: ${bad}. Condições e limites no README.`);
for (const [mode, title] of Object.entries(MODES)) {
  console.log(`\n## ${title}\n`);
  head("Rota", "Versão", "req/s", "p50 ms", "p99 ms", "CPU µs/req", "Núcleos usados");
  for (const [s, route] of Object.entries(ROUTES)) for (const [k, name] of Object.entries(KINDS)) {
    const got = rows.filter((r) => r.kind === k && r.mode === mode && r.scenario === s);
    if (!got.length) continue;
    const of = (f) => got.map((r) => r[f]);
    line(route, name, `${n(mid(of("rps")))} (${n(Math.min(...of("rps")))} a ${n(Math.max(...of("rps")))})`, n(mid(of("p50")), 2), n(mid(of("p99")), 2), n(mid(of("app_us")), 1), n(mid(of("app_cpus")), 1));
  }
}
console.log("\n## Memória própria do processo\n");
head("Versão", "Parado", "Depois da carga, com 1.000 conexões");
for (const [k, name] of Object.entries(KINDS)) { const m = rows.filter((r) => r.kind === k && r.memory_idle); line(name, ...["memory_idle", "memory_after"].map((f) => `${n(mid(m.map((r) => r[f])) / 1048576, 1)} MB`)); }
const o = rows.filter((r) => r.others !== undefined).map((r) => r.others);
console.log(`\nOutros programas ocupavam ${n(mid(o), 1)} núcleos na mediana e ${n(Math.max(...o), 1)} no máximo antes de cada medida.`);
