# Changelog

## 0.4.0 (2026-12-18)

### Added

- List an app's App Store versions with `AppleDeveloper.list_app_store_versions/2`.
- Fetch the build for a version with `AppleDeveloper.get_app_store_version_build/2`.
- List builds assigned to a TestFlight group with `AppleDeveloper.list_beta_group_builds/2`.

## 0.3.1 (2026-12-18)

### Security

- Raise the minimum Req, JOSE, Mint and HPAX versions to exclude releases with known advisories.

## 0.3.0 (2026-06-10)

### Changed
- Narrowed token-generation `rescue` to expected error types so programmer errors propagate.
- `create_certificate/3` now validates the certificate type against the list of
  supported atoms via a guard, instead of accepting any atom.

## 0.2.0 (2026-06-09)

- Coordinated version bump across all packages; added missing documentation

## 0.1.0 (2025-04-13)

- Initial release
- Apple Developer API client
- Certificates, profiles, devices, and teams management
