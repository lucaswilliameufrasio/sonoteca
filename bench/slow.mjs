// Abre muitas conexões, manda meio cabeçalho e fica parado. Uso: node slow.mjs PORTA SEGUNDOS
import net from "node:net";
let open = 0, dropped = 0;
const socks = Array.from({ length: 2000 }, () => {
  const c = net.connect(Number(process.argv[2]), "127.0.0.1", () => { open++; c.write("GET /tracks/1 HT"); });
  c.on("error", () => {}); c.on("close", () => dropped++); return c;
});
setTimeout(() => { console.log(`  abertas ${open}, fechadas pelo servidor ${dropped}`); for (const c of socks) c.destroy(); }, Number(process.argv[3]) * 1000);
