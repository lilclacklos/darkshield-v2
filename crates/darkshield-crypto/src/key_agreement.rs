use darkshield_types::error::{DarkShieldError, Result};
use sodiumoxide::crypto::box_::{self, PublicKey, SecretKey};

pub struct KeyPair {
    pub public_key: PublicKey,
    pub secret_key: SecretKey,
}

impl KeyPair {
    pub fn generate() -> Result<Self> {
        let (pk, sk) = box_::gen_keypair();
        Ok(KeyPair {
            public_key: pk,
            secret_key: sk,
        })
    }

    pub fn public_key_bytes(&self) -> Vec<u8> {
        self.public_key.as_ref().to_vec()
    }

    pub fn secret_key_bytes(&self) -> Vec<u8> {
        self.secret_key.as_ref().to_vec()
    }
}

pub struct KeyAgreement;

impl KeyAgreement {
    pub fn generate_keypair() -> Result<KeyPair> {
        KeyPair::generate()
    }

    pub fn perform_key_agreement(
        their_public_key: &[u8],
        our_secret_key: &[u8],
    ) -> Result<Vec<u8>> {
        let their_pk = PublicKey::from_slice(their_public_key)
            .ok_or_else(|| DarkShieldError::CryptoError("Invalid public key".to_string()))?;

        let our_sk = SecretKey::from_slice(our_secret_key)
            .ok_or_else(|| DarkShieldError::CryptoError("Invalid secret key".to_string()))?;

        Ok(box_::precompute(&their_pk, &our_sk).as_ref().to_vec())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_keypair_generation() {
        let _kp = KeyPair::generate().expect("Failed to generate keypair");
    }

    #[test]
    fn test_keypair_bytes() {
        let kp = KeyPair::generate().expect("Failed to generate keypair");
        let pk_bytes = kp.public_key_bytes();
        let sk_bytes = kp.secret_key_bytes();

        assert_eq!(pk_bytes.len(), 32);
        assert_eq!(sk_bytes.len(), 32);
    }

    #[test]
    fn test_key_agreement() {
        let kp1 = KeyPair::generate().expect("Failed to generate keypair 1");
        let kp2 = KeyPair::generate().expect("Failed to generate keypair 2");

        let pk1_bytes = kp1.public_key_bytes();
        let sk2_bytes = kp2.secret_key_bytes();

        let shared_secret = KeyAgreement::perform_key_agreement(&pk1_bytes, &sk2_bytes)
            .expect("Failed to perform key agreement");

        assert_eq!(shared_secret.len(), 32);
    }
}
