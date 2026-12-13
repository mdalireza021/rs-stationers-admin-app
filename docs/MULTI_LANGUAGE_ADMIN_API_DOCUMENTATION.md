# Multi-language: admin API

For the admin mobile app team. It covers creating and managing languages, translating the storefront
app's labels, and translating product, category and other text, all inside the existing
**Mobile API → Configuration** area. The storefront side is in
[MULTI_LANGUAGE_STOREFRONT_API_DOCUMENTATION.md](MULTI_LANGUAGE_STOREFRONT_API_DOCUMENTATION.md);
progress and test results are in [MULTI_LANGUAGE_IMPLEMENTATION_TRACKER.md](MULTI_LANGUAGE_IMPLEMENTATION_TRACKER.md).
The generated reference of every endpoint (all fields and rules) is in
[admin-api/mobile-api.md](admin-api/mobile-api.md); the examples below are real responses.

Base URL `https://rs-stationers-api.vercel.app/api/v1` (a local server: `http://localhost:3000/api/v1`).

## 1. Feature overview

- A store has **languages**. English exists from the start, is the **default** and has `languageId` 2.
- The **default language** is the one the products, categories and other content were written in. Their
  existing text is the default language's text; nothing is copied or duplicated.
- Each other language can **translate** two kinds of text:
  - **Labels** ("resources"): the storefront app's fixed text such as `cart.checkout` = "Checkout". Keyed
    by a lower case name, per language.
  - **Entity text**: the name and descriptions of a product, category or brand, topic titles and
    bodies, home slide titles, widget zone names and descriptions.
- A customer sees a language only while it is **active**. Anything not translated falls back to the
  default language's text, so a half-translated language is safe to switch on.
- Existing admin and storefront APIs are unchanged. `PUT /admin/settings/app-landing` keeps working.

## 2. Language management workflow

1. **Create** the language (`POST /admin/languages`). It starts **inactive** so customers do not see
   it half translated.
2. **Translate the labels** (section 5): list the missing ones and fill them in.
3. **Translate entity text** (section 5) for the products and categories that matter.
4. Watch `missingResourceCount` on the language; when happy, **activate** it
   (`PATCH /admin/languages/{id}/status`).
5. Optionally make it the **default** (section 13), normally only when setting the store up.
6. To retire a language: deactivate it. Delete it only if it was never used, or with its translations.

## 3. Language model

| Field                     | Type    | Notes                                                                                                                    |
| ------------------------- | ------- | ------------------------------------------------------------------------------------------------------------------------ |
| `languageId`              | number  | Public id. English is `2`; new languages start at `3`.                                                                   |
| `name`                    | string  | English name, e.g. `Bengali`. Unique, ignoring case. Up to 100 characters.                                               |
| `nativeName`              | string  | The language's name in itself, e.g. `বাংলা`. Defaults to `name`.                                                         |
| `languageCode`            | string  | Lower case tag: 2 or 3 letters, optionally a region (`en`, `bn`, `pt-br`). Unique. **Cannot be changed after creation.** |
| `locale`                  | string  | Culture for dates and numbers, e.g. `bn-BD`. Defaults to `languageCode`.                                                 |
| `flagImageFileName`       | string? | File name the storefront app uses for the flag (`bn.png`), or `null`.                                                    |
| `isRtl`                   | boolean | Right to left (Arabic, Urdu). Sent to the storefront app as `IsRtl` and `Rtl`.                                           |
| `isActive`                | boolean | Whether customers may choose it.                                                                                         |
| `isDefault`               | boolean | Exactly one language is the default; it is always active.                                                                |
| `displayOrder`            | number  | Lowest first (0 to 1,000,000).                                                                                           |
| `resourceCount`           | number  | Labels the language has.                                                                                                 |
| `translatedResourceCount` | number  | Of the default language's labels, how many this language has.                                                            |
| `missingResourceCount`    | number  | Default-language labels this language has not translated yet. Use it for a progress bar.                                 |
| `translatedPropertyCount` | number  | Entity texts (products, categories, ...) the language holds.                                                             |
| `createdAt`, `updatedAt`  | string  | ISO 8601.                                                                                                                |

