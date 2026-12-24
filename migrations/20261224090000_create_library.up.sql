CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE TABLE artists (
    id   bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE
);

CREATE TABLE albums (
    id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    artist_id bigint NOT NULL REFERENCES artists (id),
    title     text NOT NULL,
    year      bigint NOT NULL,
    UNIQUE (artist_id, title)
);

CREATE TABLE tracks (
    id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    album_id    bigint NOT NULL REFERENCES albums (id),
    number      bigint NOT NULL,
    title       text NOT NULL,
    duration_ms bigint NOT NULL,
    codec       text NOT NULL,
    path        text NOT NULL UNIQUE,
    play_count  bigint NOT NULL DEFAULT 0
) WITH (fillfactor = 90);
CREATE INDEX tracks_album ON tracks (album_id, number);
CREATE INDEX tracks_title_trgm ON tracks USING gin (title gin_trgm_ops);

CREATE TABLE plays (
    id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    track_id  bigint NOT NULL REFERENCES tracks (id),
    played_at timestamptz NOT NULL DEFAULT now()
);
