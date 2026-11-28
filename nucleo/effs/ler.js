// Arquivo.ler — o lado JS do efeito de leitura.
// O Bend exige os dois lados (.c e .js) de todo def estrangeiro.

function io_ler(path) {
  const fs = require("fs");
  const texto = str_out(path);
  try {
    const buf = fs.readFileSync(texto);
    const out = [];
    for (let i = 0; i < buf.length; i += 1) out.push(buf[i]);
    return io_done(out);
  } catch (e) {
    return io_fail(2);
  }
}

io_eff(CID(Arquivo.ler), io_ler);
