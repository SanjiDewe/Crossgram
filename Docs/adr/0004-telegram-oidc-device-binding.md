# ADR 0004: Telegram OIDC identity and device binding

- Status: Accepted
- Date: 2026-11-29

## Context

Sanovabase must prove control of a Telegram account without accepting a numeric
Telegram user ID supplied by an untrusted client. It must also enforce one active
Sanovabase device per verified account, while keeping TDLib credentials and its
local database entirely off the backend.

Telegram's current official login documentation defines OpenID Connect
Authorization Code Flow, recommends PKCE S256, publishes a JWKS endpoint, and
requires verification of signature, issuer, audience, and expiry. The `openid`
and `profile` claims include an immutable OIDC `sub` and numeric Telegram `id`.

Source: <https://core.telegram.org/bots/telegram-login>

## Decision

- Use Telegram OIDC Authorization Code Flow with PKCE S256.
- Perform code exchange server-side using HTTP Basic client authentication.
- Pin the initially supported ID-token algorithm to Telegram's default RS256.
- Verify signature using the JWKS key selected by `kid`, then verify `iss`, `aud`,
  `exp`, `iat`, `sub`, and `id`.
- Persist both OIDC `sub` and numeric Telegram `id` as unique identity metadata.
  Reject any later request that maps either value to another account.
- Never accept a client-provided numeric Telegram ID as proof of identity.
- After OIDC verification, issue a short-lived, single-use Ed25519 challenge for
  the installation public key. Store only the nonce hash.
- Consume the signed challenge and replace the prior active device in one
  database transaction.
- Require the client to compare the OIDC Telegram identity with TDLib `getMe`
  locally. The backend cannot independently prove that local comparison; this is
  an explicitly documented residual risk from a modified client.
- Internal access tokens are short-lived EdDSA JWTs bound to the verified user,
  app session, active device binding, and Device Key thumbprint.
- Refresh tokens are opaque random values; only SHA-256 hashes are persisted.
  Every use rotates the credential, while spent records remain as replay evidence.
  Reuse of a spent credential revokes the complete app-session token family.
- Protected requests require a Device Key-signed proof containing method, target,
  access-token hash, session ID, issuance time, and unique JTI. Only the JTI hash
  is persisted for replay detection.
- Logout revokes the app session and refresh family. Replacing an active device
  revokes app sessions attached to the old binding.

## Consequences

- A profile claim cannot silently reassign an existing OIDC subject or Telegram
  account.
- A stolen authorization response alone is insufficient without the PKCE verifier;
  a completed OIDC exchange alone is insufficient without the installation key.
- Changing the BotFather signing algorithm requires an explicit implementation
  and security review; algorithms are not inferred from an unverified JWT header.
- BotFather client credentials, registered callback URLs, and live Telegram
  network behavior remain deployment gates and are not represented by unit tests.
- Access-proof rows require bounded retention/cleanup based on the maximum proof
  replay window before production scale; no request payload is stored there.
