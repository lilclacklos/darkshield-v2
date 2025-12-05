# STRIDE Threat Model for DarkShield

## Methodology
- **Framework:** STRIDE over primary trust boundaries (clients, edge, core services, storage) with emphasis on cryptographic state machines.
- **Assets:** Identity key pairs, per-conversation Double Ratchet state, device attestations, metadata/routing information, encrypted content blobs, secure seed backups.
- **Security Posture:** Assume any backend component can be compromised; clients and secure enclaves are the ultimate roots of trust.
- **Adversaries:** Network observers, malicious insiders, compromised infrastructure, coercive nation-state actors, and malicious users.

## Threat Surfaces and Mitigations
| STRIDE | Representative Threat | Surface / Boundary | Mitigations | Residual Risk |
| --- | --- | --- | --- | --- |
| **Spoofing** | Impersonation of a legitimate device during registration | Client ↔ Auth Registry | X3DH with hardware-bound identity keys, WebAuthn/TEE attestation, short-lived bootstrap tokens, out-of-band safety word comparison | Compromised hardware roots can still mislead users; requires user vigilance. |
| **Tampering** | Alteration of queued ciphertext envelopes | API / MQ | AEAD (XChaCha20-Poly1305) with per-message AD, queue-level MACs, append-only logs | Long-term key compromise could allow tampering until ratchet advances. |
| **Repudiation** | User denies message authorship | Client ↔ Client | Per-message Ed25519 signatures over ciphertext headers, signed delivery receipts with client timestamps | Metadata redaction reduces audit detail; requires client-side log retention for disputes. |
| **Information Disclosure** | Metadata leakage through timing, size, or routing hints | Client ↔ Edge ↔ Storage | Fixed-size padded envelopes, batching windows, constant-rate dummy traffic, keyed hashing of routing labels, encrypted user profiles | Side-channel leaks via IP/geolocation still possible; encourage Tor/VPN support. |
| **Denial of Service** | Targeted flooding of device queue or attachment storage | Edge/API & Storage | QUIC stateless retry, SYN cookies, per-device rate limits, priority lanes for verified contacts, auto-scaling queues | Large botnets could still saturate global capacity; need further anomaly detection. |
| **Elevation of Privilege** | Compromised service gaining access to identity material | Core Services & Storage | Zero-knowledge storage (encrypted blobs sealed with client keys), strict RBAC + hardware security modules, split-key operations | Insider collusion with client compromise still high impact. |

## Zero-Knowledge Guarantees
1. **Encrypted-at-rest Blobs:** Servers store only ciphertext sealed with keys derived from user secrets; even DB admins lack plaintext access.
2. **Blind Identifiers:** Hashing with per-tenant secrets prevents correlating identities across services.
3. **Client-owned Authentication:** Access tokens encode capabilities signed by the client (PASETO public mode); servers verify but cannot mint.
4. **Auditability:** Deterministic builds and key transparency logs allow clients to verify server statements.

SECURITY-NOTE: Periodic third-party audits must confirm that no debugging pathways allow privileged operators to dump plaintext memory or logs.

## Metadata-Minimization Techniques
### Padding Strategy
- Messages normalized to a discrete set of sizes (1 KB step up to 32 KB, 1 MB for attachments) with deterministic padding removed post-decryption.
- Delivery receipts padded to constant 256 bytes to hide delivery states.

### Batching & Mixing
- Clients enqueue messages into 5-second windows; server mixes across conversations before dispatch.
- Outbound priority uses indistinguishable envelope headers so batching does not reveal urgency.

### Cover Traffic
- Each active device emits dummy packets based on a Poisson process, ensuring constant-rate flows even when idle.
- Edge nodes blend dummy and real packets before forwarding to MQ.

SECURITY-TODO: Explore adaptive padding driven by real-time network conditions to reduce overhead without weakening anonymity sets.

## Residual Risks & Open Items
- Compelled disclosure or client malware remains out of scope; rely on OS hardening and user education.
- Need red-team exercises simulating insider threats targeting metadata stores.
- Formal verification of the ratchet implementation is pending.

SECURITY-TODO: Build automated STRIDE regression tests that flag architecture docs when new components (e.g., backup services) are added without corresponding analysis.
