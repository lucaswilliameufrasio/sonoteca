//! Backend de biblioteca musical em axum + sqlx. Mesmo contrato de `blood/api/api.blood`.
use api::*;
use axum::{
    Json, Router,
    body::Bytes,
    extract::{DefaultBodyLimit, Path, Query, State},
    http::StatusCode,
    response::{IntoResponse, Response},
    routing::{get, post},
};
use sqlx::{PgPool, postgres::PgPoolOptions};

enum Failure {
    BadBody,
    NotFound,
    Db(sqlx::Error),
}

impl From<sqlx::Error> for Failure {
    fn from(e: sqlx::Error) -> Self {
        Self::Db(e)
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

async fn track(State(db): State<PgPool>, Path(id): Path<i64>) -> Reply<Track> {
    sqlx::query_as(TRACK)
        .bind(id)
        .fetch_optional(&db)
        .await?
        .map(Json)
        .ok_or(Failure::NotFound)
}

async fn artist_tracks(State(db): State<PgPool>, Path(id): Path<i64>) -> Reply<Vec<Track>> {
    let rows = sqlx::query_as(ARTIST).bind(id).fetch_all(&db).await?;
    Ok(Json(rows))
}

async fn search(State(db): State<PgPool>, Query(s): Query<Search>) -> Reply<Vec<Track>> {
    let rows = sqlx::query_as(SEARCH).bind(s.q).fetch_all(&db).await?;
    Ok(Json(rows))
}

async fn history(State(db): State<PgPool>) -> Reply<Vec<Play>> {
    let rows = sqlx::query_as(HISTORY).fetch_all(&db).await?;
    Ok(Json(rows))
}

async fn play(State(db): State<PgPool>, Path(id): Path<i64>, body: Bytes) -> Reply<Counted> {
    let (at, key) = heard(&body).ok_or(Failure::BadBody)?;
    let count: Option<i64> = sqlx::query_scalar(PLAY).bind(id).bind(at).bind(key).fetch_optional(&db).await?;
    count.map(|play_count| Json(Counted { play_count })).ok_or(Failure::NotFound)
}

async fn save(State(db): State<PgPool>, Json(n): Json<NewTrack>) -> Reply<Saved> {
    let id = sqlx::query_scalar(SAVE)
        .bind(n.artist)
        .bind(n.album)
        .bind(n.year)
        .bind(n.number)
        .bind(n.title)
        .bind(n.duration_ms)
        .bind(n.codec)
        .bind(n.path)
        .fetch_one(&db)
        .await?;
    Ok(Json(Saved { id }))
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let size = env("DB_POOL", 16);
    let db = PgPoolOptions::new()
        .min_connections(size)
        .max_connections(size)
        .test_before_acquire(false)
        .connect(&std::env::var("DATABASE_URL")?)
        .await?;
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
