use anyhow::Result;
use aws_sdk_s3::Client as S3ClientSdk;
use crate::config::ServerConfig;

#[derive(Clone)]
pub struct S3Client {
    inner: S3ClientSdk,
    bucket: String,
}

impl S3Client {
    pub fn new(inner: S3ClientSdk, bucket: String) -> Self {
        S3Client { inner, bucket }
    }

    pub fn bucket(&self) -> &str {
        &self.bucket
    }

    pub fn client(&self) -> &S3ClientSdk {
        &self.inner
    }
}

pub async fn init_s3_client(config: &ServerConfig) -> Result<S3Client> {
    let s3_config = if let Some(endpoint) = &config.aws_s3_endpoint {
        aws_sdk_s3::config::Builder::new()
            .endpoint_url(endpoint.clone())
            .build()
    } else {
        let aws_config = aws_config::from_env()
            .region(aws_sdk_s3::config::Region::new(config.aws_region.clone()))
            .load()
            .await;

        aws_sdk_s3::config::Builder::from(&aws_config).build()
    };

    let client = S3ClientSdk::from_conf(s3_config);
    Ok(S3Client::new(client, config.aws_s3_bucket.clone()))
}
