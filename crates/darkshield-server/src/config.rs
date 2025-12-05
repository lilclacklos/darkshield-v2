use anyhow::Result;
use serde::{Deserialize, Serialize};
use std::env;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ServerConfig {
    pub server_port: u16,
    pub server_host: String,

    pub database_url: String,
    pub database_max_connections: u32,

    pub aws_region: String,
    pub aws_s3_bucket: String,
    pub aws_access_key_id: String,
    pub aws_secret_access_key: String,
    pub aws_s3_endpoint: Option<String>,

    pub log_level: String,
}

impl ServerConfig {
    fn from_env() -> Result<Self> {
        Ok(ServerConfig {
            server_port: env::var("SERVER_PORT")
                .unwrap_or_else(|_| "8080".to_string())
                .parse()?,
            server_host: env::var("SERVER_HOST").unwrap_or_else(|_| "0.0.0.0".to_string()),

            database_url: env::var("DATABASE_URL")
                .unwrap_or_else(|_| "postgres://localhost/darkshield".to_string()),
            database_max_connections: env::var("DATABASE_MAX_CONNECTIONS")
                .unwrap_or_else(|_| "5".to_string())
                .parse()?,

            aws_region: env::var("AWS_REGION").unwrap_or_else(|_| "us-east-1".to_string()),
            aws_s3_bucket: env::var("AWS_S3_BUCKET")
                .unwrap_or_else(|_| "darkshield-blobs".to_string()),
            aws_access_key_id: env::var("AWS_ACCESS_KEY_ID")
                .unwrap_or_else(|_| "minioadmin".to_string()),
            aws_secret_access_key: env::var("AWS_SECRET_ACCESS_KEY")
                .unwrap_or_else(|_| "minioadmin".to_string()),
            aws_s3_endpoint: env::var("AWS_S3_ENDPOINT").ok(),

            log_level: env::var("LOG_LEVEL").unwrap_or_else(|_| "info".to_string()),
        })
    }
}

pub fn load_config() -> Result<ServerConfig> {
    ServerConfig::from_env()
}
