# Changelog

## 0.1.2 — 2026-12-18

### Security

- Require patched versions of the HTTP, signing, database and Plug dependencies.

## 0.1.1 — 2026-06-10

### Changed

- Removed a redundant `with` clause in `AppleIntents.Privacy.validate/1` (behavior unchanged)
- Added credo and dialyxir as dev/test dependencies; `mix credo --strict` is clean

## 0.1.0 — 2026-06-08

### Added

- `AppleIntents` facade — `verify_and_handle/3`, `verify_only/2`, `approve/3`, privacy helpers
- JWS verification (ES256, `x5c` chain, `signedPayload` envelopes)
- `AppleIntents.Intent`, `AppleIntents.Router`, `AppleIntents.Delegated`
- `AppleIntents.Orchestrator` behaviour + `AppleIntents.Orchestration` (dry-run, approval)
- `AppleIntents.Plug`, `AppleIntents.ApprovalPlug`, `AppleIntents.HTTP`
- `AppleIntents.Privacy` manifest helpers
- Property + unit test suite
- Oban orchestrator example (`examples/oban_orchestrator.ex`)

### Fixed

- `x5c` chain validation: correct `pkix_path_validation/3` cert path (leaf-first, exclude trusted root)