import Base
import ../nucleo/arquivo.bend as Arquivo
import ../nucleo/juiz.bend as J
import ../nucleo/deposito.bend as D
import ../nucleo/texto.bend as T

# testes/corpus-juiz.bend — o juiz sobre o corpus, LIDO DO DISCO.
# O depósito é montado abrindo os 22 arquivos; cada bolha é julgada.

def veredito(b: Bool) -> String:
  match b:
    case True{}: "ok   "
    case False{}: "FALHA"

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
    case J.LicencaNaoECatalogo{}: "licenca-nao-catalogo"
    case J.EmpacotadoInvalido{}: "empacotado-invalido"
    case J.PacoteNaoResolve{}: "pacote-nao-resolve"

def mostraV(v: J.Veredito) -> String:
  match v:
    case J.Ok{}: "Ok"
    case J.Erro{m}: nomeMotivo(m)

def ouTexto(m: Maybe<List<&2, Char>>) -> String:
  match m:
    case None{}: "texto"
    case Some{+cs}: String.from_list(cs)

def casoTipo(b: Bool, +t: String) -> String:
  match b:
    case True{}: ouTexto(T.campo("tipo", T.linhas(t)))
    case False{}: "texto"

def decideTipo(+t: String) -> String:
  casoTipo(String.starts_with(t, "tipo: "), t)