A store has at most 30 languages.

## 4. How the existing Configuration screen is extended

Today **Mobile API → Configuration** (`lib/features/mobile_config/`) edits the landing settings with
`GET/PUT /admin/settings/app-landing`. That screen and those calls are not touched. Add, in the same
section, a **Languages** entry that opens:

1. **Language list** (`GET /admin/languages`): a row per language with flag, name, native name, code,
   an _Active_ switch, a _Default_ badge and "N labels missing".
2. **Language form** (create or edit): fields of section 3; the code field is read-only when editing.
3. **Translations** for one language, two tabs:
   - **Labels**: `GET /admin/language-resources` (filter _All / Translated / Missing_, search box).
   - **Entity text**: choose a kind (product, category, brand, topic, home slide, widget zone), then
     from the missing list or from the entity's own screen open
     `GET/PUT /admin/translations`.

Permission for everything here is the one the Configuration screen already needs:
**`ManageMobileApiConfiguration`**. Hide the _Languages_ entry for anyone without it.

## 5. Translation management workflow

**Labels.** The rows of the labels list are the _default language's_ labels, each with the chosen
language's text or `null`. So the list is also the to-do list: filter `status=missing`, edit, save.
New labels are added in the default language first (`POST /admin/language-resources` with
`languageId` 2), after which every language shows them as missing. The storefront app asks for the
labels it needs by key; agree the key names with the storefront team.

**Entity text.** Open an entity in a language (`GET /admin/translations`) to see each translatable
property with the original and the translation. Save only what was edited (`PUT /admin/translations`).
Saving empty text or `null` removes that translation so customers see the original again.

Translatable entities and properties:

| `entityType`  | `entityId` is the                           | Properties                                |
| ------------- | ------------------------------------------- | ----------------------------------------- |
| `category`    | `categoryId` of `/admin/catalog/categories` | `name`, `description`                     |
| `brand`       | `brandId` of `/admin/catalog/brands`        | `name`, `description`                     |
| `product`     | `productId` of `/admin/catalog/products`    | `name`, `shortDescription`, `description` |
| `topic`       | `topicId`                                   | `title`, `body`                           |
| `home_slider` | `sliderId`                                  | `title`                                   |
| `widget_zone` | `zoneId`                                    | `name`, `description`                     |

Not translated in this version: variant attribute names and values, specifications, SEO meta text,
the legacy `/catalog` and `/product` routes, the cart, checkout and order screens. Product **search**
matches the original text only.

## 6. Endpoints

All need the headers of section 7. Permission: `ManageMobileApiConfiguration`. Bodies are JSON.
Responses use the standard admin envelope (`success`, `message`, `data`, `timestamp`).

| #   | Method   | Path                                                  | Purpose                              |
| --- | -------- | ----------------------------------------------------- | ------------------------------------ |
| 1   | `GET`    | `/admin/languages`                                    | List languages (paged, filter)       |
| 2   | `POST`   | `/admin/languages`                                    | Create a language                    |
| 3   | `GET`    | `/admin/languages/{languageId}`                       | Language details                     |
| 4   | `PUT`    | `/admin/languages/{languageId}`                       | Update (send only what changes)      |
| 5   | `PATCH`  | `/admin/languages/{languageId}/status`                | Activate / deactivate                |
| 6   | `POST`   | `/admin/languages/{languageId}/default`               | Make it the default                  |
| 7   | `DELETE` | `/admin/languages/{languageId}?withTranslations=true` | Delete                               |
| 8   | `GET`    | `/admin/language-resources`                           | Labels of a language, with missing   |
| 9   | `POST`   | `/admin/language-resources`                           | Add one label                        |
| 10  | `PUT`    | `/admin/language-resources/{resourceId}`              | Change a label's text                |
| 11  | `PUT`    | `/admin/languages/{languageId}/resources`             | Save many labels at once             |
| 12  | `DELETE` | `/admin/language-resources/{resourceId}`              | Delete a label                       |
| 13  | `GET`    | `/admin/translations`                                 | An entity's text and its translation |
| 14  | `PUT`    | `/admin/translations`                                 | Save an entity's translation         |
| 15  | `GET`    | `/admin/translations/missing`                         | Entities still to translate          |

