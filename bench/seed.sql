-- Biblioteca fictícia: 2.000 artistas, 10.000 álbuns, 120.000 faixas e 200.000 execuções.
SELECT setseed(0.42);
INSERT INTO artists (name) SELECT 'Artista ' || i FROM generate_series(1, 2000) i;
INSERT INTO albums (artist_id, title, year)
SELECT 1 + (i - 1) % 2000, 'Álbum ' || i, 1960 + i % 66 FROM generate_series(1, 10000) i;
INSERT INTO tracks (album_id, number, title, duration_ms, codec, path)
SELECT 1 + (i - 1) / 12, 1 + (i - 1) % 12,
       (ARRAY['Noite','Chuva','Rio','Maré','Vento','Lua','Rua','Festa'])[1 + i % 8] || ' ' || md5(i::text),
       120000 + i * 7919::bigint % 240000, (ARRAY['flac','opus','mp3'])[1 + i % 3],
       '/musica/' || i || '.flac'
FROM generate_series(1, 120000) i;
INSERT INTO plays (track_id, played_at)
SELECT 1 + (random() * 119999)::bigint, now() - i * interval '1 minute' FROM generate_series(200000, 1, -1) i;
VACUUM ANALYZE;
CHECKPOINT;
