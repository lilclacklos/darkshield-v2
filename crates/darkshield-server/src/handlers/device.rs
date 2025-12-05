use axum::{
    extract::State,
    http::StatusCode,
    Json,
};
use chrono::Utc;
use darkshield_types::{DeviceRegistrationRequest, DeviceRegistrationResponse};
use serde_json::json;
use uuid::Uuid;

use crate::state::AppState;

pub async fn register_device(
    State(state): State<AppState>,
    Json(payload): Json<DeviceRegistrationRequest>,
) -> Result<(StatusCode, Json<DeviceRegistrationResponse>), (StatusCode, Json<serde_json::Value>)> {
    // TODO: SECURITY-NOTE - Validate public key format and structure
    // TODO: SECURITY-NOTE - Implement rate limiting
    // TODO: SECURITY-NOTE - Ensure no plaintext logging of keys

    let device_id = Uuid::new_v4();
    let now = Utc::now();

    tracing::debug!(
        device_id = %device_id,
        device_type = %payload.device_type,
        platform = %payload.platform,
        "Registering new device"
    );

    let insert_query = "
        INSERT INTO devices (id, public_key, device_type, platform, created_at, last_seen_at)
        VALUES ($1, $2, $3, $4, $5, $6)
    ";

    sqlx::query(insert_query)
        .bind(device_id)
        .bind(&payload.public_key)
        .bind(&payload.device_type)
        .bind(&payload.platform)
        .bind(now)
        .bind(now)
        .execute(state.db.as_ref())
        .await
        .map_err(|e| {
            tracing::error!(error = %e, "Failed to register device");
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Failed to register device" })),
            )
        })?;

    tracing::info!(device_id = %device_id, "Device registered successfully");

    Ok((
        StatusCode::CREATED,
        Json(DeviceRegistrationResponse {
            device_id,
            public_key: payload.public_key,
            created_at: now,
        }),
    ))
}
