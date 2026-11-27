import Base
import ../nucleo/juiz.bend as J
import ../nucleo/deposito.bend as Dep
import ../nucleo/blake3.bend as B

# ===========================================================================
# testes/corpus-juiz.bend — GERADO. O juiz sobre o corpus REAL, com veredito.
#
# 14 bolhas do corpus, julgadas com os SEIS portões. O que se espera de cada
# uma, e por quê:
#   - Ok ................ bolhas válidas (licença resolve, conteúdo bate)
#   - conteudo-ausente .. dependem do objeto de 64 KiB (mídia), que fica fora
#                         do depósito por ser binário e grande, OU citam um
#                         endereço forjado (ffff…) — a recusa é CORRETA
#   - prazo-invalido .... a declaração com prazo 2026-13-45, quebrada de propósito
#   - reuniao-quebrada .. a obra cuja letra não é a união das partes, idem
# ===========================================================================

def veredito(b: Bool) -> String:
  match b:
    case True{}:
      "ok   "
    case False{}:
      "FALHA"

def nomeMotivo(m: J.Motivo) -> String:
  match m:
    case J.Forma{}: "forma"
    case J.EspecieDesconhecida{}: "especie"
    case J.ConteudoAusente{}: "conteudo-ausente"
    case J.ConteudoForjado{}: "conteudo-forjado"
    case J.TamanhoDivergente{}: "tamanho-divergente"
    case J.ReuniaoQuebrada{}: "reuniao-quebrada"
    case J.PrazoInvalido{}: "prazo-invalido"
    case J.LicencaAusente{}: "licenca-ausente"
    case J.LicencaNaoResolve{}: "licenca-nao-resolve"
    case J.LicencaNaoECatalogo{}: "licenca-nao-e-catalogo"

def mostraV(v: J.Veredito) -> String:
  match v:
    case J.Ok{}: "Ok"
    case J.Erro{m}: nomeMotivo(m)

