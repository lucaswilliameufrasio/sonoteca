//! Tipos e consultas usados pelas duas versões em Rust.
use serde::{Deserialize, Serialize};
use sqlx::FromRow;

#[derive(Serialize, FromRow)]
pub struct Track {
    pub id: i64,
    pub number: i64,
    pub title: String,
    pub artist: String,
    pub album: String,
    pub duration_ms: i64,
    pub codec: String,
    pub play_count: i64,
}

#[derive(Serialize, FromRow)]
pub struct Play {
    pub id: i64,
    pub track_id: i64,
    pub title: String,
    pub artist: String,
    pub played_at_ms: i64,
}

#[derive(Deserialize)]
pub struct NewTrack {
    pub path: String,
    pub title: String,
    pub artist: String,
    pub album: String,
    pub year: i64,
    pub number: i64,
    pub duration_ms: i64,
    pub codec: String,
}

#[derive(Deserialize)]
pub struct Search {
    pub q: String,
}

#[derive(Serialize)]
pub struct Saved {
    pub id: i64,
}

#[derive(Serialize)]
pub struct Counted {
    pub play_count: i64,
}

/// Ouvida que o celular pode reenviar: `id` é um UUID dele e `at` é quando tocou, em milissegundos.
#[derive(Deserialize)]
pub struct Heard {
    pub id: String,
    pub at: i64,
}

/// Hora e identificação da ouvida. Sem corpo, nenhuma das duas; `None` se o corpo é inválido.
pub fn heard(body: &[u8]) -> Option<(Option<i64>, Option<String>)> {
    if body.is_empty() {
        return Some((None, None));
    }
    let axum::Json(h) = axum::Json::<Heard>::from_bytes(body).ok()?;
    let uuid = h.id.len() == 36
        && h.id
            .bytes()
            .enumerate()
            .all(|(i, b)| if matches!(i, 8 | 13 | 18 | 23) { b == b'-' } else { b.is_ascii_hexdigit() });
    (uuid && h.at > 0).then_some((Some(h.at), Some(h.id)))
}

pub const TRACK: &str = "SELECT t.id, t.number, t.title, a.name AS artist, l.title AS album, t.duration_ms, t.codec, t.play_count FROM tracks t JOIN albums l ON l.id = t.album_id JOIN artists a ON a.id = l.artist_id WHERE t.id = $1";
pub const ARTIST: &str = "SELECT t.id, t.number, t.title, a.name AS artist, l.title AS album, t.duration_ms, t.codec, t.play_count FROM artists a JOIN albums l ON l.artist_id = a.id JOIN tracks t ON t.album_id = l.id WHERE a.id = $1 ORDER BY l.year, l.id, t.number LIMIT 200";
pub const SEARCH: &str = r"SELECT t.id, t.number, t.title, a.name AS artist, l.title AS album, t.duration_ms, t.codec, t.play_count FROM tracks t JOIN albums l ON l.id = t.album_id JOIN artists a ON a.id = l.artist_id WHERE t.title ILIKE '%' || replace(replace(replace($1, '\', '\\'), '%', '\%'), '_', '\_') || '%' ORDER BY t.id LIMIT 50";
pub const HISTORY: &str = "SELECT p.id, p.track_id, t.title, a.name AS artist, (extract(epoch FROM p.played_at) * 1000)::bigint AS played_at_ms FROM plays p JOIN tracks t ON t.id = p.track_id JOIN albums l ON l.id = t.album_id JOIN artists a ON a.id = l.artist_id ORDER BY p.id DESC LIMIT 50";
pub const PLAY: &str = "WITH p AS (INSERT INTO plays (track_id, played_at, client_id) SELECT id, least(now(), to_timestamp(least($2::bigint, 253402300799999) / 1000.0)), $3::text::uuid FROM tracks WHERE id = $1 ON CONFLICT (client_id) WHERE client_id IS NOT NULL DO NOTHING RETURNING track_id, played_at), t AS (UPDATE tracks SET play_count = play_count + 1, last_played_at = greatest(last_played_at, p.played_at) FROM p WHERE tracks.id = p.track_id RETURNING tracks.play_count) SELECT coalesce(t.play_count, tracks.play_count) FROM tracks LEFT JOIN t ON true WHERE tracks.id = $1";
pub const SAVE: &str = "WITH a AS (INSERT INTO artists (name) VALUES ($1) ON CONFLICT (name) DO UPDATE SET name = excluded.name RETURNING id), l AS (INSERT INTO albums (artist_id, title, year) SELECT id, $2, $3 FROM a ON CONFLICT (artist_id, title) DO UPDATE SET year = excluded.year RETURNING id) INSERT INTO tracks (album_id, number, title, duration_ms, codec, path) SELECT id, $4, $5, $6, $7, $8 FROM l ON CONFLICT (path) DO UPDATE SET album_id = excluded.album_id, number = excluded.number, title = excluded.title, duration_ms = excluded.duration_ms, codec = excluded.codec RETURNING id";

pub fn env(name: &str, fallback: u32) -> u32 {
    std::env::var(name).ok().and_then(|v| v.parse().ok()).unwrap_or(fallback)
}

/// Termina quando o processo recebe SIGTERM ou Ctrl-C.
pub async fn stopped() {
    let mut term = tokio::signal::unix::signal(tokio::signal::unix::SignalKind::terminate()).expect("sinal");
    tokio::select! { _ = term.recv() => {}, _ = tokio::signal::ctrl_c() => {} }
}