# Só os primeiros bytes: converter 64 KiB para String estoura a pilha em
# `String.from_list`. O `tipo` está na primeira linha, então 64 bytes bastam.
def primeiros(n: Nat, bs: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n:
      Nil{}
    case 1n+p:
      match bs:
        case Nil{}:
          Nil{}
        case Con{h, t}:
          h <> primeiros(p, t)

def tipoDe(bs: List<&2, U32>) -> String:
  decideTipo(D.textoDe(primeiros(64n, bs)))

def esperadoDe(nome: String) -> String:
  match nome:
    # a mídia AGORA está no depósito (lida do disco): o conteúdo resolve
    case "blake3:0417133843d136b177e8b5a189c8fb8baef3de66a34a9d85817be2c1dc0556a5": "Ok"
    case "blake3:07533542dda7c1c2ca760f5c1d9cc1f39dc53756ef7d4b7e3420e4aa7bd3f817": "prazo-invalido"
    case "blake3:0d7d0765739e551d576333baabe657a57656dcd308312833198aca7e2028d111": "Ok"
    case "blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8": "Ok"
    case "blake3:4513214b1c9cf4109d919cf9ccdf9e15dc7dbcd071a380211e777e604dbc37c2": "Ok"
    case "blake3:5200e76d2741f15bb447cac730fc2f8ccbbcb36da283807b0796833fb6638870": "Ok"
    # idem: resolvido o conteúdo, o campo `tamanho` é conferido — e DIVERGE
    case "blake3:67f20627259b19c56b2169da702c9bf6b3cd4823e15166a0f6c4f4fd42415bc2": "tamanho-divergente"
    case "blake3:87bbc4b07eab74875e5c0382d0c79c0cb2927748d36364188cd676bd1d9c49e4": "Ok"
    case "blake3:9886cb2c9a15498cfbc2645af4db40d007e94d961a9f29f50ba7bee75d946413": "conteudo-ausente"
    case "blake3:9c821d9c7f9e5037bc04fa418b5537551327340d94d6a453e3c1ed665a7a3571": "Ok"
    case "blake3:9ea594599601f4b174b55abb0754ce2cd3d285c65b66205a9e1b829ddb54ca36": "Ok"
    case "blake3:aaf4610dccdefaf28423491b66b7ab1f3246c5122ed200b32c35037f33a2ee34": "Ok"
    case "blake3:d81a912dd89b5a81ee72a0d5526ebcb7e416116d7a17fc051469e65c54950e0c": "reuniao-quebrada"
    case "blake3:da6b48854dba9c3948c0ff2c0dda45876c3f66869871cf9f459842caccccb5e2": "Ok"
    case _: "?"

def confere(+nome: String, +obtido: String) -> IO(Unit):
  do IO<Unit>:
    IO.print(veredito(String.eq(obtido, esperadoDe(nome))) ++ " " ++ nome ++ " = " ++ obtido)

def julga(casos: List<String>, +itens: List<&2, D.Item>) -> IO(Unit):
  match casos:
    case Nil{}: IO.pure(Unit, Unit{})
    case Con{+nome, t}:
      do IO<Unit>:
        +bs : List<&2, U32> <- IO.try(List<&2, U32>, Arquivo.ler("corpus/" ++ nome))
        confere(nome, mostraV(J.conferir(D.textoDe(bs), itens)))
        julga(t, itens)

def carrega(nomes: List<String>, acc: List<&2, D.Item>) -> IO(List<&2, D.Item>):
  match nomes:
    case Nil{}: IO.pure(List<&2, D.Item>, acc)
    case Con{+h, t}:
      do IO<List<&2, D.Item>>:
        +bs : List<&2, U32> <- IO.try(List<&2, U32>, Arquivo.ler("corpus/" ++ h))
        carrega(t, D.I{h, tipoDe(bs), bs} <> acc)

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("— juiz sobre o corpus, lido do disco —")
    itens : List<&2, D.Item> <- carrega([ "blake3:0417133843d136b177e8b5a189c8fb8baef3de66a34a9d85817be2c1dc0556a5", "blake3:07533542dda7c1c2ca760f5c1d9cc1f39dc53756ef7d4b7e3420e4aa7bd3f817", "blake3:0d7d0765739e551d576333baabe657a57656dcd308312833198aca7e2028d111", "blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8", "blake3:4513214b1c9cf4109d919cf9ccdf9e15dc7dbcd071a380211e777e604dbc37c2", "blake3:5200e76d2741f15bb447cac730fc2f8ccbbcb36da283807b0796833fb6638870", "blake3:5d2082f476c0673da581460a531590c77e9044312926aa3f811098b579270fe9", "blake3:67f20627259b19c56b2169da702c9bf6b3cd4823e15166a0f6c4f4fd42415bc2", "blake3:6b4b8735c57428cda66f408dac9d799a3fe06c26559aeb1f916e8d6e660a6629", "blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491", "blake3:87bbc4b07eab74875e5c0382d0c79c0cb2927748d36364188cd676bd1d9c49e4", "blake3:9886cb2c9a15498cfbc2645af4db40d007e94d961a9f29f50ba7bee75d946413", "blake3:989ad5738929d9a2afe8d6c43957cecc53c6743f79824ace6db97bd8d41e7c9a", "blake3:9bffc2f1ca4bf4845ec4e986488ff303506f2e4142a5bf72b1fde97716bad4f8", "blake3:9c821d9c7f9e5037bc04fa418b5537551327340d94d6a453e3c1ed665a7a3571", "blake3:9ea594599601f4b174b55abb0754ce2cd3d285c65b66205a9e1b829ddb54ca36", "blake3:a3dc50b258f4a112d4a375161cb0fbd97e1d771d563a11f4e152ec65b9559d6e", "blake3:aaf4610dccdefaf28423491b66b7ab1f3246c5122ed200b32c35037f33a2ee34", "blake3:d81a912dd89b5a81ee72a0d5526ebcb7e416116d7a17fc051469e65c54950e0c", "blake3:da6b48854dba9c3948c0ff2c0dda45876c3f66869871cf9f459842caccccb5e2", "blake3:f16c9f867cc5384c7329aa4481eba6518c50ab21bf8a615e26bad55e57569b2c", "blake3:fd71646fe903f17e682776a994f1cffcc73c05f24e4bee4ea02ea9ab21c3cd2d" ], Nil{})
    julga([ "blake3:0417133843d136b177e8b5a189c8fb8baef3de66a34a9d85817be2c1dc0556a5", "blake3:07533542dda7c1c2ca760f5c1d9cc1f39dc53756ef7d4b7e3420e4aa7bd3f817", "blake3:0d7d0765739e551d576333baabe657a57656dcd308312833198aca7e2028d111", "blake3:2b046da5a7562bed50c81d3b8724fe9f794bdf0eac46bc20d9e0931e268f48a8", "blake3:4513214b1c9cf4109d919cf9ccdf9e15dc7dbcd071a380211e777e604dbc37c2", "blake3:5200e76d2741f15bb447cac730fc2f8ccbbcb36da283807b0796833fb6638870", "blake3:67f20627259b19c56b2169da702c9bf6b3cd4823e15166a0f6c4f4fd42415bc2", "blake3:87bbc4b07eab74875e5c0382d0c79c0cb2927748d36364188cd676bd1d9c49e4", "blake3:9886cb2c9a15498cfbc2645af4db40d007e94d961a9f29f50ba7bee75d946413", "blake3:9c821d9c7f9e5037bc04fa418b5537551327340d94d6a453e3c1ed665a7a3571", "blake3:9ea594599601f4b174b55abb0754ce2cd3d285c65b66205a9e1b829ddb54ca36", "blake3:aaf4610dccdefaf28423491b66b7ab1f3246c5122ed200b32c35037f33a2ee34", "blake3:d81a912dd89b5a81ee72a0d5526ebcb7e416116d7a17fc051469e65c54950e0c", "blake3:da6b48854dba9c3948c0ff2c0dda45876c3f66869871cf9f459842caccccb5e2" ], itens)