def DEP() -> List<&2, Dep.Item>:
  [ Dep.I{"blake3:0417133843d136b177e8b5a189c8fb8baef3de66a34a9d85817be2c1dc0556a5", "midia", B.bytesDe("tipo: midia
conteudo: blake3:f16c9f867cc5384c7329aa4481eba6518c50ab21bf8a615e26bad55e57569b2c
mime: video/mp4
tamanho: 65536
licenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8
")},
    Dep.I{"blake3:07533542dda7c1c2ca760f5c1d9cc1f39dc53756ef7d4b7e3420e4aa7bd3f817", "declaracao", B.bytesDe("tipo: declaracao
ramo: quebrada
prazo: 2026-13-45
texto: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491
licenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8
")},
    Dep.I{"blake3:0d7d0765739e551d576333baabe657a57656dcd308312833198aca7e2028d111", "secao", B.bytesDe("tipo: secao
numero: 2
papel: verso
texto: blake3:a3dc50b258f4a112d4a375161cb0fbd97e1d771d563a11f4e152ec65b9559d6e
licenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8
")},
    Dep.I{"blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8", "licenca", B.bytesDe("tipo: licenca
catalogo: CC
nome: CC0-1.0
sigilo: publico
")},
    Dep.I{"blake3:4513214b1c9cf4109d919cf9ccdf9e15dc7dbcd071a380211e777e604dbc37c2", "secao", B.bytesDe("tipo: secao
numero: 3
papel: verso
texto: blake3:fd71646fe903f17e682776a994f1cffcc73c05f24e4bee4ea02ea9ab21c3cd2d
licenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8
")},
    Dep.I{"blake3:5200e76d2741f15bb447cac730fc2f8ccbbcb36da283807b0796833fb6638870", "declaracao", B.bytesDe("tipo: declaracao
ramo: exemplo
prazo: 2027-03-15
texto: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491
licenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8
")},
    Dep.I{"blake3:5d2082f476c0673da581460a531590c77e9044312926aa3f811098b579270fe9", "texto", B.bytesDe("Primeira parte: o todo e a reuniao das partes.
")},
    Dep.I{"blake3:67f20627259b19c56b2169da702c9bf6b3cd4823e15166a0f6c4f4fd42415bc2", "midia", B.bytesDe("tipo: midia
conteudo: blake3:f16c9f867cc5384c7329aa4481eba6518c50ab21bf8a615e26bad55e57569b2c
mime: video/mp4
tamanho: 1
licenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8
")},
    Dep.I{"blake3:6b4b8735c57428cda66f408dac9d799a3fe06c26559aeb1f916e8d6e660a6629", "texto", B.bytesDe("conteudo do primeiro arquivo
")},
    Dep.I{"blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491", "texto", B.bytesDe("O texto do objeto de exemplo.
")},
    Dep.I{"blake3:87bbc4b07eab74875e5c0382d0c79c0cb2927748d36364188cd676bd1d9c49e4", "anotacao", B.bytesDe("tipo: anotacao
conteudo: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491
licenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8
")},
    Dep.I{"blake3:9886cb2c9a15498cfbc2645af4db40d007e94d961a9f29f50ba7bee75d946413", "anotacao", B.bytesDe("tipo: anotacao
conteudo: blake3:ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
licenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8
")},
    Dep.I{"blake3:989ad5738929d9a2afe8d6c43957cecc53c6743f79824ace6db97bd8d41e7c9a", "texto", B.bytesDe("conteudo do segundo arquivo
")},
    Dep.I{"blake3:9bffc2f1ca4bf4845ec4e986488ff303506f2e4142a5bf72b1fde97716bad4f8", "texto", B.bytesDe("Primeira parte: o todo e a reuniao das partes.
Segunda parte: a ordem e declarada pela bolha.
Terceira parte: reunir pela metade nao e reunir.
")},
    Dep.I{"blake3:9c821d9c7f9e5037bc04fa418b5537551327340d94d6a453e3c1ed665a7a3571", "secao", B.bytesDe("tipo: secao
numero: 1
papel: verso
texto: blake3:5d2082f476c0673da581460a531590c77e9044312926aa3f811098b579270fe9
licenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8
")},
    Dep.I{"blake3:9ea594599601f4b174b55abb0754ce2cd3d285c65b66205a9e1b829ddb54ca36", "pacote", B.bytesDe("tipo: pacote
nome: meu-projeto
partes: blake3:6b4b8735c57428cda66f408dac9d799a3fe06c26559aeb1f916e8d6e660a6629,blake3:989ad5738929d9a2afe8d6c43957cecc53c6743f79824ace6db97bd8d41e7c9a
empacotado: nao
licenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8
")},
    Dep.I{"blake3:a3dc50b258f4a112d4a375161cb0fbd97e1d771d563a11f4e152ec65b9559d6e", "texto", B.bytesDe("Segunda parte: a ordem e declarada pela bolha.
")},
    Dep.I{"blake3:aaf4610dccdefaf28423491b66b7ab1f3246c5122ed200b32c35037f33a2ee34", "obra", B.bytesDe("tipo: obra
titulo: Cancao de exemplo
autor: Exemplo
letra: blake3:9bffc2f1ca4bf4845ec4e986488ff303506f2e4142a5bf72b1fde97716bad4f8
partes: blake3:9c821d9c7f9e5037bc04fa418b5537551327340d94d6a453e3c1ed665a7a3571,blake3:0d7d0765739e551d576333baabe657a57656dcd308312833198aca7e2028d111,blake3:4513214b1c9cf4109d919cf9ccdf9e15dc7dbcd071a380211e777e604dbc37c2
licenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8
")},
    Dep.I{"blake3:d81a912dd89b5a81ee72a0d5526ebcb7e416116d7a17fc051469e65c54950e0c", "obra", B.bytesDe("tipo: obra
titulo: quebrada
autor: x
letra: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491
partes: blake3:9c821d9c7f9e5037bc04fa418b5537551327340d94d6a453e3c1ed665a7a3571,blake3:0d7d0765739e551d576333baabe657a57656dcd308312833198aca7e2028d111,blake3:4513214b1c9cf4109d919cf9ccdf9e15dc7dbcd071a380211e777e604dbc37c2
licenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8
")},
    Dep.I{"blake3:da6b48854dba9c3948c0ff2c0dda45876c3f66869871cf9f459842caccccb5e2", "agente", B.bytesDe("tipo: agente
nome: agente-exemplo
papel: le o acervo e responde
contexto: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491
licenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8
")},
    Dep.I{"blake3:fd71646fe903f17e682776a994f1cffcc73c05f24e4bee4ea02ea9ab21c3cd2d", "texto", B.bytesDe("Terceira parte: reunir pela metade nao e reunir.
")} ]

def confere(nome: String, +v: J.Veredito, esperado: String) -> IO(Unit):
  do IO<Unit>:
    IO.print(veredito(String.eq(mostraV(v), esperado)) ++ " " ++ nome ++ " = " ++ mostraV(v))

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("— juiz sobre o corpus real (14 bolhas) —")
    confere("blake3:04171", J.conferir("tipo: midia\nconteudo: blake3:f16c9f867cc5384c7329aa4481eba6518c50ab21bf8a615e26bad55e57569b2c\nmime: video/mp4\ntamanho: 65536\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n", DEP()), "conteudo-ausente")
    confere("blake3:07533", J.conferir("tipo: declaracao\nramo: quebrada\nprazo: 2026-13-45\ntexto: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n", DEP()), "prazo-invalido")
    confere("blake3:0d7d0", J.conferir("tipo: secao\nnumero: 2\npapel: verso\ntexto: blake3:a3dc50b258f4a112d4a375161cb0fbd97e1d771d563a11f4e152ec65b9559d6e\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n", DEP()), "Ok")
    confere("blake3:2b046", J.conferir("tipo: licenca\ncatalogo: CC\nnome: CC0-1.0\nsigilo: publico\n", DEP()), "Ok")
    confere("blake3:45132", J.conferir("tipo: secao\nnumero: 3\npapel: verso\ntexto: blake3:fd71646fe903f17e682776a994f1cffcc73c05f24e4bee4ea02ea9ab21c3cd2d\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n", DEP()), "Ok")
    confere("blake3:5200e", J.conferir("tipo: declaracao\nramo: exemplo\nprazo: 2027-03-15\ntexto: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n", DEP()), "Ok")
    confere("blake3:67f20", J.conferir("tipo: midia\nconteudo: blake3:f16c9f867cc5384c7329aa4481eba6518c50ab21bf8a615e26bad55e57569b2c\nmime: video/mp4\ntamanho: 1\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n", DEP()), "conteudo-ausente")
    confere("blake3:87bbc", J.conferir("tipo: anotacao\nconteudo: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n", DEP()), "Ok")
    confere("blake3:9886c", J.conferir("tipo: anotacao\nconteudo: blake3:ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n", DEP()), "conteudo-ausente")
    confere("blake3:9c821", J.conferir("tipo: secao\nnumero: 1\npapel: verso\ntexto: blake3:5d2082f476c0673da581460a531590c77e9044312926aa3f811098b579270fe9\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n", DEP()), "Ok")
    confere("blake3:9ea59", J.conferir("tipo: pacote\nnome: meu-projeto\npartes: blake3:6b4b8735c57428cda66f408dac9d799a3fe06c26559aeb1f916e8d6e660a6629,blake3:989ad5738929d9a2afe8d6c43957cecc53c6743f79824ace6db97bd8d41e7c9a\nempacotado: nao\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n", DEP()), "Ok")
    confere("blake3:aaf46", J.conferir("tipo: obra\ntitulo: Cancao de exemplo\nautor: Exemplo\nletra: blake3:9bffc2f1ca4bf4845ec4e986488ff303506f2e4142a5bf72b1fde97716bad4f8\npartes: blake3:9c821d9c7f9e5037bc04fa418b5537551327340d94d6a453e3c1ed665a7a3571,blake3:0d7d0765739e551d576333baabe657a57656dcd308312833198aca7e2028d111,blake3:4513214b1c9cf4109d919cf9ccdf9e15dc7dbcd071a380211e777e604dbc37c2\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n", DEP()), "Ok")
    confere("blake3:d81a9", J.conferir("tipo: obra\ntitulo: quebrada\nautor: x\nletra: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491\npartes: blake3:9c821d9c7f9e5037bc04fa418b5537551327340d94d6a453e3c1ed665a7a3571,blake3:0d7d0765739e551d576333baabe657a57656dcd308312833198aca7e2028d111,blake3:4513214b1c9cf4109d919cf9ccdf9e15dc7dbcd071a380211e777e604dbc37c2\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n", DEP()), "reuniao-quebrada")
    confere("blake3:da6b4", J.conferir("tipo: agente\nnome: agente-exemplo\npapel: le o acervo e responde\ncontexto: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n", DEP()), "Ok")
    # endereço FORJADO (ffff…): o objeto não existe, e o juiz diz isso
