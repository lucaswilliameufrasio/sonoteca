# API para o celular

Contrato entre o servidor da Sonoteca e o app de celular. O app só usa o que está aqui.

Estado em 2026-12-27: tudo aqui funciona no servidor e é conferido por `bench/phone.sh`.

## Acesso

- Do próprio computador (`127.0.0.1`), o player continua sem senha.
- De fora, toda rota menos `GET /healthz` exige `Authorization: Bearer TOKEN`. Sem ele, ou com um token
  revogado, a resposta é 401 sem corpo.
- Quem atende os celulares é um programa separado (`blood/phone`), na porta 8182. A API do player e o banco
  continuam só em `127.0.0.1`, nas portas 8180 e 8181. Com `SONOTECA_PORT`, a porta do celular é essa mais 2.
- A porta 8182 só abre quando existe celular pareado. Depois de aberta, fica assim até o servidor desligar:
  removido o último celular, ela segue respondendo 401. Se o servidor ligar sem nenhum celular pareado, a porta
  fica fechada, e para o celular removido isso é igual a um computador desligado.
- `sonoteca phone` cria um token próprio para cada celular e mostra o QR:

  `sonoteca://parear?url=http%3A%2F%2F192.168.0.10%3A8182&token=TOKEN&nome=PC-da-sala`

- `nome` é o do computador. `sonoteca phones remove NOME` revoga o token, que para de valer no pedido seguinte.
  Um envio já em andamento termina.
- O computador guarda só o SHA-256 do token, em `~/.local/share/sonoteca/celulares`.
- O token tem 43 caracteres (`A-Z a-z 0-9 - _`). O app também deve aceitar URL e token digitados.
- É HTTP sem TLS. Na rede de casa, quem espiona a rede vê o token; pela Tailscale, o caminho é cifrado.

## Rotas

IDs são inteiros positivos. Rota ou método fora da tabela responde 404. `PUT`, `DELETE` e `POST` sem corpo indicado respondem 204, e 404 se o item não existe.

| Rota | O que faz |
|---|---|
| `GET /healthz` | 200 com `ok` |
| `GET /library` | Biblioteca inteira, no formato abaixo |
| `GET /tracks/{id}/audio` | O arquivo original. Aceita `Range` (206) e `HEAD`. 404 se o arquivo sumiu |
| `GET /tracks/{id}/lyrics` | `{"verses":[{"ms":12340,"text":"..."}]}`. `ms` é -1 quando a letra não tem tempo; lista vazia quando não há letra |
| `GET /albums/{id}/cover` | JPEG, até 2 MB. 404 sem capa |
| `POST /tracks/{id}/plays` | Conta uma ouvida: depois da metade da música ou de 4 minutos. Corpo opcional, abaixo |
| `PUT` e `DELETE /tracks/{id}/like` | Curtir e descurtir |
| `POST /playlists` | Corpo `{"name":"Domingo","tracks":[1,2]}` |
| `PUT /playlists/{id}` | Mesmo corpo; troca nome e faixas de uma vez |
| `DELETE /playlists/{id}` | Apaga a lista, não as músicas |

`GET /library`:

```json
{
  "albums": [{ "id": 1, "title": "Maré de Janeiro", "artist": "Lia Farol", "year": 2024, "has_cover": true }],
  "tracks": [{
    "id": 7, "album_id": 1, "number": 4, "title": "Correnteza", "artist": "Lia Farol", "duration_ms": 321000,
    "codec": "flac", "path": "/caminho/no/pc.flac", "play_count": 31, "liked": false,
    "added_ms": 1798335091820, "last_played_ms": 0, "modified_ms": 1798335000000,
    "loudness_lufs": -8.4, "peak_dbtp": 0.3, "cutoff_hz": 16000
  }],
  "playlists": [{ "id": 1, "name": "Domingo", "tracks": [7] }]
}
```

- Álbuns vêm por artista; faixas, por álbum e número. `year` e `number` 0 querem dizer desconhecido.
- `artist` da faixa vem sempre preenchido: sem artista próprio no arquivo, é o do álbum.
- `path` e `modified_ms` são só para o computador. `modified_ms` é a data do arquivo na última leitura, com que o
  importador sabe se ele mudou. O app não mostra nem usa nenhum dos dois.
- `loudness_lufs`, `peak_dbtp` e `cutoff_hz` são as medidas de som, `null` enquanto a faixa não foi medida. O que fazer com
  elas está em [som.md](som.md).
- Mudanças feitas em outro aparelho aparecem quando o app busca a biblioteca de novo.

## Ouvidas

`POST /tracks/{id}/plays` sem corpo conta uma ouvida agora. Para poder reenviar, mande:

```json
{ "id": "0b9f3c52-6d1e-4c7a-9a55-3f0c8e1d2a77", "at": 1798335091820 }
```

- Os dois campos são obrigatórios. `id` é um UUID criado pelo celular para cada ouvida, com hífens; maiúsculas e
  minúsculas valem igual. `at` é quando tocou, em milissegundos desde 1970: inteiro maior que zero.
- Um `id` repetido não conta de novo e responde 204, mesmo com reenvios ao mesmo tempo, com outro `at`, em outra
  faixa ou depois de o servidor reiniciar.
- `at` vira a hora da ouvida. `last_played_ms` só avança: uma ouvida antiga conta, mas não o faz voltar. Hora no
  futuro vira a de agora.
- Corpo inválido responde 400, e a ouvida não conta. Faixa que não existe responde 404. Nos dois casos, reenviar
  não adianta. Em 401, 502, 500 ou sem resposta, guarde a ouvida e reenvie com o mesmo `id`.
- O servidor guarda os `id` com o histórico, sem prazo. Eles só saem quando a faixa sai da biblioteca.

## Áudio

- `Range` aceita um intervalo por pedido. Intervalo fora do arquivo responde 416, com `Content-Range: bytes */TAMANHO`.
- A resposta traz `ETag` e `Last-Modified`. Para continuar um download, mande o `ETag` em `If-Range`: se o arquivo
  mudou, vem inteiro, com 200, em vez de um pedaço da versão nova.
- Se a conexão cair antes de `Content-Length` bytes, o arquivo veio incompleto. Peça o resto com `Range`.

## Outras respostas

| Código | Quando |
|---|---|
| 400 | Corpo inválido |
| 411 e 413 | Corpo sem `Content-Length`, ou maior que 1 MB |
| 431 | Cabeçalho grande demais |
| 502 | O servidor da biblioteca não respondeu |

O servidor mantém até 96 conexões, 24 por endereço, e fecha as que passarem disso sem responder. Também fecha a
conexão que demora 10 segundos para mandar o cabeçalho, 30 para mandar o corpo, que fica 1 minuto sem novo pedido ou 5 minutos
sem receber o áudio que pediu. O app deve abrir outra e continuar.
