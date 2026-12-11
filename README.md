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

Dependencies point inward: presentation → domain ← data. Platform plugins
(`file_picker`, `path_provider`, `share_plus`) are only used in `core/files/data/`,
behind the interfaces in `core/files/domain/`.

## UI kit (`lib/core/ui/`)

Use these instead of building one-off widgets:

| Need | Use |
| --- | --- |
| Colors, type, status colors | `theme.dart` (`context.appColors`), `typography.dart` (`.tabular` for numbers) |
| Spacing, radii, motion, widths | `tokens.dart` (`Gap`, `Radii`, `Motion`, `ContentWidth`) |
| Loading placeholders | `shimmer.dart`: `ListSkeleton`, `TableSkeleton`, `FormSkeleton`, `DetailSkeleton`, `KpiSkeleton` |
| Empty, error, no access | `widgets.dart`: `EmptyState`, `ErrorState`, `NoAccessState` |
| Toasts and dialogs | `feedback.dart`: `AppToast`, `confirmDialog(destructive:, requireText:)`, `showBlockingProgress` |
| Forms | `forms/forms.dart`: `AppFormScaffold`, `FormSection`, `AppTextField`, `MoneyField`, `IntField`, `SwitchField`, `Validators`, and `FormSubmitMixin` (validate, busy state, server field errors, unsaved-changes guard) |
| Lists | `paged_list.dart`: `PagedListScreen` (pass `columns` for a table with page numbers at 900 px and wider; phones keep infinite scroll), `SimpleListScreen`, `PaginationBar` |
| Files | `files/image_upload_field.dart`, `files/download_button.dart`; feature wrappers `PictureField` and `ExportCsvButton` |

Exports hold customer details, so they are written to a temporary file, handed to the
share sheet and deleted. Leftovers are removed on sign-out and on the next start.
Forms hold Save back while a picture uploads, and a form inside the shell reports
unsaved edits through `unsavedChangesProvider` so the menus can ask first.

### Fonts

The theme uses **Inter** 4.1, bundled from the rsms/inter release in `assets/fonts/`
(Regular, Medium, SemiBold and Bold) under the SIL Open Font License (`OFL.txt`).

## New catalog

`features/catalog_*` use the `/admin/catalog` routes (see `docs/admin-app-guide.md`;
the full spec is at `<host>/api/docs-json`). Their ids differ from those of the
older product, category and manufacturer routes, which home sliders and push
notifications still use. These features have no use-case layer: providers call
the repository.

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
