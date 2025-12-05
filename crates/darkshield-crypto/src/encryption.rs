use darkshield_types::error::{DarkShieldError, Result};
use sodiumoxide::crypto::box_::PublicKey;
use sodiumoxide::crypto::box_::SecretKey;
use sodiumoxide::crypto::box_;

pub fn encrypt_message(
    plaintext: &[u8],
    recipient_public_key: &[u8],
    sender_secret_key: &[u8],
) -> Result<(Vec<u8>, Vec<u8>)> {
    let recipient_pk = PublicKey::from_slice(recipient_public_key)
        .ok_or_else(|| DarkShieldError::CryptoError("Invalid recipient public key".to_string()))?;

    let sender_sk = SecretKey::from_slice(sender_secret_key)
        .ok_or_else(|| DarkShieldError::CryptoError("Invalid sender secret key".to_string()))?;

    let nonce = box_::gen_nonce();
    let ciphertext = box_::seal(plaintext, &nonce, &recipient_pk, &sender_sk);

    Ok((ciphertext, nonce.as_ref().to_vec()))
}

pub fn decrypt_message(
    ciphertext: &[u8],
    nonce: &[u8],
    sender_public_key: &[u8],
    recipient_secret_key: &[u8],
) -> Result<Vec<u8>> {
    let sender_pk = PublicKey::from_slice(sender_public_key)
        .ok_or_else(|| DarkShieldError::CryptoError("Invalid sender public key".to_string()))?;

    let recipient_sk = SecretKey::from_slice(recipient_secret_key)
        .ok_or_else(|| DarkShieldError::CryptoError("Invalid recipient secret key".to_string()))?;

    let nonce_bytes = box_::Nonce::from_slice(nonce)
        .ok_or_else(|| DarkShieldError::CryptoError("Invalid nonce".to_string()))?;

    box_::open(ciphertext, &nonce_bytes, &sender_pk, &recipient_sk)
        .map_err(|_| DarkShieldError::CryptoError("Message decryption failed".to_string()))
}

#[cfg(test)]
mod tests {
    use super::*;
    use sodiumoxide::crypto::box_;

    #[test]
    fn test_encrypt_decrypt_roundtrip() {
        let (pk1, sk1) = box_::gen_keypair();
        let (pk2, sk2) = box_::gen_keypair();

        let plaintext = b"Hello, World!";

        let (ciphertext, nonce) = encrypt_message(plaintext, pk2.as_ref(), sk1.as_ref())
            .expect("Encryption failed");

        let decrypted = decrypt_message(&ciphertext, &nonce, pk1.as_ref(), sk2.as_ref())
            .expect("Decryption failed");

        assert_eq!(plaintext, &decrypted[..]);
    }

    #[test]
    fn test_invalid_public_key() {
        let (_pk, sk) = box_::gen_keypair();
        let plaintext = b"test";
        let invalid_pk = vec![0u8; 16];

        let result = encrypt_message(plaintext, &invalid_pk, sk.as_ref());
        assert!(result.is_err());
    }
}
