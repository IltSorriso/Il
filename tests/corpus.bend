import Base
import ../nucleo/arquivo.bend as Arquivo
import ../nucleo/blake3.bend as B

# ===========================================================================
# testes/corpus.bend — LÊ os objetos do disco e recalcula o endereço.
#
# Nenhum literal de conteúdo: cada objeto é aberto, os bytes vão para o
# BLAKE3, e o digest é comparado com o NOME do arquivo — que foi calculado por
# outra implementação, antes deste projeto existir.
#
# São 22 objetos, incluindo a mídia de 64 KiB (binária). O teste é
# fim-a-fim: disco → bytes → hash → endereço.
# ===========================================================================

def veredito(b: Bool) -> String:
  match b:
    case True{}:
      "ok   "
    case False{}:
      "FALHA"

def confere(+nome: String) -> IO(Unit):
  do IO<Unit>:
    +bs : List<&2, U32> <- IO.try(List<&2, U32>, Arquivo.ler("corpus/" ++ nome))
    IO.print(veredito(String.eq(B.enderecoDeBytes(bs), nome)) ++ " " ++ nome
             ++ "  (" ++ Nat.show(B.tamU(bs)) ++ " bytes)")

def cada(xs: List<String>) -> IO(Unit):
  match xs:
    case Nil{}:
      IO.pure(Unit, Unit{})
    case Con{h, t}:
      do IO<Unit>:
        confere(h)
        cada(t)

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("— corpus: 22 objetos lidos do disco —")
    cada([ "blake3:0417133843d136b177e8b5a189c8fb8baef3de66a34a9d85817be2c1dc0556a5",
    "blake3:07533542dda7c1c2ca760f5c1d9cc1f39dc53756ef7d4b7e3420e4aa7bd3f817",
    "blake3:0d7d0765739e551d576333baabe657a57656dcd308312833198aca7e2028d111",
    "blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8",
    "blake3:4513214b1c9cf4109d919cf9ccdf9e15dc7dbcd071a380211e777e604dbc37c2",
    "blake3:5200e76d2741f15bb447cac730fc2f8ccbbcb36da283807b0796833fb6638870",
    "blake3:5d2082f476c0673da581460a531590c77e9044312926aa3f811098b579270fe9",
    "blake3:67f20627259b19c56b2169da702c9bf6b3cd4823e15166a0f6c4f4fd42415bc2",
    "blake3:6b4b8735c57428cda66f408dac9d799a3fe06c26559aeb1f916e8d6e660a6629",
    "blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491",
    "blake3:87bbc4b07eab74875e5c0382d0c79c0cb2927748d36364188cd676bd1d9c49e4",
    "blake3:9886cb2c9a15498cfbc2645af4db40d007e94d961a9f29f50ba7bee75d946413",
    "blake3:989ad5738929d9a2afe8d6c43957cecc53c6743f79824ace6db97bd8d41e7c9a",
    "blake3:9bffc2f1ca4bf4845ec4e986488ff303506f2e4142a5bf72b1fde97716bad4f8",
    "blake3:9c821d9c7f9e5037bc04fa418b5537551327340d94d6a453e3c1ed665a7a3571",
    "blake3:9ea594599601f4b174b55abb0754ce2cd3d285c65b66205a9e1b829ddb54ca36",
    "blake3:a3dc50b258f4a112d4a375161cb0fbd97e1d771d563a11f4e152ec65b9559d6e",
    "blake3:aaf4610dccdefaf28423491b66b7ab1f3246c5122ed200b32c35037f33a2ee34",
    "blake3:d81a912dd89b5a81ee72a0d5526ebcb7e416116d7a17fc051469e65c54950e0c",
    "blake3:da6b48854dba9c3948c0ff2c0dda45876c3f66869871cf9f459842caccccb5e2",
    "blake3:f16c9f867cc5384c7329aa4481eba6518c50ab21bf8a615e26bad55e57569b2c",
    "blake3:fd71646fe903f17e682776a994f1cffcc73c05f24e4bee4ea02ea9ab21c3cd2d" ])
