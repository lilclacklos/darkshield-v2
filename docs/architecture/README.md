# DarkShield Security Architecture Package

This package captures the foundational security architecture for the DarkShield messenger. It is intended to guide backend, client, and infrastructure teams while providing a baseline for future hardening.

| Document | Purpose |
| --- | --- |
| [`overview.md`](./overview.md) | High-level component architecture, trust boundaries, and deployment assumptions. |
| [`threat-model.md`](./threat-model.md) | STRIDE-based analysis with mitigations, zero-knowledge guarantees, and metadata-minimization techniques. |
| [`crypto-protocol.md`](./crypto-protocol.md) | Detailed cryptographic protocol flows for X3DH, Double Ratchet, key lifecycle, seed recovery, and transport security. |
| [`data-flows.md`](./data-flows.md) | Annotated sequence diagrams for registration, messaging, and multi-device synchronization. |

## Usage

1. Start with `overview.md` to understand the moving parts and deployment topology.
2. Consult `threat-model.md` when implementing features that touch authenticated state, metadata, or transport tuning.
3. Implement cryptographic logic strictly according to `crypto-protocol.md`—deviations require a formal security review.
4. Reference `data-flows.md` diagrams when building client/server interactions or instrumentation.

SECURITY-NOTE: This package is the minimum viable baseline. Any future change to authentication, transport, or storage **must** be reflected here before implementation to avoid architectural drift.
