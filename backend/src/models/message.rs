use serde::{Deserialize, Serialize};
use uuid::Uuid;
use validator::Validate;

#[derive(Debug, Clone, Serialize, Deserialize, Validate)]
pub struct MessageSendRequest {
    #[validate(length(min = 1))]
    pub recipient_id: String,
    
    #[validate(length(min = 1))]
    pub encrypted_payload: String,
    
    #[validate(length(min = 1, max = 20))]
    pub message_type: String,
    
    pub metadata: Option<MessageMetadata>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Validate)]
pub struct MessageMetadata {
    #[validate(length(max = 100))]
    pub content_type: Option<String>,
    
    #[validate(length(max = 255))]
    pub filename: Option<String>,
    
    #[validate(range(min = 0, max = 104857600))] // 100MB max
    pub size: Option<i64>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MessageSendResponse {
    pub message_id: String,
    pub timestamp: chrono::DateTime<chrono::Utc>,
    pub status: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MessageListResponse {
    pub messages: Vec<EncryptedMessage>,
    pub has_more: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct EncryptedMessage {
    pub message_id: String,
    pub sender_id: String,
    pub encrypted_payload: String,
    pub message_type: String,
    pub timestamp: chrono::DateTime<chrono::Utc>,
    pub metadata: Option<MessageMetadata>,
}