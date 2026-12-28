# Sonoteca

Player de música para a sua coleção de arquivos, no Linux e no Mac. Você adiciona pastas ou músicas de qualquer lugar e ele cuida de capas,
fila, listas, curtidas, letras e histórico, tudo no seu computador.

![Início, com atalhos, álbuns recentes e a fila ao lado](docs/screenshots/home.png)

| Álbum, com a cor tirada da capa | Tocando agora, com letra |
|---|---|
| ![Página de um álbum com a lista de faixas](docs/screenshots/album.png) | ![Tela cheia com capa grande e a letra acompanhando a música](docs/screenshots/now-playing.png) |

![Lista de todas as músicas no tema claro](docs/screenshots/songs.png)

Os prints são do app rodando, com discos inventados.

## Para que serve

- Ouvir FLAC, MP3, Opus, AAC e outros formatos que você já tem em arquivo.
- Achar qualquer música enquanto digita, sem ligar para acento.
- Montar listas, curtir e ver o que você mais ouviu ou nunca tocou.
- Ouvir tudo no mesmo volume, ajustar graves e agudos e descobrir quais arquivos têm som ruim.

## O que resolve

Quem guarda música em arquivo costuma escolher entre um player poderoso com cara de planilha e um
serviço de assinatura. A Sonoteca junta o visual de um app de streaming com os seus próprios arquivos:
sem conta, sem anúncio e sem depender da internet.

## Por que Sonoteca

