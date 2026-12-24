# Medição (gerada por `node bench/report.mjs`)

Mediana de 5 rodadas; entre parênteses, da menor à maior. Respostas com erro: 0. Condições e limites no README.

## Carga máxima, 4 núcleos, 64 conexões

| Rota | Versão | req/s | p50 ms | p99 ms | CPU µs/req | Núcleos usados |
| --- | --- | --- | --- | --- | --- | --- |
| Sem banco | Blood | 404.343 (392.311 a 414.979) | 0,15 | 0,37 | 6,3 | 2,5 |
| Sem banco | Rust + sqlx | 319.991 (274.422 a 323.014) | 0,19 | 0,61 | 7,5 | 2,3 |
| Sem banco | Rust + tokio-postgres | 300.607 (278.374 a 319.535) | 0,20 | 0,67 | 7,3 | 2,2 |
| Uma faixa | Blood | 104.780 (101.768 a 106.503) | 0,58 | 1,28 | 29,9 | 3,1 |
| Uma faixa | Rust + sqlx | 82.246 (79.744 a 89.540) | 0,65 | 1,85 | 26,2 | 2,1 |
| Uma faixa | Rust + tokio-postgres | 126.519 (118.889 a 131.705) | 0,44 | 1,37 | 17,7 | 2,2 |
| 60 faixas do artista | Blood | 45.842 (45.051 a 46.772) | 1,39 | 2,45 | 74,4 | 3,4 |
| 60 faixas do artista | Rust + sqlx | 32.475 (31.615 a 33.820) | 1,91 | 2,62 | 104,6 | 3,4 |
| 60 faixas do artista | Rust + tokio-postgres | 46.450 (44.356 a 51.835) | 1,36 | 1,82 | 72,1 | 3,3 |
| Últimas 50 execuções | Blood | 15.455 (14.884 a 15.793) | 4,25 | 6,26 | 68,1 | 1,1 |
| Últimas 50 execuções | Rust + sqlx | 13.918 (12.830 a 14.049) | 4,49 | 6,07 | 78,8 | 1,1 |
| Últimas 50 execuções | Rust + tokio-postgres | 15.548 (15.170 a 15.815) | 4,09 | 5,20 | 55,9 | 0,9 |
| Registrar execução | Blood | 86.437 (77.488 a 88.016) | 0,71 | 1,94 | 32,3 | 2,8 |
| Registrar execução | Rust + sqlx | 58.454 (31.316 a 62.784) | 0,92 | 1,99 | 28,0 | 1,6 |
| Registrar execução | Rust + tokio-postgres | 83.118 (79.590 a 88.722) | 0,66 | 1,73 | 19,3 | 1,6 |
| Salvar faixa | Blood | 61.264 (58.474 a 62.090) | 0,99 | 2,41 | 37,6 | 2,3 |
| Salvar faixa | Rust + sqlx | 42.645 (41.955 a 46.720) | 1,38 | 2,79 | 34,9 | 1,5 |
| Salvar faixa | Rust + tokio-postgres | 59.381 (44.591 a 63.192) | 1,01 | 2,23 | 24,6 | 1,4 |

## Um núcleo só, 64 conexões

| Rota | Versão | req/s | p50 ms | p99 ms | CPU µs/req | Núcleos usados |
| --- | --- | --- | --- | --- | --- | --- |
| Sem banco | Blood | 102.703 (93.957 a 109.602) | 0,59 | 0,84 | 6,3 | 0,6 |
| Sem banco | Rust + sqlx | 93.656 (92.525 a 96.821) | 0,66 | 0,93 | 7,0 | 0,7 |
| Sem banco | Rust + tokio-postgres | 92.749 (90.414 a 99.386) | 0,66 | 0,94 | 7,0 | 0,7 |
| Uma faixa | Blood | 28.778 (28.364 a 29.177) | 2,20 | 3,62 | 27,6 | 0,8 |
| Uma faixa | Rust + sqlx | 29.005 (28.645 a 31.409) | 2,04 | 3,01 | 23,9 | 0,7 |
| Uma faixa | Rust + tokio-postgres | 46.699 (43.363 a 49.539) | 1,32 | 1,93 | 14,8 | 0,7 |
| 60 faixas do artista | Blood | 13.049 (12.600 a 13.178) | 4,78 | 8,13 | 66,6 | 0,9 |
| 60 faixas do artista | Rust + sqlx | 9.998 (9.110 a 10.549) | 6,19 | 9,23 | 86,6 | 0,9 |
| 60 faixas do artista | Rust + tokio-postgres | 16.327 (15.231 a 16.743) | 3,90 | 5,98 | 51,8 | 0,8 |
| Registrar execução | Blood | 28.806 (28.619 a 29.298) | 2,17 | 3,61 | 27,2 | 0,8 |
| Registrar execução | Rust + sqlx | 30.818 (30.656 a 32.886) | 1,97 | 2,80 | 22,2 | 0,7 |
| Registrar execução | Rust + tokio-postgres | 45.999 (43.484 a 48.359) | 1,34 | 1,89 | 14,7 | 0,7 |

