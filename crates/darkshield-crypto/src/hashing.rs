use darkshield_types::error::Result;
use sodiumoxide::crypto::hash::sha256;

pub fn hash_content(data: &[u8]) -> Result<String> {
    let hash_result = sha256::hash(data);
    Ok(hex::encode(hash_result.as_ref()))
}

pub fn verify_hash(data: &[u8], expected_hash: &str) -> Result<bool> {
    let computed_hash = hash_content(data)?;
    Ok(computed_hash == expected_hash)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_hash_consistency() {
        let data = b"test data";
        let hash1 = hash_content(data).expect("Failed to hash");
        let hash2 = hash_content(data).expect("Failed to hash");

        assert_eq!(hash1, hash2);
    }

    #[test]
    fn test_hash_differs_for_different_data() {
        let data1 = b"test data 1";
        let data2 = b"test data 2";

        let hash1 = hash_content(data1).expect("Failed to hash");
        let hash2 = hash_content(data2).expect("Failed to hash");

        assert_ne!(hash1, hash2);
    }

    #[test]
    fn test_verify_hash_valid() {
        let data = b"test data";
        let hash = hash_content(data).expect("Failed to hash");

        let is_valid = verify_hash(data, &hash).expect("Failed to verify");
        assert!(is_valid);
    }

    #[test]
    fn test_verify_hash_invalid() {
        let data = b"test data";
        let wrong_hash = "0000000000000000000000000000000000000000000000000000000000000000";

        let is_valid = verify_hash(data, wrong_hash).expect("Failed to verify");
        assert!(!is_valid);
    }
}