Sonoteca é uma [coleção de sons](https://dicionario.priberam.org/sonoteca). O nome diz o que o app guarda: as suas músicas.

## Instalar

Para Linux (x86_64 e arm64) e Mac com Apple Silicon. Tudo o que toca e lê as músicas vem junto. Os arquivos ficam nas
[releases](https://github.com/lucaswilliameufrasio/sonoteca/releases/latest).

```sh
curl -fsSL https://github.com/lucaswilliameufrasio/sonoteca/releases/latest/download/sonoteca-installer.sh | sh
```

O instalador descobre o seu sistema, não pede senha e confere o arquivo baixado. Rodar de novo atualiza.

| Sistema | O que precisa ter |
|---|---|
| Linux x86_64 | glibc 2.38, processador com AVX2 e placa com Vulkan |
| Linux arm64 | glibc 2.38, processador ARMv8.2 com dotprod (Raspberry Pi 5 serve, o 4 não) e placa com Vulkan |
| Mac com Apple Silicon | macOS 15 ou mais novo |

O banco de dados também vai junto, liga quando o app abre e desliga quando ele fecha. Seus dados ficam em `~/.local/share/sonoteca`,
também no Mac.

### Outras formas no Linux

| Forma | Como |
|---|---|
| Ubuntu 24.04, Debian 13 ou mais novos | Baixe o `.deb` (`amd64` ou `arm64`) e rode `sudo apt install ./sonoteca_*.deb` |
| Sem instalar | Baixe o `.AppImage` (`x86_64` ou `aarch64`), marque como executável e abra. Ao abrir, ela entra no menu de aplicativos com o ícone |

### Baixar pelo navegador no Mac

O app não tem certificado pago da Apple. Por isso o macOS bloqueia a primeira abertura de quem baixou o `.dmg` ou o `.app.zip`
pelo navegador. Quem usa o instalador acima não passa por isso.

1. Abra o `.dmg` e arraste a Sonoteca para Aplicativos.
2. Abra a Sonoteca. O macOS avisa que não conseguiu verificar o app. Feche o aviso.
3. Em **Ajustes do Sistema > Privacidade e Segurança**, desça até o aviso sobre a Sonoteca e clique em **Abrir Mesmo Assim**.

O macOS também pergunta se a Sonoteca pode ler Downloads, Documentos ou um disco externo, quando há músicas lá.

### Remover

- Linux, versão do instalador ou AppImage: `rm -r ~/.local/share/sonoteca-app ~/.local/bin/sonoteca ~/.local/share/applications/sonoteca.desktop ~/.local/share/icons/hicolor/scalable/apps/sonoteca.svg`
- Mac: `rm -r ~/Applications/Sonoteca.app ~/.local/bin/sonoteca`

A biblioteca só some se você apagar também `~/.local/share/sonoteca`.

## Usar

No botão **Adicionar**, escolha pastas inteiras ou músicas avulsas. Elas podem estar em qualquer lugar, os
arquivos não são copiados nem movidos, e a mesma janela retira o que você não quer mais. Pelo terminal:
`sonoteca ~/Downloads/disco /mnt/hd/musicas`.

![Janela com as pastas e músicas que formam a biblioteca](docs/screenshots/folders.png)

A cada abertura o app procura arquivos novos ou alterados. Música apagada do disco continua na lista, porque
a pasta pode estar num HD desconectado; para tirar essas faixas, com o histórico delas:

```sh
sonoteca import --remove-missing /mnt/hd/musicas
```

- **Capa**: a que está dentro do arquivo, ou `cover.jpg` e parecidos na pasta.
- **Letra**: um `.lrc` com o mesmo nome da música, ou a letra gravada no arquivo.
- **Ouvida**: conta depois da metade da música ou de 4 minutos.

### Som

O botão de controles, ao lado do volume, abre os ajustes:

![Janela de som com o volume automático e o equalizador](docs/screenshots/sound.png)

- **Volume automático**: deixa todas as músicas no mesmo volume, sem mudar os arquivos. Já vem ligado. As músicas novas são
  medidas em segundo plano, cerca de uma por segundo.
- **Equalizador**: opções prontas e cinco controles, de graves a agudos.
- **Vale baixar de novo**: lista que aparece quando há músicas com o som cortado antes dos agudos, sinal de que já foram
  comprimidas, mesmo que o arquivo diga 320 kbps ou FLAC.

![Lista das músicas que vale baixar de novo](docs/screenshots/quality.png)

As contas e os limites estão em [docs/som.md](docs/som.md).

| Tecla | O que faz |
|---|---|
| Espaço | Toca e pausa |
| Ctrl + → e Ctrl + ← | Próxima e anterior |
| Ctrl + F | Buscar |
| Alt + ← | Voltar |
| Esc | Fecha menu, janela ou tela cheia |
| Dois cliques, clique direito | Toca a faixa; abre o menu dela |

No Mac, use Command no lugar de Ctrl e Option no lugar de Alt.

## No celular

O computador pode servir a sua biblioteca para o app de celular da Sonoteca, que ainda está sendo feito e não foi publicado.
Ninguém tem acesso até você parear o primeiro aparelho:

```sh
sonoteca phone "Celular da Lu"           # mostra o QR, o endereço e o token
sonoteca phones                          # quem tem acesso
sonoteca phones remove "Celular da Lu"   # tira o acesso
sonoteca server                          # deixa ligado sem abrir a janela, até Ctrl+C
```

Com um celular pareado, ele também conecta enquanto a janela estiver aberta. O endereço é o da Tailscale, se houver,
ou o da rede local; para usar outro, `--address 192.168.0.10`. Se o celular não conectar, libere a porta 8182 no firewall.
As rotas estão em [docs/celular.md](docs/celular.md).

Os comandos em português da versão 0.2.0, como `sonoteca celular` e `sonoteca servidor`, continuam funcionando.

## Como é feito

Player, servidor e importador são escritos em [Blood](https://blood-lang.org). O som sai pelo `mpv` e as
etiquetas e capas são lidas com o `ffmpeg`, em versões só de áudio, sob a LGPL, que o `packaging/media.sh` compila do
código oficial. Os
dados ficam num PostgreSQL 19 que só o app usa. Banco e servidor atendem só em `127.0.0.1`. Quem fala com o celular é
outro programa, que confere o token e só aceita as rotas do app.

O servidor nasceu também em Rust, com axum + sqlx e com axum + tokio-postgres, para comparar as linguagens
num serviço de verdade. Um teste de contrato exige respostas idênticas das três versões. As rotas que vieram
com o player existem só em Blood. A medição é anterior ao corpo opcional de `POST /tracks/{id}/plays`: a
consulta dessa rota mudou nas três versões e não foi medida de novo.

| Rota | O que faz |
|---|---|
| `GET /healthz` | Responde `ok`, sem banco |
| `GET /tracks/{id}` | Uma faixa |
| `GET /artists/{id}/tracks` | Até 200 faixas do artista |
| `GET /search?q=` | Até 50 faixas com o texto no título |
| `GET /history` | Últimas 50 execuções |
| `POST /tracks/{id}/plays` | Registra uma execução. Corpo opcional `{"id","at"}`, para reenviar sem contar de novo |
| `POST /tracks` | Cria ou atualiza uma faixa pelo caminho do arquivo |
| `GET /library` | Biblioteca inteira de uma vez, para o player |
| `GET` e `PUT /albums/{id}/cover` | Capa do álbum |
| `PUT` e `DELETE /tracks/{id}/like` | Curtir e descurtir |
| `POST /playlists`, `PUT` e `DELETE /playlists/{id}` | Listas |
| `GET /tracks/{id}/path` | Onde está o arquivo da faixa |
| `GET /unmeasured?after=` e `PUT /tracks/{id}/sound` | Faixas com o som por medir, e a medida de uma delas |
| `GET /sounds?after=` | Medidas novas desde a hora dada |
| `DELETE /tracks/{id}` | Tira a faixa da biblioteca, sem tocar no arquivo |

### Desenvolver

No Linux, a compilação roda em contêiner, com a imagem do `Dockerfile`. No Mac, roda direto no sistema e precisa só das
Command Line Tools da Apple; o empacotamento usa também o `librsvg` do Homebrew. Cada pacote sai na arquitetura de quem compila.

```sh
./build.sh && ./sonoteca                                        # compila e abre
packaging/package.sh                                            # gera os instaladores em dist/
./b blood check && ./b blood test
demo/generate.sh /tmp/demo && demo/api.sh /tmp/demo             # biblioteca fictícia em 127.0.0.1:8197
demo/screenshot.sh album escuro tela.png                        # captura uma tela sem abrir janela
./build.sh comparison                                           # compila também as versões em Rust
bench/contract.sh                                               # as três versões respondem igual?
bench/player.sh /tmp/demo                                       # rotas do player e importador
bench/phone.sh /tmp/demo                                        # acesso do celular, de ponta a ponta
bench/package.sh /opt/sonoteca/sonoteca /tmp/demo screenshots   # pacote instalado: janela, som e desligamento
bench/run.sh 5 5 && node bench/report.mjs > bench/RESULTS.md
```

### Publicar uma versão

Mude `VERSION`, faça o commit e mande uma tag `v` com o mesmo número. O [GitHub Actions](.github/workflows/release.yml)
compila nas três plataformas, testa cada pacote e deixa a release como rascunho, para você revisar e publicar.

## Medição

Tabelas completas em [bench/RESULTS.md](bench/RESULTS.md); testes de falha em
[bench/FAILURES.txt](bench/FAILURES.txt).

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

- O player não tem senha: qualquer programa do seu computador acessa a biblioteca.
- O celular conecta por HTTP, sem TLS e só por IPv4. Na rede local, quem espiona a rede vê o token; pela Tailscale, o caminho é cifrado.
- `sonoteca server` para quando você fecha o terminal ou desliga o computador. Se ele parar com a janela aberta, abra a janela de novo.
- Ainda não responde às teclas de mídia do teclado, nem reordena fila e listas arrastando.
- A letra vem só dos seus arquivos; o app não busca na internet.
- O Blood é pre-alpha, e a criptografia dele não foi auditada.
- O uso de verdade foi em um computador só: Linux x86_64 com CachyOS, KDE e placa NVIDIA.
- Linux arm64 (Ubuntu 24.04) e Mac (macOS 15) foram testados só nas máquinas do GitHub Actions, sem saída de som e sem ninguém usando. O teste importa músicas,
  abre a janela, toca, conta a ouvida, atende um celular simulado e confere que nada fica ligado. No Linux arm64, a tela foi desenhada pelo processador, sem placa de vídeo.
- No Mac, ninguém testou ainda a escolha de pastas, os pedidos de permissão, o bloqueio da primeira abertura e o som. Não há versão para Mac com Intel.
- No Mac, os menus do sistema, como "Quit" e "Edit", aparecem em inglês. Feche a Sonoteca antes de desligar ou sair da conta:
  com ela aberta, o macOS pode dizer que ela interrompeu o desligamento.

## Licença

[MIT](LICENSE). As licenças do que vai junto estão em `packaging/licenses`, `assets/fonts` e, no pacote, em `licenses/`.
