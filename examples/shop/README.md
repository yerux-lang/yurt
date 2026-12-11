# Shop

Catalogue with pages and a cache, cart, checkout with stock control, a confirmation mail sent by a background
task, search, tags (many to many) and sorting, image uploads, a form generated from a model, a form class for
the contact page, one-time messages, a static stylesheet, a model hook, English and Spanish, and the admin.

```sh
yerux test src tests
yerux run src/main.yx -- seed shop.json
YURT_SUPERUSER_PASSWORD='choose one' yerux run src/main.yx -- manage shop.json createsuperuser admin
SHOP_SESSION_KEY='a private random value of 32 bytes or more' yerux run src/main.yx -- serve shop.json 8000
```

Open <http://localhost:8000>. Staff pages: `/staff/product/new/` and `/staff/product/<id>/image/`; the admin is
at `/admin/`. Mail goes to the console. Checkouts take turns inside one process; the database has no
transactions, so a disk failure half way through an order leaves it incomplete.
