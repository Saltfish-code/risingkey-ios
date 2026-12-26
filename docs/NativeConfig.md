# NativeConfig credential decision

**Recommendation.** Keep the active protocol values unchanged for the limited testing of 0.15 (build 19). Limit source and IPA access to trusted testers. Before wider distribution, confirm ownership and revocation options with the service operator. Treat any value shipped to a client as recoverable.

## What depends on these values

- In `ios-spike/RisingKeyAPI.swift`, `sendVCode` and `quickLogin` encrypt the phone number using `capiAesKey`. Both `loginForm` and `capi` use the app identifier `capiAppKey` in the request and sign request metadata with `capiHmacKey`. Changing these locally can break SMS, login and subsequent API calls.
- `authorPost` uses `authorSecret` to encrypt JSON, sign requests and check a response signature when supplied. No Swift caller was found in this snapshot. The SMS login path does not call it. Preserve the helper pending a decision on that integration.
- The declarations `capiPrivateKey` and `acpSalt` are absent from `ios-spike/NativeConfig.swift`. The build runs `Tests/NativeConfigChecks.sh` to check for those names in that file. Their names alone do not establish their privileges or validity. Removal does not revoke them or erase existing copies.

The slider and SMS request are implemented. SMS delivery, login, token exchange and vehicle listing still require live verification. Login does not grant vehicle control.

## Exposure and options

A private repository limits readership. Anyone with source access, a clone or access to a checkout on a runner can still copy literals. Old revisions and downloaded artifacts can outlive changes to access or retention. The local workflow requests 30 days of IPA retention. Actual artifact availability and repository visibility are unverified. An unsigned IPA can be unpacked without installing it. Used constants may be recovered from the executable or at runtime. Signing does not provide secrecy. See [OWASP guidance on embedded keys](https://mas.owasp.org/MASTG-TEST-0214/).

Possession may allow someone to imitate client signatures or read captured application payloads protected with the same keys. This alone does not establish account access or vehicle authorization.

1. **Keep temporarily** if the operator requires shared client values and access remains limited. Review existing readers and artifacts. Avoid copying values into logs, Issues or fixtures.
2. **Inject at build time** to reduce exposure in future source snapshots. Provision protected CI secrets and an ignored local equivalent first. Generate configuration without echoing inputs, fail on missing values and exclude generated source from reports. Verify SMS, quick login, token exchange and vehicle listing before removing literals. Injection still ships usable material and leaves history intact.
3. **Rotate with the issuer** if exposure is suspected or an owner-controlled credential was committed. Confirm who controls each value, provision replacements, test during an overlap window if supported, then revoke old values and verify rejection. Coordinate older client updates. For vendor-controlled values request a supported replacement from the vendor. If a credential must remain confidential, move its privileged operation to a trusted service where the protocol permits.
