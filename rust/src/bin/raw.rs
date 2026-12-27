//! Backend de biblioteca musical em axum + tokio-postgres, sem sqlx. Mesmo contrato de `blood/api/api.blood`.
use api::*;
use axum::{
    Json, Router,
    body::Bytes,
    extract::{DefaultBodyLimit, Path, Query, State},
    http::StatusCode,
    response::{IntoResponse, Response},
    routing::{get, post},
};
use deadpool_postgres::{Manager, ManagerConfig, Pool, RecyclingMethod, Runtime};
use tokio_postgres::{NoTls, Row, types::ToSql};

enum Failure {
    BadBody,
    NotFound,
    Db(Box<dyn std::error::Error + Send + Sync>),
}

impl<E: std::error::Error + Send + Sync + 'static> From<E> for Failure {
    fn from(e: E) -> Self {
        Self::Db(Box::new(e))
    }
}

impl IntoResponse for Failure {
    fn into_response(self) -> Response {
        match self {
            Self::BadBody => StatusCode::BAD_REQUEST.into_response(),
            Self::NotFound => StatusCode::NOT_FOUND.into_response(),
            Self::Db(e) => {
                eprintln!("erro no banco: {e}");
                StatusCode::INTERNAL_SERVER_ERROR.into_response()
            }
        }
    }
}

type Reply<T> = Result<Json<T>, Failure>;

type Params<'a> = &'a [&'a (dyn ToSql + Sync)];

async fn rows(db: &Pool, sql: &str, params: Params<'_>) -> Result<Vec<Row>, Failure> {
    let c = db.get().await?;
    let q = c.prepare_cached(sql).await?;
    Ok(c.query(&q, params).await?)
}

fn to_track(r: &Row) -> Track {
    Track {
        id: r.get(0),
        number: r.get(1),
        title: r.get(2),
        artist: r.get(3),
        album: r.get(4),
        duration_ms: r.get(5),
        codec: r.get(6),
        play_count: r.get(7),
    }
}

async fn track(State(db): State<Pool>, Path(id): Path<i64>) -> Reply<Track> {
    rows(&db, TRACK, &[&id])
        .await?
        .first()
        .map(to_track)
        .map(Json)
        .ok_or(Failure::NotFound)
}

async fn artist_tracks(State(db): State<Pool>, Path(id): Path<i64>) -> Reply<Vec<Track>> {
    Ok(Json(rows(&db, ARTIST, &[&id]).await?.iter().map(to_track).collect()))
}

async fn search(State(db): State<Pool>, Query(s): Query<Search>) -> Reply<Vec<Track>> {
    Ok(Json(rows(&db, SEARCH, &[&s.q]).await?.iter().map(to_track).collect()))
}

async fn history(State(db): State<Pool>) -> Reply<Vec<Play>> {
    let found = rows(&db, HISTORY, &[]).await?;
    Ok(Json(
        found
            .iter()
            .map(|r| Play {
                id: r.get(0),
                track_id: r.get(1),
                title: r.get(2),
                artist: r.get(3),
                played_at_ms: r.get(4),
            })
            .collect(),
    ))
}

async fn play(State(db): State<Pool>, Path(id): Path<i64>, body: Bytes) -> Reply<Counted> {
    let (at, key) = heard(&body).ok_or(Failure::BadBody)?;
    let found = rows(&db, PLAY, &[&id, &at, &key]).await?;
    found
        .first()
        .map(|r| Json(Counted { play_count: r.get(0) }))
        .ok_or(Failure::NotFound)
}

async fn save(State(db): State<Pool>, Json(n): Json<NewTrack>) -> Reply<Saved> {
    let found = rows(
        &db,
        SAVE,
        &[&n.artist, &n.album, &n.year, &n.number, &n.title, &n.duration_ms, &n.codec, &n.path],
    )
    .await?;
    found.first().map(|r| Json(Saved { id: r.get(0) })).ok_or(Failure::NotFound)
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let size = env("DB_POOL", 16) as usize;
    let manager = Manager::from_config(
        std::env::var("DATABASE_URL")?.parse()?,
        NoTls,
        ManagerConfig {
            recycling_method: RecyclingMethod::Fast,
        },
    );
    let db = Pool::builder(manager)
        .max_size(size)
        .runtime(Runtime::Tokio1)
        .wait_timeout(Some(std::time::Duration::from_secs(5)))
        .build()?;
    // Abre todas as conexões antes de atender, como as outras versões.
    let mut warm = Vec::new();
    for _ in 0..size {
        warm.push(db.get().await?);
    }
    drop(warm);
    let app = Router::new()
        .route("/healthz", get(|| async { "ok" }))
        .route("/tracks/{id}", get(track))
        .route("/artists/{id}/tracks", get(artist_tracks))
        .route("/search", get(search))
        .route("/history", get(history))
        .route("/tracks/{id}/plays", post(play))
        .route("/tracks", post(save))
        .layer(DefaultBodyLimit::max(16 * 1024))
        .with_state(db);
    let listener = tokio::net::TcpListener::bind(("0.0.0.0", 8080)).await?;
    eprintln!("ouvindo na porta 8080");
    axum::serve(listener, app).with_graceful_shutdown(stopped()).await?;
    Ok(())
}
