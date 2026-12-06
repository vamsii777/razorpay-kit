# Security Policy

## Supported Versions

Security fixes and advisories are provided for the following versions of RazorpayKit:

| Version | Supported |
| ------- | --------- |
| `1.x`   | Yes       |
| `0.x`   | No        |

## Reporting a Vulnerability

**Please do not report security vulnerabilities through public GitHub issues, discussions, or pull requests.**

Instead, report vulnerabilities privately using **GitHub Security Advisories**:

- [Report a vulnerability privately](https://github.com/vamsii777/razorpay-kit/security/advisories/new)

Please include as much of the following information as possible to help us triage and reproduce the issue quickly:

- A description of the vulnerability and its potential impact.
- Affected RazorpayKit version(s), Swift toolchain version, and platform (macOS/Linux/iOS).
- Step-by-step reproduction instructions or a minimal proof-of-concept.
- Any suggested remediation or mitigation, if you have one.

### Response Timeline

- **Acknowledgement:** Within 3 business days of receiving a report.
- **Triage & Assessment:** Within 7 business days, including severity classification and an estimated timeline for a fix.
- **Disclosure:** Once a fix is verified and released, we will publish a GitHub Security Advisory and credit the reporter (unless anonymity is requested).

## Security Model

RazorpayKit is designed to handle payment credentials, webhook payloads, and API requests safely by default:

- **HTTPS-only transport:** All requests to the Razorpay API use HTTPS. Plaintext HTTP endpoints are rejected so API credentials and payment data are never transmitted unencrypted.
- **Constant-time HMAC-SHA256 verification:** Webhook signatures (`X-Razorpay-Signature`), Checkout signatures, and Payment Link signatures are verified using `swift-crypto` constant-time HMAC-SHA256 comparison to prevent timing side-channel attacks.
- **Secret redaction:** API keys, API secrets, and webhook secrets are redacted from `CustomStringConvertible`, `CustomDebugStringConvertible`, and `Mirror` (`CustomReflectable`) outputs to prevent accidental leakage in logs, crash reports, or debugger dumps.
- **CRLF-safe multipart uploads:** Multipart form-data boundaries, field names, filenames, and headers are validated/sanitized against CR/LF (`\r`, `\n`) injection to prevent header smuggling.
- **Safe query encoding:** Query parameters are percent-encoded and deterministically sorted before being appended to request URLs.
- **Zero live-credential test suite:** Unit tests run exclusively against an injectable `RazorpayTransport` (`MockTransport`) and never require or transmit real Razorpay credentials.
