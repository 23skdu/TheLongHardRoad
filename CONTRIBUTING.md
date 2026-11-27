# Contributing to The Long Hard Road

Thank you for contributing to **The Long Hard Road**. This project follows
strict DevSecOps, test-coverage, and zero-leak engineering practices.

## Local Setup

1. Install Godot `4.7.2` and ensure `godot` is on your `PATH`.
2. Install Python 3 and run `make deps-python` and `make deps`.
3. Install the pre-commit verification hook:

```bash
make install-hooks
```

## Required Verification Gate

Every commit and pull request must pass `make check`, which enforces:

- GDScript parse verification (`make check-parse`) across all `scripts/` and `tests/`
- 100% core-script unit, fuzz, and function-level coverage (`check-coverage`,
  `check-fuzz-coverage`, `check-func-coverage`)
- 100% Python utility statement coverage (`make test-python-cov`)
- Zero dead code, duplicate basenames, orphaned `.import` files, unwired
  production scripts, or unused private helpers (`make deadcode`)
- Zero leaked Godot `Object`/`Node` orphans (`make check-orphans`)
- High-resolution RGBA asset and `favicon.ico` checks (`make check-assets`)
- Secret pattern and GitHub Actions workflow checks (`check-secrets`, `lint-workflows`)

## Security Guidelines

- Never commit secrets, `.env` files, private keys, or credentials.
- Pin third-party GitHub Actions to full commit SHAs in `.github/workflows/`.
- Keep external dependencies minimal and hash-verified (such as `coi-serviceworker.js`).
- Report security issues privately to the repository maintainer listed in `CODEOWNERS`.
