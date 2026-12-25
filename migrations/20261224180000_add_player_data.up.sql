-- O que o player precisa além das etiquetas: artista da faixa em coletâneas, curtidas, datas,
-- capas e listas.
ALTER TABLE tracks
    ADD COLUMN artist         text,
    ADD COLUMN liked          boolean NOT NULL DEFAULT false,
    ADD COLUMN added_at       timestamptz NOT NULL DEFAULT now(),
    ADD COLUMN last_played_at timestamptz,
    ADD COLUMN modified_ms    bigint NOT NULL DEFAULT 0;

CREATE TABLE covers (
    album_id bigint PRIMARY KEY REFERENCES albums (id) ON DELETE CASCADE,
    image    bytea NOT NULL
);

CREATE TABLE playlists (
    id   bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL
);

CREATE TABLE playlist_tracks (
    playlist_id bigint NOT NULL REFERENCES playlists (id) ON DELETE CASCADE,
    position    bigint NOT NULL,
    track_id    bigint NOT NULL REFERENCES tracks (id) ON DELETE CASCADE,
    PRIMARY KEY (playlist_id, position)
);
CREATE INDEX playlist_tracks_track ON playlist_tracks (track_id);

-- Remover uma faixa remove o histórico dela.
ALTER TABLE plays DROP CONSTRAINT plays_track_id_fkey,
    ADD CONSTRAINT plays_track_id_fkey FOREIGN KEY (track_id) REFERENCES tracks (id) ON DELETE CASCADE;
CREATE INDEX plays_track ON plays (track_id);