## 7. Authentication and request headers

| Header         | Required    | Notes                                                         |
| -------------- | ----------- | ------------------------------------------------------------- |
| `deviceId`     | always      | 1 to 128 characters: letters, digits, `.`, `_`, `:`, `-`.     |
| `Token`        | always      | The signed-in customer's token (not `Authorization: Bearer`). |
| `Content-Type` | with a body | `application/json`.                                           |

No `Token` or an invalid one: **401**. A signed-in customer without `ManageMobileApiConfiguration`:
**403**. A missing or malformed `deviceId`: **400**. `Accept-Language` is ignored by admin routes.

## 8. Requests and responses

Ids below come from one real run, so a fresh store will show the same numbers.

### 8.1 Create a language: `POST /admin/languages`

Body: `name` (required), `languageCode` (required), and optionally `nativeName`, `locale`,
`flagImageFileName`, `isRtl`, `isActive` (default `false`), `displayOrder`. Unknown fields are
rejected with 400. The code is lower-cased for you.

```json
{
  "name": "Bengali",
  "nativeName": "বাংলা",
  "languageCode": "bn",
  "locale": "bn-BD",
  "flagImageFileName": "bn.png"
}
```

**201**

```json
{
  "success": true,
  "message": "Language created",
  "data": {
    "languageId": 3,
    "name": "Bengali",
    "nativeName": "বাংলা",
    "languageCode": "bn",
    "locale": "bn-BD",
    "flagImageFileName": "bn.png",
    "isRtl": false,
    "isActive": false,
    "isDefault": false,
    "displayOrder": 0,
    "resourceCount": 0,
    "translatedResourceCount": 0,
    "missingResourceCount": 0,
    "translatedPropertyCount": 0,
    "createdAt": "2026-12-13T08:14:03.404Z",
    "updatedAt": "2026-12-13T08:14:03.404Z"
  },
  "timestamp": "2026-12-13T08:14:03.416Z"
}
```

The very first language of a store is created active and as the default, whatever is sent.

### 8.2 List: `GET /admin/languages`

Query: `pageNumber` (default 1), `pageSize` (default 20, max 100), `isActive=true|false`,
`search` (part of name, native name or code). Ordered by `displayOrder`, then id; includes inactive
languages.

```json
{
  "success": true,
  "message": "Languages",
  "data": {
    "items": [
      {
        "languageId": 2,
        "name": "English",
        "nativeName": "English",
        "languageCode": "en",
        "locale": "en-US",
        "flagImageFileName": "en.png",
        "isRtl": false,
        "isActive": true,
        "isDefault": true,
        "displayOrder": 0,
        "resourceCount": 0,
        "translatedResourceCount": 0,
        "missingResourceCount": 0,
        "translatedPropertyCount": 0,
        "createdAt": "2026-12-13T08:14:03.025Z",
        "updatedAt": "2026-12-13T08:14:03.025Z"
      }
    ],
    "pageNumber": 1,
    "pageSize": 20,
    "totalCount": 2,
    "totalPages": 1
  },
  "timestamp": "2026-12-13T08:14:03.469Z"
}
```

(Shortened to one item; the real list also has Bengali, as in 8.1.)

### 8.3 Details and update

`GET /admin/languages/{languageId}` returns the object of 8.1 in `data`.

`PUT /admin/languages/{languageId}` takes any of `name`, `nativeName`, `locale`, `flagImageFileName`
(`null` clears it), `isRtl`, `displayOrder`. `languageCode`, `isActive` and `isDefault` are **not**
accepted here (400); use the dedicated calls. Returns the updated language.

### 8.4 Activate or deactivate: `PATCH /admin/languages/{languageId}/status`

```json
{ "isActive": true }
```

Returns the language. Setting the status it already has changes nothing and succeeds.

