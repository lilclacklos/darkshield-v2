use serde::{Deserialize, Serialize};
use uuid::Uuid;
use validator::Validate;

#[derive(Debug, Clone, Serialize, Deserialize, Validate)]
pub struct DeviceRegistrationRequest {
    #[validate(length(min = 1, max = 255))]
    pub device_id: String,
    
    #[validate(length(min = 1, max = 50))]
    pub device_type: String,
    
    #[validate(length(min = 1, max = 50))]
    pub platform: String,
    
    #[validate(length(min = 1))]
    pub public_key: String,
    
    #[validate(length(min = 1))]
    pub signature: String,
    
    pub device_info: Option<DeviceInfo>,
}

#[derive(Debug, Clone, Serialize, Deserialize, Validate)]
pub struct DeviceInfo {
    #[validate(length(max = 100))]
    pub model: Option<String>,
    
    #[validate(length(max = 50))]
    pub os_version: Option<String>,
    
    #[validate(length(max = 20))]
    pub app_version: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DeviceRegistrationResponse {
    pub device_id: String,
    pub user_id: String,
    pub access_token: String,
    pub refresh_token: String,
    pub expires_in: i64,
    pub server_public_key: String,
}