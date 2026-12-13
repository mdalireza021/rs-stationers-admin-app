# Admin app: avatar setting and FullName

Full field reference after deployment: [admin-api/README.md](../admin-api/README.md) and
`admin-api/openapi-admin.json`.

## Avatar setting

- `GET` and `PUT /admin/settings/app-landing` have a new boolean `allowCustomersToUploadAvatars` (default `false`).
- Every `PUT` must send it, like the other settings of the group: a body without it is a 400.
- The storefront app reads it as `AllowCustomersToUploadAvatars` from `GET /home/applandingsettings` and shows avatar upload, change and remove only when it is `true`.
- Turning it off hides the upload controls. Customers can still remove their avatar.

## FullName replaces firstName and lastName (breaking)

| Where                           | Before                  | Now                            |
| ------------------------------- | ----------------------- | ------------------------------ |
| `/admin/customers` list, detail | `firstName`, `lastName` | `fullName`                     |
| `POST`, `PUT /admin/customers`  | `firstName`, `lastName` | `fullName` (required, max 200) |
| Customer CSV export             | `firstName`, `lastName` | one `fullName` column          |
| Activity log detail `admin`     | `firstName`, `lastName` | `fullName`                     |

- Sending `firstName` or `lastName` is a 400. Existing customers keep their name: `fullName` is the old first and last name joined by a space.
- `GET /admin/customers?q=` matches part of the full name.
- Reports and coupon customer lists show the full name as before; `customerName` and `name` now come from `fullName`.

## Message templates

- The token `%Customer.FirstName%` is gone: use `%Customer.FullName%` in the password recovery and email-changed templates. Templates already saved with the old token are converted by the migration.
- `%Order.CustomerFirstName%` is unchanged.
- Remove `Customer.FirstName` from any token list the app shows.

## Other

- Admin creation script: `npm run admin:create -- --email <email> --name <full name>`.
