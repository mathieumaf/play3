# Security

Report a vulnerability privately through [GitHub Security Advisories](https://github.com/mathieumaf/play3/security/advisories/new). Include the affected commit, macOS version, reproduction steps and impact. Omit credentials and personal data.

The [threat model](docs/security/threat-model.md) covers the app and its build pipeline. Keep the app sandboxed, launch silent and PR checks isolated from release credentials. Report unexpected data access, transmission, privilege changes or compromised builds. Prioritize code execution, sensitive data exposure and signing key compromise.

Play3 has no published binary yet. Use ordinary issues for playback quality and feature requests without security impact.
