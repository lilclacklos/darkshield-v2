use axum::{
    extract::State,
    http::StatusCode,
    response::Json,
};
use darkshield::{
    auth::jwt::JwtService,
    database::Database,
    error::{Error, Result},
    models::{device::DeviceRegistrationRequest, device::DeviceRegistrationResponse},
};
use validator::Validate;
use uuid::Uuid;

pub async fn register_device(
    State(database): State<Database>,
    State(jwt_service): State<Arc<JwtService>>,
    Json(request): Json<DeviceRegistrationRequest>,
) -> Result<Json<DeviceRegistrationResponse>> {
    // Validate request
    request.validate().map_err(|e| {
        Error::Validation(format!("Invalid request: {}", e))
    })?;

    // TODO: Implement actual device registration logic
    // For now, return a mock response
    
    let user_id = Uuid::new_v4().to_string();
    let access_token = jwt_service.generate_access_token(&user_id, &request.device_id)
        .map_err(|e| Error::Internal(format!("Failed to generate access token: {}", e)))?;
    
    let refresh_token = jwt_service.generate_refresh_token(&user_id, &request.device_id)
        .map_err(|e| Error::Internal(format!("Failed to generate refresh token: {}", e)))?;

    let response = DeviceRegistrationResponse {
        device_id: request.device_id,
        user_id,
        access_token,
        refresh_token,
        expires_in: 3600,
        server_public_key: "mock_server_public_key".to_string(),
    };

    Ok(Json(response))
}

pub async fn refresh_token(
    State(jwt_service): State<Arc<JwtService>>,
    Json(request): Json<TokenRefreshRequest>,
) -> Result<Json<TokenRefreshResponse>> {
    // Validate refresh token
    let claims = jwt_service.validate_refresh_token(&request.refresh_token)
        .map_err(|_| Error::Auth("Invalid refresh token".to_string()))?;

    // Generate new tokens
    let access_token = jwt_service.generate_access_token(&claims.sub, &claims.device_id)
        .map_err(|e| Error::Internal(format!("Failed to generate access token: {}", e)))?;
    
    let refresh_token = jwt_service.generate_refresh_token(&claims.sub, &claims.device_id)
        .map_err(|e| Error::Internal(format!("Failed to generate refresh token: {}", e)))?;

    let response = TokenRefreshResponse {
        access_token,
        refresh_token,
        expires_in: 3600,
    };

    Ok(Json(response))
}

#[derive(serde::Deserialize)]
pub struct TokenRefreshRequest {
    refresh_token: String,
}

#[derive(serde::Serialize)]
pub struct TokenRefreshResponse {
    access_token: String,
    refresh_token: String,
    expires_in: i64,
}