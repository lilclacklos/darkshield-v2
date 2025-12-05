use crate::error::Result;
use sqlx::{migrate::MigrateDatabase, PgPool, Postgres, Row};
use std::str::FromStr;

#[derive(Clone)]
pub struct Database {
    pool: PgPool,
}

impl Database {
    pub async fn new(database_url: &str) -> Result<Self> {
        // Create database if it doesn't exist
        if !Postgres::database_exists(database_url).await? {
            Postgres::create_database(database_url).await?;
        }

        let pool = PgPool::connect(database_url).await?;
        
        // Run migrations
        sqlx::migrate!("./migrations").run(&pool).await?;

        Ok(Database { pool })
    }

    pub async fn health_check(&self) -> Result<bool> {
        let result = sqlx::query("SELECT 1")
            .fetch_one(&self.pool)
            .await;
        
        Ok(result.is_ok())
    }

    pub fn pool(&self) -> &PgPool {
        &self.pool
    }
}