use axum::{
    extract::{Request, State},
    http::StatusCode,
    middleware::Next,
    response::Response,
};
use darkshield::{auth::jwt::JwtService, error::Error};
use std::sync::Arc;

pub struct AuthMiddleware {
    jwt_service: Arc<JwtService>,
}

impl AuthMiddleware {
    pub fn new(jwt_service: Arc<JwtService>) -> Self {
        AuthMiddleware { jwt_service }
    }
}

#[axum::async_trait]
impl<S> axum::middleware::FromRequestParts<S> for AuthContext
where
    S: Send + Sync,
{
    type Rejection = Error;

    async fn from_request_parts(
        parts: &mut axum::http::request::Parts,
        _state: &S,
    ) -> Result<Self, Self::Rejection> {
        // Extract Authorization header
        let auth_header = parts
            .headers
            .get("authorization")
            .and_then(|h| h.to_str().ok())
            .and_then(|h| h.strip_prefix("Bearer "));

        let token = auth_header.ok_or_else(|| {
            Error::Auth("Missing or invalid Authorization header".to_string())
        })?;

        // Get JWT service from request extensions (should be set by middleware)
        let jwt_service = parts
            .extensions
            .get::<Arc<JwtService>>()
            .ok_or_else(|| Error::Internal("JWT service not available".to_string()))?
            .clone();

        // Validate token
        let claims = jwt_service.validate_token(token)?;

        Ok(AuthContext {
            user_id: claims.sub,
            device_id: claims.device_id,
            scope: claims.scope,
        })
    }
}

pub struct AuthContext {
    pub user_id: String,
    pub device_id: String,
    pub scope: String,
}

pub async fn auth_middleware(
    State(jwt_service): State<Arc<JwtService>>,
    request: Request,
    next: Next,
) -> Result<Response, Error> {
    // Clone JWT service for use in FromRequestParts
    let mut request = request;
    request.extensions_mut().insert(jwt_service);

    // Process request
    let response = next.run(request).await;

    Ok(response)
}