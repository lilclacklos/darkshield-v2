mod config;
mod db;
mod handlers;
mod middleware;
mod quic;
mod storage;
mod state;

use anyhow::Result;
use axum::{
    extract::DefaultBodyLimit,
    routing::{get, post},
    Router,
};
use std::net::SocketAddr;
use tower_http::trace::TraceLayer;
use tracing_subscriber::EnvFilter;

#[tokio::main]
async fn main() -> Result<()> {
    dotenv::dotenv().ok();
    tracing_subscriber::fmt()
        .with_env_filter(
            EnvFilter::from_default_env()
                .add_directive("darkshield=debug".parse()?)
                .add_directive("tower_http=debug".parse()?),
        )
        .init();

    let config = config::load_config()?;
    tracing::info!("Configuration loaded: {:?}", config);

    darkshield_crypto::initialize_libsodium()?;
    tracing::info!("Libsodium initialized");

    let db_pool = db::init_pool(&config).await?;
    tracing::info!("Database pool initialized");

    db::run_migrations(&db_pool).await?;
    tracing::info!("Migrations completed");

    let storage_client = storage::init_s3_client(&config).await?;
    tracing::info!("Storage client initialized");

    let state = state::AppState::new(db_pool, storage_client, config.clone());

    let app = create_router(state);

    let addr: SocketAddr = ([0, 0, 0, 0], config.server_port).into();
    tracing::info!("Starting server on {}", addr);

    let listener = tokio::net::TcpListener::bind(&addr).await?;
    axum::serve(listener, app).await?;

    Ok(())
}

fn create_router(state: state::AppState) -> Router {
    Router::new()
        .route("/health", get(handlers::health::health_check))
        .route("/api/v1/devices/register", post(handlers::device::register_device))
        .route("/api/v1/messages/submit", post(handlers::message::submit_message))
        .route("/api/v1/blobs/:blob_id", get(handlers::blob::retrieve_blob))
        .layer(DefaultBodyLimit::max(10 * 1024 * 1024))
        .layer(TraceLayer::new_for_http())
        .layer(middleware::logging_layer())
        .with_state(state)
}
