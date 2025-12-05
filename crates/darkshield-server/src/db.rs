use anyhow::Result;
use sqlx::postgres::{PgPool, PgPoolOptions};
use sqlx::Row;

use crate::config::ServerConfig;

pub type DbPool = PgPool;

pub async fn init_pool(config: &ServerConfig) -> Result<DbPool> {
    let pool = PgPoolOptions::new()
        .max_connections(config.database_max_connections)
        .connect(&config.database_url)
        .await?;

    Ok(pool)
}

pub async fn run_migrations(pool: &DbPool) -> Result<()> {
    sqlx::raw_sql(
        r#"
        CREATE TABLE IF NOT EXISTS devices (
            id UUID PRIMARY KEY,
            public_key BYTEA NOT NULL,
            device_type VARCHAR(255) NOT NULL,
            platform VARCHAR(255) NOT NULL,
            created_at TIMESTAMP WITH TIME ZONE NOT NULL,
            last_seen_at TIMESTAMP WITH TIME ZONE NOT NULL
        );

        CREATE TABLE IF NOT EXISTS messages (
            id UUID PRIMARY KEY,
            sender_device_id UUID NOT NULL,
            recipient_device_id UUID,
            encrypted_content BYTEA NOT NULL,
            nonce BYTEA NOT NULL,
            created_at TIMESTAMP WITH TIME ZONE NOT NULL,
            FOREIGN KEY (sender_device_id) REFERENCES devices(id) ON DELETE CASCADE,
            FOREIGN KEY (recipient_device_id) REFERENCES devices(id) ON DELETE CASCADE
        );

        CREATE TABLE IF NOT EXISTS blobs (
            blob_id UUID PRIMARY KEY,
            owner_device_id UUID NOT NULL,
            size_bytes BIGINT NOT NULL,
            content_hash VARCHAR(255) NOT NULL,
            storage_key VARCHAR(512) NOT NULL,
            created_at TIMESTAMP WITH TIME ZONE NOT NULL,
            FOREIGN KEY (owner_device_id) REFERENCES devices(id) ON DELETE CASCADE
        );

        CREATE INDEX IF NOT EXISTS idx_messages_sender ON messages(sender_device_id);
        CREATE INDEX IF NOT EXISTS idx_messages_recipient ON messages(recipient_device_id);
        CREATE INDEX IF NOT EXISTS idx_blobs_owner ON blobs(owner_device_id);
        "#,
    )
    .execute(pool)
    .await?;

    tracing::info!("Database migrations completed successfully");
    Ok(())
}

pub async fn get_device_by_id(pool: &DbPool, device_id: &str) -> Result<Option<(String, Vec<u8>)>> {
    let row = sqlx::query(
        "SELECT id, public_key FROM devices WHERE id = $1"
    )
    .bind(device_id)
    .fetch_optional(pool)
    .await?;

    Ok(row.map(|r| (r.get::<String, _>(0), r.get::<Vec<u8>, _>(1))))
}
