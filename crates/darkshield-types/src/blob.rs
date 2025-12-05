use serde::{Deserialize, Serialize};
use uuid::Uuid;
use chrono::{DateTime, Utc};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BlobMetadata {
    pub blob_id: Uuid,
    pub owner_device_id: Uuid,
    pub size_bytes: u64,
    pub content_hash: String,
    pub created_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BlobRetrievalRequest {
    pub blob_id: Uuid,
    pub device_id: Uuid,
}
