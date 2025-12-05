# Data & Sequence Flows

All diagrams use Mermaid syntax and can be previewed with any Markdown renderer that supports Mermaid.

## 1. Device Registration & Bootstrap
```mermaid
sequenceDiagram
    autonumber
    participant U as User Device
    participant A as API Edge (QUIC/TLS1.3)
    participant R as Auth & Device Registry
    participant K as Key Service Vault

    U->>U: Generate IK, SPK, OPK batch inside secure enclave
    U->>A: Attested enrollment request + signed metadata bundle
    A->>R: Forward request (stateless) + rate-limit token
    R->>R: Verify attestation, validate SPK signature, reserve device ID
    R->>K: Store encrypted pre-key bundle (zero-knowledge envelope)
    K-->>R: Ack (no plaintext exposure)
    R-->>A: Issue short-lived bootstrap token (PASETO) + transparency log entry
    A-->>U: Deliver token + blinded device fingerprint
    U->>U: Display safety number for out-of-band verification
```
**Notes**
- Enrollment payloads padded to 4 KB to hide device class.
- Bootstrap tokens expire in 5 minutes and require confirmation from an existing device when linking.
- SECURITY-TODO: Require multi-party approval for administrator-triggered device resets.

## 2. Message Send & Receive
```mermaid
sequenceDiagram
    autonumber
    participant S as Sender Device
    participant A as API Edge
    participant Q as Message Queue
    participant R as Recipient Device

    S->>S: Advance Double Ratchet, derive message key
    S->>A: Post padded ciphertext envelope + cover packets via QUIC
    A->>Q: Attach stateless auth context, enqueue to per-device channel
    Q-->>A: Ack + constant-rate keepalive
    par Delivery to R
        Q->>R: Push ciphertext (batched); include queue-level MAC
        R->>R: Resolve skipped keys, decrypt, render message
    and Receipts to S
        R->>Q: Encrypted delivery receipt with per-message signature
        Q->>S: Relay receipt inside same cover schedule
        S->>S: Update UI, discard message keys
    end
```
**Notes**
- Envelopes fixed at 1 KB multiples; attachments referenced via object IDs only.
- Dummy traffic continues even when no real messages exist to obfuscate flow control.
- SECURITY-NOTE: Receipt spam is throttled per sender to limit metadata amplification attacks.

## 3. Multi-Device Synchronization
```mermaid
sequenceDiagram
    autonumber
    participant P as Primary Device
    participant S1 as Secondary Device
    participant SD as State Distributor
    participant Q1 as Queue (Primary)
    participant Q2 as Queue (Secondary)

    P->>SD: Publish shared state diff (settings, read markers) encrypted with group key
    SD->>Q1: Store diff for primary history
    SD->>Q2: Fan-out diff to secondary queue with same cover window
    Q2->>S1: Deliver diff; S1 verifies signature from P
    S1->>S1: Apply diff, update ratchet positions as needed
    S1-->>SD: Ack via signed state vector
    SD-->>P: Forward ack so P can garbage-collect old state entries
```
**Notes**
- Per-device queues prevent replay across devices; diffs include monotonic counters.
- Shared state group key rotated whenever devices are added/removed.
- SECURITY-TODO: Add secondary-to-secondary gossip channel to reduce dependence on SD availability during outages.
