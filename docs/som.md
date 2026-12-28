# Som

Como a Sonoteca mede e ajusta o som. O app do computador e o do celular seguem as mesmas regras, cada um com o
próprio código; mudou aqui, muda nos dois.

## Medidas de cada faixa
Campos em cada item de `tracks` do `GET /library` (PC). Ausentes ou `null` = ainda não medida.
- `loudness_lufs: number|null`: volume integrado, ITU-R BS.1770-4 / EBU R128 (com os dois gates).
- `peak_dbtp: number|null`: pico verdadeiro (oversampling de 4x). Pode passar de 0.
- `cutoff_hz: number|null`: onde o som acaba DE REPENTE, sinal de arquivo que já foi comprimido. 0 = medida, sem corte.
Servidor antigo não manda os campos: tratar como não medida.

### cutoff_hz
1. Três trechos de 10 s começando em 25%, 50% e 75% da duração; mono (média dos canais), 44,1 kHz, float.
   (Se a taxa do arquivo for outra, use a taxa dele e as mesmas bandas em Hz; só há bandas até a metade da taxa.)
2. FFT de 2048 com janela de Hann, sem sobreposição; soma a potência por bin de todas as janelas; vira dB com piso 1e-9.
3. Bandas de 500 Hz (banda k = [k*500, (k+1)*500)), k de 0 a 43: média dos dB dos bins da banda.
4. ref = maior valor entre as bandas 2 a 7 (1 a 4 kHz).
5. c = maior k com banda[k] - ref > -60. Sem nenhuma (silêncio): 0.
6. É corte se c+2 existe (c <= 40) e max(banda[c-1], banda[c-2]) - banda[c+2] >= 20 dB; então cutoff_hz = (c+1)*500. Senão 0.
   Faixa de rádio de voz ou gravação antiga cai devagar e dá 0.
7. "Vale baixar de novo" = cutoff_hz > 0 e cutoff_hz <= 16500.

## Ganho por faixa (dB), aplicado só ao tocar, nunca no arquivo
```
auto  = volume automático ligado (padrão: LIGADO)
g = 0
se auto e medida:
  g = -14 - loudness
  se g > 0: g = min(g, max(0, -1 - peak))      // sobe só até onde não distorce; sem limitador
boost = maior ganho positivo da curva do equalizador (0 se desligado)
se boost > 0:
  g = min(g, -1 - (peak ou 0 se não medida) - boost)
g = clamp(g, -24, +24)
```
g = 0 e equalizador neutro: o som passa sem nenhum processamento.

## Equalizador: 5 bandas, -10 a +10 dB, passo 1 (biquads RBJ, em série)
| banda | tipo | f0 | Q | nome |
|---|---|---|---|---|
| 0 | lowshelf | 90 | 0.707 | Graves |
| 1 | peaking | 250 | 1.0 | Médio-graves |
| 2 | peaking | 1000 | 1.0 | Médios |
| 3 | peaking | 4000 | 1.0 | Presença |
| 4 | highshelf | 9000 | 0.707 | Agudos |

`boost`: resposta em dB da soma das 5 bandas a fs=48000, em 60 pontos logarítmicos de 20 Hz a 20 kHz; o maior, no mínimo 0.

Opções prontas: Desligado [0,0,0,0,0]; Graves [5,3,0,0,0]; Voz [-2,0,2,4,1]; Fone [3,1,-1,1,3]. Mexer num controle vira "Ajuste manual".
Ajustes de som valem só para o aparelho; não são sincronizados.

## No computador

- `importer --measure` mede em segundo plano, uma faixa por vez e com a menor prioridade. Leva cerca de um segundo por
  música, e mede de novo quando o arquivo muda.
- O ganho e o equalizador viram filtros do `mpv`, enviados junto com cada arquivo. Por isso o volume muda no instante
  exato da troca, sem pausa entre as faixas.
- A faixa que está tocando não muda de volume quando a medida dela chega: só na próxima vez.

## Conferido em 2026-12-28

- 47 MP3 baixados de vídeos: 14,9 dB entre a mais baixa e a mais alta antes; 2,7 dB depois, com 41 delas a até 0,5 dB
  de -14 LUFS. As outras são baixas e têm picos altos, então não sobem mais.
- Corte de agudos: 13 FLAC de disco, um MP3 de 320 kbps e um Opus de 160 kbps passam limpos. Um FLAC feito a partir de
  um MP3 de 128 kbps é pego.
- Arquivo que sai com o som desligado (volume automático e equalizador) é idêntico, amostra por amostra.

## Limites

- Arquivo comprimido demais não recupera os agudos. O app só avisa.
- Gravação que já nasceu sem agudos e com corte seco, como de rádio digital, também é marcada.
- Cada faixa é ajustada sozinha: num disco com faixas propositalmente mais baixas, essa diferença diminui.
