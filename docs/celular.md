# API para o celular

Contrato entre o servidor da Sonoteca e o app de celular. O app só usa o que está aqui.

Estado em 2026-12-26: as rotas marcadas com **nova** ainda não existem no servidor. As outras já funcionam.

## Acesso

- Do próprio computador (`127.0.0.1`), o player continua sem senha.
- De fora, toda rota menos `GET /healthz` exige `Authorization: Bearer TOKEN`. Sem ele, ou com um token
  revogado, a resposta é 401 sem corpo.
- O servidor só atende fora do computador depois que o dono liga isso (**nova**).
- O pareamento é um QR mostrado no computador (**nova**), com um token próprio de cada celular:

  `sonoteca://parear?url=http%3A%2F%2F192.168.0.10%3A8180&token=TOKEN&nome=PC-da-sala`

- O token tem 43 caracteres (`A-Z a-z 0-9 - _`). O app também deve aceitar URL e token digitados.
- É HTTP sem TLS. Na rede de casa, quem espiona a rede vê o token; pela Tailscale, o caminho é cifrado.

## Rotas

IDs são inteiros positivos. `PUT`, `DELETE` e `POST` sem corpo indicado respondem 204, e 404 se o item não existe.

| Rota | O que faz |
|---|---|
| `GET /healthz` | 200 com `ok` |
| `GET /library` | Biblioteca inteira, no formato abaixo |
| `GET /tracks/{id}/audio` (**nova**) | O arquivo original. Aceita `Range` (206) e `HEAD`. 404 se o arquivo sumiu |
| `GET /tracks/{id}/lyrics` (**nova**) | `{"verses":[{"ms":12340,"text":"..."}]}`. `ms` é -1 quando a letra não tem tempo; lista vazia quando não há letra |
| `GET /albums/{id}/cover` | JPEG, até 2 MB. 404 sem capa |
| `POST /tracks/{id}/plays` | Conta uma ouvida: depois da metade da música ou de 4 minutos |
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
    "added_ms": 1798335091820, "last_played_ms": 0
  }],
  "playlists": [{ "id": 1, "name": "Domingo", "tracks": [7] }]
}
```

- Álbuns vêm por artista; faixas, por álbum e número. `year` e `number` 0 querem dizer desconhecido.
- `path` é só para o computador. O app não mostra nem usa.
- Mudanças feitas em outro aparelho aparecem quando o app busca a biblioteca de novo.
