# Sonoteca

Backend de uma biblioteca de músicas pessoal, escrito três vezes: em [Blood](https://blood-lang.org),
em Rust com axum + sqlx e em Rust com axum + tokio-postgres. As três têm as mesmas rotas, as mesmas consultas e o mesmo
PostgreSQL 19, para comparar o desempenho das linguagens num serviço de verdade.

```console
$ curl -s localhost:8197/tracks/1
{"id":1,"number":1,"title":"Chuva c4ca4238a0b923820dcc509a6f75849b","artist":"Artista 1","album":"Álbum 1","duration_ms":127919,"codec":"opus","play_count":0}
```

## Para que serve

- Guardar a biblioteca, a contagem de execuções e o histórico do player de música que vem depois.
- Responder se os números que circulam sobre o Blood aparecem num backend com banco.

## O que resolve

Comparação de linguagem costuma medir programas diferentes. Aqui um teste de contrato exige respostas
idênticas das três versões antes de qualquer medida.

## Por que Sonoteca

Sonoteca é uma [coleção de sons](https://dicionario.priberam.org/sonoteca). O nome diz o que o app guarda: as suas músicas.

## Rotas

| Rota | O que faz |
|---|---|
| `GET /healthz` | Responde `ok`, sem banco |
| `GET /tracks/{id}` | Uma faixa |
| `GET /artists/{id}/tracks` | Até 200 faixas do artista |
| `GET /search?q=` | Até 50 faixas com o texto no título |
| `GET /history` | Últimas 50 execuções |
| `POST /tracks/{id}/plays` | Registra uma execução |
| `POST /tracks` | Cria ou atualiza uma faixa pelo caminho do arquivo |

## Rodar

Precisa de Docker e da imagem `blood-lab:0.0.21`, montada pelo `Dockerfile` do
[blood-lab](https://github.com/lucaswilliameufrasio/blood-lab).

```sh
./b blood pkg fetch
./build.sh
bench/contract.sh        # as três versões respondem igual?
bench/run.sh 5 5         # espera a máquina sossegar antes de cada medida
node bench/report.mjs > bench/RESULTADO.md
bench/chaos.sh 240       # banco caindo, clientes parados, desligamento, carga longa
```

## Importar músicas

Com o backend no ar e o `ffprobe` instalado:

```console
$ SONOTECA_URL=http://127.0.0.1:8080 out/importer ~/Músicas
sem áudio legível: /home/voce/Músicas/quebrada.mp3
4 faixas na biblioteca, 1 com problema
```

- Rodar de novo atualiza as faixas pelo caminho do arquivo, sem repetir.
- Sem etiqueta, o título é o nome do arquivo e o álbum é o nome da pasta.
- Arquivo apagado do disco continua na biblioteca por enquanto.
- Em coletânea, vale o artista do álbum; o artista de cada faixa ainda não é guardado.

## Medição

Tabelas completas em [bench/RESULTADO.md](bench/RESULTADO.md); testes de falha em
[bench/FALHAS.txt](bench/FALHAS.txt).

O Blood passou o axum + sqlx em todas as rotas com 4 núcleos e 64 conexões. Trocando o sqlx pelo
tokio-postgres, o Rust empatou em quatro rotas, ganhou em "uma faixa" e gastou menos processador nas
rotas com banco. Nelas, a vantagem inicial do Blood vinha do sqlx. Sem banco, o Blood seguiu cerca de 30%
à frente.

- Aplicação em 4 núcleos físicos, banco e gerador de carga em outros. 16 conexões com o banco.
- Blood com 4 reatores e 4 trabalhadores em cada, a melhor de 6 configurações testadas. Rust com o
  padrão do tokio; 16 conexões foi melhor que 8 e, no geral, que 32.
- Os dois compilados para `x86-64-v3`, com LTO no Rust.
- O PostgreSQL grava em memória, então as escritas não medem disco.
- Em um núcleo, o Blood usou 1 reator e 16 trabalhadores, sem ajuste próprio para esse caso.
- É uma máquina só, sem TLS nem rede real, com outros programas abertos.

## Limites

- Sem autenticação: use só no próprio computador.
- O Blood é pre-alpha, e a criptografia dele não foi auditada.
- No Blood, `req.param` não decodifica `%XX`. Por isso a busca vai em `?q=`.
