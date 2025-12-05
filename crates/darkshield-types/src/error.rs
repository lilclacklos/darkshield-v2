use thiserror::Error;

pub type Result<T> = std::result::Result<T, DarkShieldError>;

#[derive(Error, Debug)]
pub enum DarkShieldError {
    #[error("Invalid request: {0}")]
    InvalidRequest(String),

    #[error("Device not found: {0}")]
    DeviceNotFound(String),

    #[error("Message not found: {0}")]
    MessageNotFound(String),

    #[error("Blob not found: {0}")]
    BlobNotFound(String),

    #[error("Cryptographic operation failed: {0}")]
    CryptoError(String),

    #[error("Database error: {0}")]
    DatabaseError(String),

    #[error("Storage error: {0}")]
    StorageError(String),

    #[error("Unauthorized")]
    Unauthorized,

    #[error("Internal server error")]
    InternalError,
}
