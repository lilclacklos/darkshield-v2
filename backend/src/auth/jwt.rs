use jsonwebtoken::{decode, encode, DecodingKey, EncodingKey, Header, Validation};
use serde::{Deserialize, Serialize};
use std::time::{Duration, SystemTime, UNIX_EPOCH};
use uuid::Uuid;

#[derive(Debug, Serialize, Deserialize)]
pub struct Claims {
    pub sub: String,        // Subject (user ID)
    pub device_id: String,  // Device ID
    pub exp: usize,         // Expiration time
    pub iat: usize,         // Issued at
    pub jti: String,        // JWT ID
    pub scope: String,      // Scope/permissions
}

pub struct JwtService {
    encoding_key: EncodingKey,
    decoding_key: DecodingKey,
    validation: Validation,
}

impl JwtService {
    pub fn new(secret: &str) -> Self {
        let encoding_key = EncodingKey::from_secret(secret.as_ref());
        let decoding_key = DecodingKey::from_secret(secret.as_ref());
        
        let mut validation = Validation::default();
        validation.validate_exp = true;
        validation.validate_iat = true;
        validation.leeway = 60; // 60 seconds leeway

        JwtService {
            encoding_key,
            decoding_key,
            validation,
        }
    }

    pub fn generate_access_token(
        &self,
        user_id: &str,
        device_id: &str,
    ) -> Result<String, jsonwebtoken::errors::Error> {
        let now = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_secs() as usize;

        let exp = now + 3600; // 1 hour expiration

        let claims = Claims {
            sub: user_id.to_string(),
            device_id: device_id.to_string(),
            exp,
            iat: now,
            jti: Uuid::new_v4().to_string(),
            scope: "read write".to_string(),
        };

        encode(&Header::default(), &claims, &self.encoding_key)
    }

    pub fn generate_refresh_token(
        &self,
        user_id: &str,
        device_id: &str,
    ) -> Result<String, jsonwebtoken::errors::Error> {
        let now = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_secs() as usize;

        let exp = now + 86400 * 30; // 30 days expiration

        let claims = Claims {
            sub: user_id.to_string(),
            device_id: device_id.to_string(),
            exp,
            iat: now,
            jti: Uuid::new_v4().to_string(),
            scope: "refresh".to_string(),
        };

        encode(&Header::default(), &claims, &self.encoding_key)
    }

    pub fn validate_token(&self, token: &str) -> Result<Claims, jsonwebtoken::errors::Error> {
        let token_data = decode::<Claims>(token, &self.decoding_key, &self.validation)?;
        Ok(token_data.claims)
    }

    pub fn validate_refresh_token(&self, token: &str) -> Result<Claims, jsonwebtoken::errors::Error> {
        let mut validation = self.validation.clone();
        validation.validate_exp = true;
        validation.validate_iat = true;

        let token_data = decode::<Claims>(token, &self.decoding_key, &validation)?;
        
        // Ensure this is a refresh token
        if token_data.claims.scope != "refresh" {
            return Err(jsonwebtoken::errors::Error::from(jsonwebtoken::errors::ErrorKind::InvalidToken));
        }

        Ok(token_data.claims)
    }
}