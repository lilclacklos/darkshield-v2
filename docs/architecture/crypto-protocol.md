# Cryptographic Protocol Specification

## Key Hierarchy
| Layer | Purpose | Storage | Rotation |
| --- | --- | --- | --- |
| **Identity Key (IK)** | Long-term Ed25519 key pair used for account identity & signatures | Secure enclave / OS keystore; never leaves device | Only refreshed on secure seed recovery or compromise |
| **Signed Pre-Key (SPK)** | Curve25519 key authenticated by IK for X3DH | Local cache + published (signed + encrypted) to registry | 7-day rotation, overlap by 24h |
| **One-Time Pre-Keys (OPK)** | Ephemeral Curve25519 keys for initial sessions | Generated in batches of 100, uploaded blinded | Deleted immediately after consumption |
| **Root Keys** | Chain keys for Double Ratchet per conversation | Stored in encrypted session DB | Ratchet after every message or 12h idle |
| **Message Keys** | Symmetric keys for individual messages | Derived on demand, zeroed after use | Single-use |
| **Attachment Keys** | Random 256-bit values for large payloads | Stored in message headers (encrypted) | Single-use |

SECURITY-NOTE: Clients must refuse to start sessions if the peer publishes unsigned or expired pre-keys—even if the server insists they are valid.

## X3DH Handshake Flow
1. **Identity Exchange:** Alice obtains Bob's IK fingerprint out-of-band (QR code / safety words).
2. **Pre-key Retrieval:** Alice fetches Bob's SPK, latest OPK, and identity bundle from the registry via authenticated channel.
3. **Key Agreement:**
   - DH1 = DH(Alice IK, Bob SPK)
   - DH2 = DH(Alice EK, Bob IK) using Alice's ephemeral Curve25519 key (EK)
   - DH3 = DH(Alice EK, Bob SPK)
   - DH4 = DH(Alice EK, Bob OPK) when available
4. **KDF Derivation:** Salt = transcript hash; HKDF(DH1 || DH2 || DH3 || DH4, context) → RootKey₀ + ChainKey₀.
5. **Authentication:** Alice signs the initial pre-key message with her IK and includes a MAC over headers. Bob verifies signatures and attestations before responding.
6. **Session Creation:** Both parties initialize Double Ratchet state with RootKey₀ and ChainKey₀.

SECURITY-TODO: Evaluate hybrid (Curve25519 + Kyber) pre-keys once PQ-safe mobile libraries are stable.

## Double Ratchet Operation
- **Sending:**
  1. Advance Diffie-Hellman ratchet when receiving a new remote public key.
  2. Derive new root key + sending chain key via HKDF.
  3. Derive message key, encrypt plaintext with XChaCha20-Poly1305, include header containing ratchet public key, message number, and previous chain length.
- **Receiving:**
  1. Detect skipped message numbers; derive and cache skipped message keys with bounded window (e.g., 2,000).
  2. If header contains new public key, perform DH ratchet before chain derivations.
  3. Verify ciphertext authenticity; discard duplicates.
- **Out-of-Order Handling:** Store skipped message keys in secure cache keyed by conversation ID.
- **Multi-Device:** Each device pair maintains independent ratchet states. Sender replicates ciphertext per device using device-specific sending chains.

SECURITY-NOTE: Clients must wipe message keys after decryption; persistence beyond RAM violates forward secrecy guarantees.

## Device Key Lifecycle
| Stage | Description | Controls |
| --- | --- | --- |
| **Provisioning** | New device derives IK from secure seed, generates SPK/OPKs, and performs remote attestation | Hardware-backed key storage, user approval with biometric/PIN |
| **Linking** | Primary device issues short-lived capability token authorizing registry to add the secondary device | Mutual QR scan, cross-signing of device certificates |
| **Rotation** | Automatic SPK refresh every 7 days, IK rotation only during recovery | Overlapping validity, publish via transparency log |
| **Revocation** | Lost device flagged in registry; future deliveries excluded, outstanding sessions send "device revoked" alert | Server-signed revocation entry, client consensus to finalize |
| **Decommission** | Device securely wipes local secrets and posts signed farewell event | Remote command requires user confirmation |

SECURITY-TODO: Implement witness cosigning (key transparency gossip) before enabling automatic device linking.

## Secure Seed Recovery
1. **Seed Material:** 256-bit master seed generated during initial account creation.
2. **Sharding:** Seed split using Shamir's Secret Sharing (k=2, n=5) across: user-chosen passphrase vault, hardware token, printed recovery kit, and optional custodians.
3. **Recovery Workflow:**
   - User authenticates with recovery service using passphrase + hardware token.
   - Service reconstructs seed client-side within a secure enclave and re-derives IK/SPK.
   - New device publishes recovery event signed by reconstructed IK; other devices verify consistency.
4. **Rate Limiting:** Recovery attempts require 24h cooling-off period and global notification to all linked devices.

SECURITY-NOTE: Never store full seed server-side; all fragments are encrypted with recipient public keys and labeled with decoy identifiers.

## Transport Security (QUIC & TCP+TLS 1.3)
- **Cipher Suites:** TLS_AES_256_GCM_SHA384 preferred; ChaCha20-Poly1305 for mobile hardware lacking AES acceleration.
- **Mutual Authentication:** Clients present short-lived certificates tied to device attestations; servers present ACME-issued certs anchored to DarkShield root.
- **Session Resumption:** QUIC 0-RTT disabled by default to prevent replay; TCP uses session tickets bound to client IP + token to mitigate capture.
- **Channel Bindings:** Exported Key Material (EKM) binds transport to application tokens, preventing token replay over separate channels.
- **Fallback:** If QUIC blocked, clients tunnel TLS 1.3 over TCP with identical ALPNs to evade protocol discrimination.
- **Padding & Cover:** Transports inject padding frames and timed keepalives to avoid visible traffic patterns.

SECURITY-TODO: Add PQ-hybrid TLS key schedules (e.g., X25519+Kyber768) once standardized cipher suites are broadly supported.
