# DarkShield System Architecture Overview

## Objectives and Assumptions
- Provide private, censorship-resistant messaging with usability parity across mobile, desktop, and web clients.
- Treat the backend as untrusted for message content; confidentiality and authenticity are enforced end-to-end.
- All long-term secrets originate on client devices. Servers only handle encrypted payloads and minimal metadata.
- Device and account provisioning rely on hardware-backed secure enclaves when available.
- SECURITY-NOTE: Out-of-band identity verification (QR scan, safety numbers) is required before trusting a contact or device pairing event.

## Component Topology
```mermaid
graph TD
  subgraph Clients
    M[Mobile App]
    D[Desktop App]
    W[Web Client]
  end
  subgraph Core Services
    API[Access/API Edge]
    AS[Auth & Device Registry]
    MQ[Message Queue]
    SD[State Distributor]
  end
  subgraph Storage
    KS[(Key Service Vault)]
    MS[(Metadata Store)]
    OS[(Object Storage)]
  end
  subgraph Transports
    QUIC[QUIC Gateway]
    TCP[TCP+TLS1.3 Proxy]
  end

  M -->|QUIC/TLS1.3| API
  D -->|QUIC/TLS1.3| API
  W -->|WebTransport/TLS1.3| API
  API --> AS
  API --> MQ
  MQ --> SD
  SD --> OS
  SD --> MS
  AS --> KS
  API -.-> QUIC
  API -.-> TCP
```

### Clients
- Maintain identity keys, signed pre-keys, and Double Ratchet state per conversation.
- Batch, pad, and delay outbound traffic to resist metadata correlation.
- Coordinate multi-device sync via per-device queues and share-group keys.

### Access/API Edge
- Terminates QUIC or TCP+TLS1.3 connections and enforces rate limits, DoS filters, and token validation.
- Stateless design—relies on encrypted tokens (PASETO) carrying authorization context.

### Auth & Device Registry
- Stores blinded identity fingerprints, device attestations, and revocation lists.
- Issues short-lived auth tokens after verifying hardware-backed proofs.
- SECURITY-TODO: Integrate transparency logs for device registrations to expose malicious server-side deletions.

### Message Queue & State Distributor
- MQ provides ordered, encrypted fan-out channels per conversation/device.
- SD orchestrates delivery, applying cover traffic/dummy envelopes to maintain constant-rate queues.

### Storage
- **Key Service Vault (KS):** Holds only encrypted blobs (sealed by client-derived wrap keys). Zero-knowledge design ensures the server lacks plaintext access.
- **Metadata Store (MS):** Contains padded, salted routing hints and delivery receipts. Indexed by keyed hashes to prevent linkage.
- **Object Storage (OS):** Persists large attachments already encrypted with per-object keys stored alongside message headers.

### Transports
- Preferred: QUIC with TLS 1.3 and post-quantum hybrid key schedules when available.
- Fallback: TCP+TLS 1.3 with identical cipher suites and ALPN negotiation.
- All transports support indistinguishable keepalives and adaptive cover traffic to mask user presence.

## Trust Boundaries
1. **Client Boundary:** Secrets never leave device secure storage unencrypted; all serialization uses deterministic AEAD for tamper evidence.
2. **Edge Boundary:** API edge can see IP-level metadata but not message bodies or relationship graphs.
3. **Service Boundary:** Internal services operate on ciphertext and opaque identifiers only.
4. **Storage Boundary:** Data at rest is encrypted twice (client-side envelope + server-side disk encryption) with separate key custodians.

## Operational Considerations
- Continuous integrity monitoring via signed telemetry envelopes to detect replay or injection attempts.
- Deterministic build pipelines for client binaries; reproducible builds allow third-party verification.
- SECURITY-TODO: Formalize incident response runbooks for key-compromise events and cross-device desynchronization scenarios.
