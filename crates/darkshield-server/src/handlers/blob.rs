use axum::{
    extract::{Path, State},
    http::StatusCode,
    Json,
};
use serde_json::json;
use uuid::Uuid;
use sqlx::Row;

use crate::state::AppState;

pub async fn retrieve_blob(
    State(state): State<AppState>,
    Path(blob_id): Path<Uuid>,
) -> Result<(StatusCode, Vec<u8>), (StatusCode, Json<serde_json::Value>)> {
    // TODO: SECURITY-NOTE - Validate authorization (verify requesting device owns or has access to blob)
    // TODO: SECURITY-NOTE - Implement audit logging for blob access
    // TODO: SECURITY-NOTE - Enforce zero plaintext logging
    
    tracing::debug!(blob_id = %blob_id, "Retrieving blob");

    let query = "
        SELECT storage_key FROM blobs WHERE blob_id = $1
    ";

    let row = sqlx::query(query)
        .bind(blob_id)
        .fetch_optional(state.db.as_ref())
        .await
        .map_err(|e| {
            tracing::error!(error = %e, "Database error");
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Database error" })),
            )
        })?;

    let storage_key: String = row
        .ok_or_else(|| {
            tracing::warn!(blob_id = %blob_id, "Blob not found");
            (
                StatusCode::NOT_FOUND,
                Json(json!({ "error": "Blob not found" })),
            )
        })?
        .get(0);

    let blob_data = state
        .storage
        .client()
        .get_object()
        .bucket(state.storage.bucket())
        .key(&storage_key)
        .send()
        .await
        .map_err(|e| {
            tracing::error!(error = %e, "Failed to retrieve blob from storage");
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Failed to retrieve blob" })),
            )
        })?;

    let bytes = blob_data
        .body
        .collect()
        .await
        .map_err(|e| {
            tracing::error!(error = %e, "Failed to read blob data");
            (
                StatusCode::INTERNAL_SERVER_ERROR,
                Json(json!({ "error": "Failed to read blob data" })),
            )
        })?
        .into_bytes()
        .to_vec();

    tracing::info!(blob_id = %blob_id, bytes = bytes.len(), "Blob retrieved successfully");

    Ok((StatusCode::OK, bytes))
}