### 8.5 Make it the default: `POST /admin/languages/{languageId}/default`

No body. **201**, returns the language with `isDefault: true`. The previous default becomes an
ordinary (still active) language in the same step. Making the current default the default again
succeeds and changes nothing.

### 8.6 Delete: `DELETE /admin/languages/{languageId}`

Optional `?withTranslations=true`. **200** with `data: null`. See section 14 for when it is refused.

### 8.7 Labels: `GET /admin/language-resources`

Query: `languageId` (required), `search` (name, default text or translation, ignoring case), `status`
= `all` (default) | `translated` | `missing`, `pageNumber`, `pageSize`.

```json
{
  "success": true,
  "message": "Language resources",
  "data": {
    "items": [
      {
        "resourceName": "cart.checkout",
        "defaultValue": "Checkout",
        "resourceId": 3,
        "value": "চেকআউট",
        "status": "translated"
      },
      {
        "resourceName": "cart.empty",
        "defaultValue": "Your cart is empty",
        "resourceId": null,
        "value": null,
        "status": "missing"
      }
    ],
    "pageNumber": 1,
    "pageSize": 20,
    "totalCount": 2,
    "totalPages": 1
  },
  "timestamp": "2026-12-13T08:14:03.601Z"
}
```

For the default language itself every row is `translated` (`value` equals `defaultValue`).

### 8.8 Add a label: `POST /admin/language-resources`

```json
{
  "languageId": 3,
  "resourceName": "cart.checkout",
  "resourceValue": "চেকআউট"
}
```

**201** returns `{ resourceId, languageId, resourceName, resourceValue, createdAt, updatedAt }`.

### 8.9 Change a label: `PUT /admin/language-resources/{resourceId}`

```json
{ "resourceValue": "চেক আউট" }
```

### 8.10 Save many: `PUT /admin/languages/{languageId}/resources`

From 1 to 200 items, a name at most once. Names the language has are updated, the others created.
All or nothing.

```json
{
  "items": [
    { "resourceName": "cart.empty", "resourceValue": "আপনার কার্ট খালি" },
    { "resourceName": "home.welcome", "resourceValue": "স্বাগতম" }
  ]
}
```

```json
{
  "success": true,
  "message": "Resources saved",
  "data": { "created": 2, "updated": 0 },
  "timestamp": "2026-12-13T08:14:03.627Z"
}
```

### 8.11 Entity text: `GET /admin/translations`

Query (all required): `entityType`, `entityId`, `languageId`.
`GET /admin/translations?entityType=product&entityId=1&languageId=3`

```json
{
  "success": true,
  "message": "Translation",
  "data": {
    "entityType": "product",
    "entityId": 1,
    "languageId": 3,
    "properties": [
      { "property": "name", "defaultValue": "Ball pen", "value": null },
      {
        "property": "shortDescription",
        "defaultValue": "Blue ink",
        "value": null
      },
      {
        "property": "description",
        "defaultValue": "A smooth ball pen",
        "value": null
      }
    ]
  },
  "timestamp": "2026-12-13T08:14:03.797Z"
}
```

### 8.12 Save entity text: `PUT /admin/translations`

```json
{
  "entityType": "product",
  "entityId": 1,
  "languageId": 3,
  "values": { "name": "বল কলম", "shortDescription": "নীল কালি" }
}
```

Returns the same shape as 8.11 after saving. Properties left out of `values` stay as they are; a
property sent as `null`, `""` or only spaces is **removed**. Text is trimmed. Up to 100,000
characters per property. All properties are saved or none. The default language is refused
(section 12).

### 8.13 Still to translate: `GET /admin/translations/missing`

Query (required): `entityType`, `languageId`, `property`; plus `pageNumber`, `pageSize`. Lists
entities whose `property` has text but no translation in the language, lowest id first.

```json
{
  "success": true,
  "message": "Missing translations",
  "data": {
    "items": [
      {
        "entityId": 1,
        "label": "Ball pen",
        "defaultValue": "A smooth ball pen",
        "property": "description"
      }
    ],
    "pageNumber": 1,
    "pageSize": 20,
    "totalCount": 1,
    "totalPages": 1
  },
  "timestamp": "2026-12-13T08:14:03.831Z"
}
```

