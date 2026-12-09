// IO.ler — lê um arquivo e devolve os bytes como List<&2, U32>.
//
// O Base do Bend 2 não tem leitura de arquivo; efeitos são C. Este é o menor
// possível: `io_cstr` pega o caminho, `io_list` monta a lista de bytes.
//
// LIMITAÇÃO CONHECIDA: isto devolve uma LISTA, não um `Array<U32>`. O BLAKE3
// consome `Array`, então a conversão continua. Ir de arquivo direto para
// `Array` (sem cópia) exige `term_blk`/mmap — é o que o turboblake faz em
// `effs/load.c` (~900 linhas) e é trabalho de outro porte.

Term io_ler_run(Env e, Term* f, IoWork* w) {
  uint64_t n = 0;
  char* path = io_cstr(e, f[0], &n);
  FILE* fp = fopen(path, "rb");
  free(path);
  if (fp == NULL) {
    return io_fail(e, ENOENT, NULL);
  }
  fseek(fp, 0, SEEK_END);
  long sz = ftell(fp);
  fseek(fp, 0, SEEK_SET);
  size_t cap = sz > 0 ? (size_t)sz : 1;
  char* buf = (char*)malloc(cap);
  if (buf == NULL) {
    fclose(fp);
    return io_fail(e, ENOMEM, NULL);
  }
  size_t got = fread(buf, 1, cap, fp);
  fclose(fp);
  Term xs = io_list(e, buf, got);
  free(buf);
  return io_done(e, xs);
}

static void __attribute__((constructor)) io_ler_use(void) {
  io_eff(CID(ler), io_ler_run);
}
