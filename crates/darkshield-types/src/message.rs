use serde::{Deserialize, Serialize};
use uuid::Uuid;
use chrono::{DateTime, Utc};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Message {
    pub id: Uuid,
    pub sender_device_id: Uuid,
    pub recipient_device_id: Option<Uuid>,
    pub encrypted_content: Vec<u8>,
    pub nonce: Vec<u8>,
    pub created_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MessageEnvelope {
    pub sender_device_id: Uuid,
    pub recipient_device_id: Option<Uuid>,
    pub encrypted_content: Vec<u8>,
    pub nonce: Vec<u8>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MessageSubmissionRequest {
    pub envelope: MessageEnvelope,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MessageSubmissionResponse {
    pub message_id: Uuid,
    pub created_at: DateTime<Utc>,
}
