-- Como cada faixa soa, medido do arquivo: volume (LUFS), pico verdadeiro (dBTP) e onde o som acaba de repente
-- (Hz; 0 é sem corte). `measured_ms` é o `modified_ms` do arquivo medido: quando os dois diferem, mede de novo.
ALTER TABLE tracks
    ADD COLUMN loudness_lufs float8,
    ADD COLUMN peak_dbtp     float8,
    ADD COLUMN cutoff_hz     bigint,
    ADD COLUMN measured_ms   bigint,
    ADD COLUMN measured_at   timestamptz;
