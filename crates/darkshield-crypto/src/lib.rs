pub mod key_agreement;
pub mod encryption;
pub mod hashing;

pub use key_agreement::{KeyAgreement, KeyPair};
pub use encryption::{encrypt_message, decrypt_message};
pub use hashing::{hash_content, verify_hash};

use darkshield_types::error::{DarkShieldError, Result};

pub fn initialize_libsodium() -> Result<()> {
    if unsafe { libsodium_sys::sodium_init() } < 0 {
        return Err(DarkShieldError::CryptoError(
            "Failed to initialize libsodium".to_string(),
        ));
    }
    Ok(())
}
