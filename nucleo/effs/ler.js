// Arquivo.ler — o lado JS do efeito de leitura.
// `io_list` monta a lista de bytes, como no IO.args_bytes do Base.

function io_ler(path) {
  const fs = require("fs");
  const texto = str_out(path);
  try {
    const buf = fs.readFileSync(texto);
    return io_done(io_list(buf, buf.length));
  } catch (e) {
    return io_fail(2);
  }
}

io_eff(CID(ler), io_ler);
