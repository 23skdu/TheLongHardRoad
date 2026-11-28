# Security Policy

## Supported Versions

Security fixes are applied directly to the `main` branch and published via
GitHub Pages.

| Version | Supported |
| ------- | --------- |
| `main` (`1.1.x`) | Yes |

## Reporting a Vulnerability

Please report suspected security vulnerabilities privately via GitHub Security
Advisories on the repository rather than opening a public issue. Include steps
to reproduce, affected file paths, and impact assessment.

## DevSecOps Controls

This repository enforces automated security checks on every pre-commit hook and
CI run (`make check`):

- **Runtime I/O hardening:** `SceneManager` restricts loads to
  `res://scenes/*.tscn`; `SaveData` and `SettingsStore` enforce `user://`
  containment, bounded file reads, SHA-256 save integrity, and strict value
  clamping.
- **Zero dynamic execution sinks:** `scripts/check_security.py` blocks
  `OS.execute`, `OS.shell_open`, `Expression.new`, `str_to_var`,
  `bytes_to_var_with_objects`, `JavaScriptBridge.eval`, `shell=True`, `eval`,
  `exec`, `pickle.load`, and wildcard network binds.
- **Supply-chain pinning:** GitHub Actions are pinned to 40-char commit SHAs
  with `persist-credentials: false`, least-privilege job permissions, and job
  timeouts. External downloads (`GUT`, Godot export templates, and
  `coi-serviceworker.js`) are verified with SHA-256/SHA-512 checksums and Web
  Subresource Integrity (SRI).
- **Web hardening:** Exported Web builds ship with CSP, `Referrer-Policy`, SRI,
  and COOP/COEP headers; local preview (`scripts/serve_web.py`) binds strictly
  to `127.0.0.1`.
- **Secret scanning:** Pre-commit and CI scan repository files for private keys
  and cloud/SCM credential patterns.
