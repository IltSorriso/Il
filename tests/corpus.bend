import Base
import ../nucleo/blake3.bend as B

# ===========================================================================
# testes/corpus.bend — GERADO. Não edite à mão.
#
# Cada objeto de `corpus/` (texto, até 1024 bytes) tem o endereço recalculado
# pelo BLAKE3 em Bend e comparado com o NOME do arquivo — que é o endereço
# calculado por outra implementação, antes deste projeto existir.
#
# 21 objetos. A mídia de 64 KiB fica de fora: exige a árvore.
# ===========================================================================

def veredito(b: Bool) -> String:
  match b:
    case True{}:
      "ok   "
    case False{}:
      "FALHA"

def confere(nome: String, +obtido: String, esperado: String) -> IO(Unit):
  do IO<Unit>:
    IO.print(veredito(String.eq(obtido, esperado)) ++ " " ++ nome)

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("— corpus: 21 endereços recalculados —")
    confere("obj 00", B.enderecoDe("tipo: midia\nconteudo: blake3:f16c9f867cc5384c7329aa4481eba6518c50ab21bf8a615e26bad55e57569b2c\nmime: video/mp4\ntamanho: 65536\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n"),
      "blake3:0417133843d136b177e8b5a189c8fb8baef3de66a34a9d85817be2c1dc0556a5")
    confere("obj 01", B.enderecoDe("tipo: declaracao\nramo: quebrada\nprazo: 2026-13-45\ntexto: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n"),
      "blake3:07533542dda7c1c2ca760f5c1d9cc1f39dc53756ef7d4b7e3420e4aa7bd3f817")
    confere("obj 02", B.enderecoDe("tipo: secao\nnumero: 2\npapel: verso\ntexto: blake3:a3dc50b258f4a112d4a375161cb0fbd97e1d771d563a11f4e152ec65b9559d6e\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n"),
      "blake3:0d7d0765739e551d576333baabe657a57656dcd308312833198aca7e2028d111")
    confere("obj 03", B.enderecoDe("tipo: licenca\ncatalogo: CC\nnome: CC0-1.0\nsigilo: publico\n"),
      "blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8")
    confere("obj 04", B.enderecoDe("tipo: secao\nnumero: 3\npapel: verso\ntexto: blake3:fd71646fe903f17e682776a994f1cffcc73c05f24e4bee4ea02ea9ab21c3cd2d\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n"),
      "blake3:4513214b1c9cf4109d919cf9ccdf9e15dc7dbcd071a380211e777e604dbc37c2")
    confere("obj 05", B.enderecoDe("tipo: declaracao\nramo: exemplo\nprazo: 2027-03-15\ntexto: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n"),
      "blake3:5200e76d2741f15bb447cac730fc2f8ccbbcb36da283807b0796833fb6638870")
    confere("obj 06", B.enderecoDe("Primeira parte: o todo e a reuniao das partes.\n"),
      "blake3:5d2082f476c0673da581460a531590c77e9044312926aa3f811098b579270fe9")
    confere("obj 07", B.enderecoDe("tipo: midia\nconteudo: blake3:f16c9f867cc5384c7329aa4481eba6518c50ab21bf8a615e26bad55e57569b2c\nmime: video/mp4\ntamanho: 1\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n"),
      "blake3:67f20627259b19c56b2169da702c9bf6b3cd4823e15166a0f6c4f4fd42415bc2")
    confere("obj 08", B.enderecoDe("conteudo do primeiro arquivo\n"),
      "blake3:6b4b8735c57428cda66f408dac9d799a3fe06c26559aeb1f916e8d6e660a6629")
    confere("obj 09", B.enderecoDe("O texto do objeto de exemplo.\n"),
      "blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491")
    confere("obj 10", B.enderecoDe("tipo: anotacao\nconteudo: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n"),
      "blake3:87bbc4b07eab74875e5c0382d0c79c0cb2927748d36364188cd676bd1d9c49e4")
    confere("obj 11", B.enderecoDe("tipo: anotacao\nconteudo: blake3:ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n"),
      "blake3:9886cb2c9a15498cfbc2645af4db40d007e94d961a9f29f50ba7bee75d946413")
    confere("obj 12", B.enderecoDe("conteudo do segundo arquivo\n"),
      "blake3:989ad5738929d9a2afe8d6c43957cecc53c6743f79824ace6db97bd8d41e7c9a")
    confere("obj 13", B.enderecoDe("Primeira parte: o todo e a reuniao das partes.\nSegunda parte: a ordem e declarada pela bolha.\nTerceira parte: reunir pela metade nao e reunir.\n"),
      "blake3:9bffc2f1ca4bf4845ec4e986488ff303506f2e4142a5bf72b1fde97716bad4f8")
    confere("obj 14", B.enderecoDe("tipo: secao\nnumero: 1\npapel: verso\ntexto: blake3:5d2082f476c0673da581460a531590c77e9044312926aa3f811098b579270fe9\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n"),
      "blake3:9c821d9c7f9e5037bc04fa418b5537551327340d94d6a453e3c1ed665a7a3571")
    confere("obj 15", B.enderecoDe("tipo: pacote\nnome: meu-projeto\npartes: blake3:6b4b8735c57428cda66f408dac9d799a3fe06c26559aeb1f916e8d6e660a6629,blake3:989ad5738929d9a2afe8d6c43957cecc53c6743f79824ace6db97bd8d41e7c9a\nempacotado: nao\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n"),
      "blake3:9ea594599601f4b174b55abb0754ce2cd3d285c65b66205a9e1b829ddb54ca36")
    confere("obj 16", B.enderecoDe("Segunda parte: a ordem e declarada pela bolha.\n"),
      "blake3:a3dc50b258f4a112d4a375161cb0fbd97e1d771d563a11f4e152ec65b9559d6e")
    confere("obj 17", B.enderecoDe("tipo: obra\ntitulo: Cancao de exemplo\nautor: Exemplo\nletra: blake3:9bffc2f1ca4bf4845ec4e986488ff303506f2e4142a5bf72b1fde97716bad4f8\npartes: blake3:9c821d9c7f9e5037bc04fa418b5537551327340d94d6a453e3c1ed665a7a3571,blake3:0d7d0765739e551d576333baabe657a57656dcd308312833198aca7e2028d111,blake3:4513214b1c9cf4109d919cf9ccdf9e15dc7dbcd071a380211e777e604dbc37c2\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n"),
      "blake3:aaf4610dccdefaf28423491b66b7ab1f3246c5122ed200b32c35037f33a2ee34")
    confere("obj 18", B.enderecoDe("tipo: obra\ntitulo: quebrada\nautor: x\nletra: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491\npartes: blake3:9c821d9c7f9e5037bc04fa418b5537551327340d94d6a453e3c1ed665a7a3571,blake3:0d7d0765739e551d576333baabe657a57656dcd308312833198aca7e2028d111,blake3:4513214b1c9cf4109d919cf9ccdf9e15dc7dbcd071a380211e777e604dbc37c2\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n"),
      "blake3:d81a912dd89b5a81ee72a0d5526ebcb7e416116d7a17fc051469e65c54950e0c")
    confere("obj 19", B.enderecoDe("tipo: agente\nnome: agente-exemplo\npapel: le o acervo e responde\ncontexto: blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491\nlicenca: blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8\n"),
      "blake3:da6b48854dba9c3948c0ff2c0dda45876c3f66869871cf9f459842caccccb5e2")
    confere("obj 20", B.enderecoDe("Terceira parte: reunir pela metade nao e reunir.\n"),
      "blake3:fd71646fe903f17e682776a994f1cffcc73c05f24e4bee4ea02ea9ab21c3cd2d")
