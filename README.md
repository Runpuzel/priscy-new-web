# Priscy Luxury Sandals · Flutter + Supabase

Flutter/Dart storefront starter for Priscy Luxury Sandals. The app is responsive for phone and desktop, uses GH₵ pricing, offers collections, product/size selection, checkout, WhatsApp handoff, and Supabase Auth for administrator sign-in. When no Supabase configuration is provided, the catalogue uses clearly illustrative sample products and order submission is disabled.

## Requirements

- Flutter 3.22+ / Dart 3.3+
- A Supabase project
- Official WhatsApp business number and real product catalogue before launch

## Run

```sh
flutter pub get
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY \
  --dart-define=WHATSAPP_NUMBER=23324XXXXXXX
```

For Android/iOS, run with your selected device instead of `-d chrome`. Only a Supabase publishable/anon key belongs in the client app; never embed a service-role key.

## Supabase setup

1. Apply `supabase/schema.sql` to the intended project.
2. Apply `supabase/flutter_order_rpc.sql` after the base schema. It adds a `SECURITY DEFINER` transaction that validates active product/variant stock and price on the database, saves order/item price snapshots, and returns an order reference. It does **not** deduct or reserve stock; admin confirmation is the next operational step.
3. Create separate users in Supabase Auth, then create active `admin_profiles` rows for authorized user IDs. The owner role controls administrator management. Review RLS policies before launch.
4. Add actual product rows, image URLs, variant colours/sizes and stock. The included UI uses sample product cards until live products exist.

## Current scope and launch notes

- Customer-facing home, shop/search/category filters, product sheet, size/quantity selection, fulfilment fields, order RPC call, WhatsApp message handoff, and admin sign-in are implemented.
- Admin sign-in verifies Supabase credentials and active profile; a production operations dashboard (orders, inventory movements, payment verification, reports and audit UI) still needs completion.
- Checkout currently sends Tan and Greater Accra as defaults; product-specific colour selection, full region selection and phone validation should be completed before production.
- Order data is saved before WhatsApp is launched. A saved order does not mean WhatsApp was sent, payment was received, or the order was confirmed. Official WhatsApp number and live Supabase credentials are required.
- Supabase health was unavailable during the previous session, so schema execution against the connected database and live end-to-end tests remain outstanding.
