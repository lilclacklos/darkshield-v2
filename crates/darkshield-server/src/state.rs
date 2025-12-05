use crate::config::ServerConfig;
use crate::db::DbPool;
use crate::storage::S3Client;
use std::sync::Arc;

#[derive(Clone)]
pub struct AppState {
    pub db: Arc<DbPool>,
    pub storage: Arc<S3Client>,
    pub config: Arc<ServerConfig>,
}

impl AppState {
    pub fn new(db: DbPool, storage: S3Client, config: ServerConfig) -> Self {
        AppState {
            db: Arc::new(db),
            storage: Arc::new(storage),
            config: Arc::new(config),
        }
    }
}