## 1 conexão

| Rota | Versão | req/s | p50 ms | p99 ms | CPU µs/req | Núcleos usados |
| --- | --- | --- | --- | --- | --- | --- |
| Uma faixa | Blood | 12.440 (9.225 a 13.375) | 0,07 | 0,17 | 42,7 | 0,5 |
| Uma faixa | Rust + sqlx | 13.378 (10.371 a 14.121) | 0,07 | 0,17 | 35,3 | 0,5 |
| Uma faixa | Rust + tokio-postgres | 14.702 (13.316 a 15.026) | 0,06 | 0,12 | 19,8 | 0,3 |

## 16 conexões

| Rota | Versão | req/s | p50 ms | p99 ms | CPU µs/req | Núcleos usados |
| --- | --- | --- | --- | --- | --- | --- |
| Uma faixa | Blood | 83.181 (76.803 a 84.601) | 0,18 | 0,36 | 39,4 | 3,3 |
| Uma faixa | Rust + sqlx | 77.597 (71.924 a 93.334) | 0,17 | 0,55 | 27,2 | 2,1 |
| Uma faixa | Rust + tokio-postgres | 113.633 (103.713 a 125.768) | 0,11 | 0,38 | 17,5 | 2,0 |

## 256 conexões

| Rota | Versão | req/s | p50 ms | p99 ms | CPU µs/req | Núcleos usados |
| --- | --- | --- | --- | --- | --- | --- |
| Uma faixa | Blood | 107.273 (106.016 a 109.640) | 2,27 | 3,86 | 28,3 | 3,1 |
| Uma faixa | Rust + sqlx | 81.823 (64.134 a 87.405) | 2,38 | 5,18 | 27,5 | 2,2 |
| Uma faixa | Rust + tokio-postgres | 127.643 (119.776 a 130.728) | 1,54 | 3,46 | 17,4 | 2,2 |

## 1.000 conexões

| Rota | Versão | req/s | p50 ms | p99 ms | CPU µs/req | Núcleos usados |
| --- | --- | --- | --- | --- | --- | --- |
| Uma faixa | Blood | 108.984 (105.673 a 110.662) | 8,91 | 14,68 | 28,5 | 3,1 |
| Uma faixa | Rust + sqlx | 76.679 (74.311 a 81.293) | 7,53 | 13,39 | 28,3 | 2,1 |
| Uma faixa | Rust + tokio-postgres | 128.750 (123.394 a 133.245) | 4,31 | 8,01 | 17,7 | 2,3 |

## Ritmo fixo (30.000 req/s em uma faixa, 8.000 em registrar execução)

| Rota | Versão | req/s | p50 ms | p99 ms | CPU µs/req | Núcleos usados |
| --- | --- | --- | --- | --- | --- | --- |
| Uma faixa | Blood | 29.937 (29.934 a 29.966) | 0,41 | 0,89 | 36,1 | 1,1 |
| Uma faixa | Rust + sqlx | 29.952 (29.913 a 29.965) | 0,43 | 1,71 | 27,6 | 0,8 |
| Uma faixa | Rust + tokio-postgres | 29.936 (29.908 a 29.955) | 0,25 | 0,96 | 19,6 | 0,6 |
| Registrar execução | Blood | 7.987 (7.983 a 7.988) | 0,20 | 0,45 | 47,4 | 0,4 |
| Registrar execução | Rust + sqlx | 7.987 (7.977 a 7.990) | 0,18 | 0,77 | 34,1 | 0,3 |
| Registrar execução | Rust + tokio-postgres | 7.984 (7.976 a 7.990) | 0,17 | 0,34 | 24,3 | 0,2 |

## Memória própria do processo

| Versão | Parado | Depois da carga, com 1.000 conexões |
| --- | --- | --- |
| Blood | 6,1 MB | 20,0 MB |
| Rust + sqlx | 0,8 MB | 20,1 MB |
| Rust + tokio-postgres | 0,8 MB | 12,9 MB |

Outros programas ocupavam 1,1 núcleos na mediana e 3,8 no máximo antes de cada medida.
