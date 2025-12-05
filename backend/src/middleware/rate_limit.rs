use axum::{
    extract::{Request, State},
    http::StatusCode,
    middleware::Next,
    response::Response,
};
use darkshield::error::Error;
use governor::{clock::DefaultClock, middleware::NoOpMiddleware, state::InMemoryState, Jitter, Quota, RateLimiter};
use std::{
    num::NonZeroU32,
    sync::Arc,
    time::{Duration, Instant},
};

pub struct RateLimitMiddleware {
    limiter: Arc<RateLimiter<String, InMemoryState, DefaultClock>>,
}

impl RateLimitMiddleware {
    pub fn new(requests: u32, window_seconds: u64) -> Self {
        let quota = Quota::per_second(NonZeroU32::new(requests).unwrap())
            .allow_burst(NonZeroU32::new(requests).unwrap())
            .period(Duration::from_secs(window_seconds));

        let limiter = Arc::new(RateLimiter::direct(quota));

        RateLimitMiddleware { limiter }
    }
}

pub async fn rate_limit_middleware(
    request: Request,
    next: Next,
) -> Result<Response, Error> {
    // Extract client identifier (IP address for now)
    let client_ip = extract_client_ip(&request);
    
    // Get rate limiter from request extensions or create default
    let limiter = request
        .extensions()
        .get::<Arc<RateLimiter<String, InMemoryState, DefaultClock>>>()
        .cloned()
        .unwrap_or_else(|| {
            // Default rate limiter if not set
            let quota = Quota::per_second(NonZeroU32::new(10).unwrap());
            Arc::new(RateLimiter::direct(quota))
        });

    // Check rate limit
    match limiter.check_key(&client_ip) {
        Ok(_) => {
            // Request allowed, continue
            let response = next.run(request).await;
            Ok(response)
        }
        Err(_) => {
            // Rate limit exceeded
            Err(Error::RateLimit)
        }
    }
}

fn extract_client_ip(request: &Request) -> String {
    // Try to get IP from various headers
    let headers = request.headers();
    
    // Check for X-Forwarded-For header
    if let Some(forwarded) = headers.get("x-forwarded-for") {
        if let Ok(forwarded_str) = forwarded.to_str() {
            // Take the first IP in the list
            if let Some(first_ip) = forwarded_str.split(',').next() {
                return first_ip.trim().to_string();
            }
        }
    }
    
    // Check for X-Real-IP header
    if let Some(real_ip) = headers.get("x-real-ip") {
        if let Ok(real_ip_str) = real_ip.to_str() {
            return real_ip_str.to_string();
        }
    }
    
    // Fallback to remote address
    "unknown".to_string()
}