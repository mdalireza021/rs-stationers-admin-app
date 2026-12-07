# RS Admin

Flutter admin app for the RS Stationers Admin API (`docs/admin-api/`). Covers all
19 API areas with an adaptive layout (side menu on wide screens, drawer and bottom
bar on phones).

## Architecture

Clean architecture per feature, with Riverpod for state and go_router for navigation.

```
lib/
  core/       API client, Result/Failure types, paging, theme and shared widgets
  features/   one folder per API area
    <area>/domain        entities, repository interface, use cases
    <area>/data          models, remote data source, repository implementation
    <area>/presentation  providers and screens
  shell/      area registry and adaptive navigation shell
```

Dependencies point inward: presentation → domain ← data.

## API notes

- Base URL is set in `lib/core/config.dart`.
- API paths are declared in `lib/core/api/endpoints.dart`; add new ones there.
- Every request sends a `deviceId` header; admin requests also send the raw `Token` header (no `Bearer`).
- There is no separate admin login: sign in with a customer account, then admin status is checked with `GET /admin/reports/dashboard` (403 = not an admin).

## Run

```bash
flutter pub get
flutter run -d <device-id>
```

On an iOS simulator, use `flutter run -d <simulator-id>` rather than `flutter build ios --simulator` (the build is arm64-only). If CocoaPods crashes on Unicode, set `LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8`.

## Check

```bash
flutter analyze
flutter test
```
