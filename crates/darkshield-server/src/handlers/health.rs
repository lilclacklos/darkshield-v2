use axum::http::StatusCode;
use serde_json::json;

pub async fn health_check() -> (StatusCode, axum::Json<serde_json::Value>) {
    (
        StatusCode::OK,
        axum::Json(json!({
            "status": "healthy",
            "version": "0.1.0"
        })),
    )
}
