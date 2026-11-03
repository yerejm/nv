# 13 — Separate format compatibility from encryption policy

Track format epochs, key derivation and decoding as distinct compatibility boundaries.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 12](12-journal-recovery.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 14](14-external-file-reconciliation.md)

## Source route

**Read in order:** epoch constants in [NotationPrefs.h](../../Sources/Notes/Storage/NotationPrefs.h); `initWithCoder:`, `encodeWithCoder:`, `setPassphraseData:inKeychain:withIterations:`, `encryptDataInNewSession:`, `decryptAndVerifyData:` and `WALSessionKey` in [NotationPrefs.m](../../Sources/Notes/Storage/NotationPrefs.m); [NSData_transformations.m](../../Sources/Notes/Storage/Crypto/NSData_transformations.m); [NVArchive.h](../../Sources/Support/NVArchive.h); `upgradeDatabaseIfNecessary` and `upgradeToAuthenticatedFormat` in [NotationController.m](../../Sources/Notes/Storage/NotationController.m).

## How the code works

Track three separate choices: whether encryption is enabled, which storage epoch is written, and which PRF derived the passphrase key. Existing compatible databases keep their older format. New databases select epoch 5. An explicit upgrade saves a copy before switching the data format. A later passphrase change in that format uses SHA-256 derivation; an upgrade alone still needs the original key's derivation information.

For authenticated encrypted data, follow purpose-specific keys, AES encryption, the appended HMAC, verification before decryption, decompression and secure decoding. Trace the journal's independent record framing next. The outer archive's preferences/deletion metadata are outside the encrypted body payload. The unencrypted journal's built-in key does not provide secrecy.

Finish with legacy decoding boundaries and fixture provenance. Historical digests and IDEA code support old data; their presence does not identify the active algorithm for newly encrypted databases. Preserve serialized class names and historical field layouts when changing the source.

## Checkpoint

Explain why secure coding, encryption and authentication solve different problems, and why retaining a backup of an old format has a user-visible consequence.

**Expected explanation:** Secure coding restricts which archived classes may be instantiated. Encryption protects the encrypted payload's confidentiality. Authentication detects changes to protected bytes before decoding them. None implies the other two. A copy retained before an upgrade still uses its previous format and protection; upgrading the active database does not rewrite that copy or retroactively change the key derivation used for an existing passphrase.

**Read alongside:** [CryptoCompatibilityTests](../../Tests/Notes/Storage/Crypto/CryptoCompatibilityTests.m), [fixture provenance](../../Tests/Fixtures/README.md) and the epoch/security tests in [NativeStorageTests](../../Tests/Notes/Storage/NativeStorageTests.m).

---

[Previous: 12](12-journal-recovery.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 14](14-external-file-reconciliation.md)