## 9. Error handling

Errors use the admin error envelope. Branch on `code`, show `errors` to the user.

```json
{
  "success": false,
  "message": "Another language already has this code",
  "statusCode": 409,
  "timestamp": "2026-12-13T08:14:03.444Z",
  "path": "/api/v1/admin/languages",
  "code": "LANGUAGE_CODE_IN_USE",
  "errors": ["Another language already has this code"]
}
```

Field validation failures have no `code`; `errors` lists each problem:

```json
{
  "success": false,
  "message": "Validation failed",
  "statusCode": 400,
  "path": "/api/v1/admin/languages",
  "errors": [
    "name should not be empty",
    "languageCode must look like en, bn or pt-br"
  ]
}
```

| Status | `code`                                   | When                                                                           |
| ------ | ---------------------------------------- | ------------------------------------------------------------------------------ |
| 400    | _(none)_                                 | Invalid header, query or body                                                  |
| 400    | `LANGUAGE_INVALID`                       | Saving entity text in the default language; duplicate names in a bulk save     |
| 400    | `TRANSLATION_PROPERTY_UNKNOWN`           | A property the entity does not have                                            |
| 401    |                                          | Missing, invalid or expired `Token`                                            |
| 403    |                                          | No `ManageMobileApiConfiguration` permission                                   |
| 404    | `LANGUAGE_NOT_FOUND`                     | No such language                                                               |
| 404    | `LANGUAGE_RESOURCE_NOT_FOUND`            | No such label                                                                  |
| 404    | `TRANSLATION_ENTITY_NOT_FOUND`           | No such product, category, ... (deleted ones count as missing)                 |
| 409    | `LANGUAGE_CODE_IN_USE`                   | Code taken (ignoring case)                                                     |
| 409    | `LANGUAGE_NAME_IN_USE`                   | Name taken (ignoring case)                                                     |
| 409    | `LANGUAGE_LIMIT`                         | 30 languages already                                                           |
| 409    | `LANGUAGE_INACTIVE`                      | Making an inactive language the default                                        |
| 409    | `DEFAULT_LANGUAGE_CANNOT_BE_DEACTIVATED` | Deactivating the default                                                       |
| 409    | `DEFAULT_LANGUAGE_CANNOT_BE_DELETED`     | Deleting the default                                                           |
| 409    | `LANGUAGE_MUST_BE_INACTIVE`              | Deleting an active language                                                    |
| 409    | `LANGUAGE_HAS_TRANSLATIONS`              | Deleting a language that has labels or entity text, without `withTranslations` |
| 409    | `DUPLICATE_RESOURCE`                     | The language already has a label with that name                                |
| 409    | `DEFAULT_LANGUAGE_RESOURCE_IN_USE`       | Deleting a default-language label other languages translate                    |
| 503    |                                          | The store was too busy; retry after the `Retry-After` seconds                  |

An unknown `entityType` is a 400 validation error (no `code`) that lists the allowed values.

## 10. Validation rules

| Field                    | Rule                                                                                |
| ------------------------ | ----------------------------------------------------------------------------------- |
| `name`                   | Required on create, not blank, up to 100 characters, unique ignoring case           |
| `nativeName`             | Not blank, up to 100                                                                |
| `languageCode`           | `^[a-z]{2,3}(-[a-z0-9]{2,8})?$` after lower-casing; unique ignoring case; immutable |
| `locale`                 | Letters/digits groups joined by `-`, e.g. `bn-BD`, up to 35 characters              |
| `flagImageFileName`      | Up to 200 characters, or `null`                                                     |
| `displayOrder`           | Integer 0 to 1,000,000                                                              |
| `resourceName`           | `^[a-z0-9_.-]{1,200}$` after lower-casing; unique per language ignoring case        |
| `resourceValue`          | Not blank, up to 5,000 characters                                                   |
| bulk `items`             | 1 to 200, names not repeated                                                        |
| `languageId`, `entityId` | Integer 1 to the largest id (2,147,483,647)                                         |
| entity text              | Up to 100,000 characters per property; blank removes the translation                |

