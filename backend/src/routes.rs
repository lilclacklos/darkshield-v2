use axum::{
    middleware,
    routing::{get, post},
    Router,
};
use darkshield::{
    auth::jwt::JwtService,
    database::Database,
    handlers::{auth, crypto, messages},
    middleware::{auth_middleware, rate_limit_middleware, request_id_middleware, RateLimitMiddleware},
};
use std::sync::Arc;

pub fn create_router(
    database: Database,
    jwt_service: JwtService,
    config: darkshield::Config,
) -> Router {
    let jwt_service = Arc::new(jwt_service);

    // Rate limiting middleware
    let rate_limit = RateLimitMiddleware::new(config.rate_limit_requests, config.rate_limit_window);

    Router::new()
        // Health check endpoint (no auth required)
        .route("/health", get(health_check))
        
        // Authentication endpoints (no auth required)
        .route("/v1/auth/register", post(auth::register_device))
        .route("/v1/auth/refresh", post(auth::refresh_token))
        
        // Protected endpoints (require authentication)
        .route("/v1/messages/send", post(messages::send_message))
        .route("/v1/messages", get(messages::get_messages))
        .route("/v1/crypto/key-exchange", post(crypto::key_exchange))
        
        // Apply middleware
        .layer(middleware::from_fn(request_id_middleware))
        .layer(middleware::from_fn_with_state(
            jwt_service.clone(),
            auth_middleware,
        ))
        .layer(middleware::from_fn(rate_limit_middleware))
        .with_state(database)
        .with_state(jwt_service)
        .with_state(config)
}

async fn health_check() -> &'static str {
    "OK"
}