# Admin app: what changed with the legacy catalog removal

The old catalog is gone. Every product screen uses `/admin/catalog/...`. Full field reference:
[admin-api/README.md](../admin-api/README.md) and `admin-api/openapi-admin.json`.

## Removed routes

| Removed                                                                  | Use instead                                                           |
| ------------------------------------------------------------------------ | --------------------------------------------------------------------- |
| `/admin/products` (list, create, edit, delete, stock, published, export) | `/admin/catalog/products` and its variant, price and inventory routes |
| `/admin/categories`                                                      | `/admin/catalog/categories`                                           |
| `/admin/manufacturers`                                                   | `/admin/catalog/brands`                                               |

Old ids do not exist any more. All ids are the new catalog's public ids (`productId`, `variantId`, `categoryId`, `brandId`).

## Changed routes

- **Order edit**, `PUT /admin/orders/{orderId}/items`: each line is `{ variantId, quantity, unitPrice? }` (was `productId` and attributes).
- **Order details and lists**: item fields are variant fields (`variantId`, `catalogProductId`, `variantTitle`, `sku`, `selectedAttributes`, `unitPrice`, `regularPrice`, `quantity`, `discount`, `subTotal`). See [admin-api/orders.md](../admin-api/orders.md).
- **Reports** ([admin-api/reports.md](../admin-api/reports.md)):
  - `GET /admin/reports/products/low-stock`: one row per variant (`variantId`, `sku`, `attributeInfo`, `stockQuantity`); `threshold` applies to available stock.
  - `GET /admin/reports/products/never-purchased` and `GET /admin/reports/bestsellers`: `productId` is the catalog product code.
- **Current carts** (`/admin/shopping-carts`): the `productId` filter is the catalog product code.
- **Home sliders** (`/admin/home-sliders`) and **push** (`/admin/push/...`): a `Product`, `Category` or `Manufacturer` link takes the new catalog's public code as `entityId` / `itemId`. A code that does not exist, or is hidden, gives 400.

## Removed with no replacement

- `GET /admin/products/export` (product CSV).