## 11. Search and filtering

- Languages: `isActive`, `search` (name, native name, code; ignores case).
- Labels: `languageId` + `status` (`all`, `translated`, `missing`) + `search` (matches the key, the
  default text, or the translation; `%` and `_` are taken literally). Sorted by key.
- Missing entity text: `entityType` + `languageId` + `property`.

## 12. Default-language rules

- There is exactly one default language and it is always active (enforced by the database as well).
- The default language's text **is** the entity's own text. Edit a product's English name on the
  product, not in Translations: `PUT /admin/translations` for the default language returns
  `LANGUAGE_INVALID`.
- Labels of the default language define the set of keys; other languages show those keys as missing
  until translated.
- **Changing the default does not rewrite anything.** Existing product, category and other text
  stays exactly as stored and is still what every language falls back to. If the store's content is
  written in English, making Bengali the default means English text is now served as Bengali's
  fallback. Change the default only when setting up the store, or after the content itself is in the
  new default language. The app should ask the administrator to confirm.
- After a change, the old default stays active and can be deactivated afterwards.

## 13. Setting the default language

`POST /admin/languages/{languageId}/default`. Refused with `LANGUAGE_INACTIVE` for an inactive language
(activate it first). Two administrators doing this at once still leave exactly one default.

## 14. Activation, deactivation and deletion

| Action       | Allowed when                    | Effect                                                                                                                                                     |
| ------------ | ------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Activate     | always                          | The storefront offers it and serves it                                                                                                                     |
| Deactivate   | the language is not the default | Hidden from the storefront list; a request for it gets the default language; translations are **kept**                                                     |
| Make default | the language is active          | Section 13                                                                                                                                                 |
| Delete       | not default **and** inactive    | Refused with `LANGUAGE_HAS_TRANSLATIONS` while it has labels or entity text, unless `?withTranslations=true`, which deletes them with it. Cannot be undone |

Prefer deactivating to deleting. Deleting a topic, a home slide or a widget zone also deletes that
entity's translations. Products, categories and brands are only marked deleted, so they keep theirs.

## 15. Expected UI behaviour

- Language list: show a lock or "Default" badge on the default row and disable its _Active_ switch and
  _Delete_ action (the server refuses both anyway).
- Show `missingResourceCount` as "N of M labels translated" (`translatedResourceCount` of the
  default language's `resourceCount`).
- _Make default_: confirm with the warning in section 12; disable for inactive languages.
- _Delete_: first call without `withTranslations`; on `LANGUAGE_HAS_TRANSLATIONS` show a confirmation
  naming what will be lost (the `errors` text gives the counts) and repeat with `?withTranslations=true`.
- Labels tab: default to `status=missing`; save row by row with `PUT /admin/language-resources/{id}` or
  `POST` for a missing one (`resourceId` is `null`), or batch with the bulk call.
- Entity text: send only properties the administrator edited; an emptied field sends `null`.
- Flag and RTL: `flagImageFileName` is only a name the storefront app resolves; use a text field or a
  picker agreed with the storefront team.
- Treat `409` and `400` bodies as user-facing: show `errors`.

## 16. Integration notes

- Admin and storefront id spaces differ: `languageId` here is the `Id` the storefront app receives.
- Changes apply to the next request on every server; there is no cache to wait for. Storefront
  responses are marked `Vary: Accept-Language`, and the existing 60-second public cache of home
  slides and widget zones can show the old text for up to a minute.
- Label keys are the contract with the storefront app. Do not rename or delete keys it uses; add a new
  key in the default language instead.
- Creating the same label in two languages from two screens at once: one succeeds, the other gets
  `DUPLICATE_RESOURCE`.
- The activity log records changes made through these routes like other admin changes.
- `GET /home/applandingsettings` now lists the active languages in `LanguageNavSelector` and sets `Rtl`
  for the current language; the configuration screen's own fields did not change.
