use axum::{
    extract::DefaultBodyLimit,
    http::StatusCode,
    response::Json,
    routing::{get, post},
    Router,
};
use darkshield::{
    auth::{jwt::JwtService, middleware::AuthMiddleware},
    config::Config,
    database::Database,
    error::Error,
    handlers::{auth, crypto, messages},
    middleware::{rate_limit::RateLimitMiddleware, request_id::RequestIdMiddleware},
    routes::create_router,
};
use std::net::SocketAddr;
use tower::ServiceBuilder;
use tower_http::{
    compression::CompressionLayer,
    cors::{Any, CorsLayer},
    trace::TraceLayer,
};
use tracing::{info, Level};
use tracing_subscriber::{fmt, EnvFilter};

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    // Initialize tracing
    tracing_subscriber::fmt()
        .with_max_level(Level::INFO)
        .with_target(false)
        .init();

    // Load configuration
    let config = Config::from_env()?;
    info!("Starting DarkShield server on {}", config.server_addr);

    // Initialize database
    let database = Database::new(&config.database_url).await?;

    // Initialize JWT service
    let jwt_service = JwtService::new(&config.jwt_secret);

    // Build application
    let app = create_router(database, jwt_service, config.clone())
        .layer(
            ServiceBuilder::new()
                .layer(TraceLayer::new_for_http())
                .layer(CompressionLayer::new())
                .layer(CorsLayer::new().allow_origin(Any).allow_methods(Any).allow_headers(Any))
                .layer(DefaultBodyLimit::max(1024 * 1024 * 10)) // 10MB limit
        );

    // Start server
    let addr: SocketAddr = config.server_addr.parse()?;
    let listener = tokio::net::TcpListener::bind(addr).await?;
    
    info!("DarkShield server listening on {}", addr);
    axum::serve(listener, app).await?;

    Ok(())
}