use axum::{
    extract::State,
    http::StatusCode,
    Json,
};
use chrono::Utc;
use darkshield_types::{MessageSubmissionRequest, MessageSubmissionResponse};
use serde_json::json;
use uuid::Uuid;

use crate::state::AppState;

pub async fn submit_message(
    State(state): State<AppState>,
    Json(payload): Json<MessageSubmissionRequest>,
) -> Result<(StatusCode, Json<MessageSubmissionResponse>), (StatusCode, Json<serde_json::Value>)> {
    // TODO: SECURITY-NOTE - Validate sender device exists
    // TODO: SECURITY-NOTE - Verify message encryption (nonce, ciphertext format)
    // TODO: SECURITY-NOTE - Enforce no plaintext logging of encrypted_content or nonce
    // TODO: SECURITY-NOTE - Rate limit by sender device
    
    let message_id = Uuid::new_v4();
    let now = Utc::now();

    tracing::debug!(
        message_id = %message_id,
        sender_id = %payload.envelope.sender_device_id,
        recipient_id = ?payload.envelope.recipient_device_id,
        "Submitting message"
    );

    let insert_query = "
        INSERT INTO messages (id, sender_device_id, recipient_device_id, encrypted_content, nonce, created_at)
        VALUES ($1, $2, $3, $4, $5, $6)
    ";

    sqlx::query(insert_query)
        .bind(message_id)
        .bind(payload.envelope.sender_device_id)
        .bind(payload.envelope.recipient_device_id)
        .bind(&payload.envelope.encrypted_content)
        .bind(&payload.envelope.nonce)
        .bind(now)
        .execute(state.db.as_ref())
        .await
        .map_err(|e| {
            tracing::error!(error = %e, "Failed to submit message");
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Failed to submit message" })),
            )
        })?;

    tracing::info!(message_id = %message_id, "Message submitted successfully");

    Ok((
        StatusCode::ACCEPTED,
        Json(MessageSubmissionResponse {
            message_id,
            created_at: now,
        }),
    ))
}
