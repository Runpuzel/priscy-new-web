# Priscy Luxury Sandals — Flutter + Supabase

Flutter/Dart client connects to the existing Supabase project `ggznhxnsfngzswxztnkk` using its publishable (client-safe) key. Storefront products, photos, sizes/colours, stock availability, hero settings, delivery zones, and admin profiles are read from the live schema. Checkout calls the newly installed restricted `create_flutter_order` RPC, which validates customer/cart fields then delegates current stock/price validation, inventory reservation, order snapshots, and order number creation to the project's existing checkout function. No service-role key is included in the app.

## Run

```sh
flutter pub get
flutter run -d chrome --dart-define=WHATSAPP_NUMBER=233550571248
```

Override project configuration when needed:

```sh
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY \
  --dart-define=WHATSAPP_NUMBER=233XXXXXXXXX
```

## Connected Supabase setup

The current project already has its schema, RLS policies, and business RPCs. Do **not** apply a new schema or old starter migration on top of it. The additive, restricted `create_flutter_order` wrapper in `supabase/flutter_checkout_rpc.sql` has been applied to the connected project and its execution grant for `anon`/`authenticated` was verified. Flutter uses:

- `products`, `product_images`, and `product_variants` for the catalogue. Products with no available stock are hidden; the UI limits catalogue audiences to women, men, and unisex.
- `site_settings` for the home hero content. Brand name, slogan, hero headline/subheadline, and brand story were updated to the wording in the supplied specification. Existing contact/payment/pickup settings were preserved.
- `delivery_zones` for currently active delivery regions and fees.
- `profiles` for admin sign-in authorization (`role = admin`).
- `create_flutter_order` as a restricted public entry point. It validates the customer/cart fields and then calls the existing `create_order_with_reservation` function; it derives `user_id` from the authenticated session instead of accepting arbitrary client IDs.

## Existing data and data protection

I inspected the live project before changing anything. It contains 20 products, 270 product variants, zero orders, and one profile with the admin role. I preserved the product, variant, user/profile, inventory, and order data; nothing was deleted. The single empty/seed order state does not justify clearing the catalogue. Contact and payment settings were retained. Only mismatched brand-facing text was brought in line with the supplied Priscy Luxury Sandals specification.

## Important operational note

The existing order RPC reserves inventory for 15 minutes during checkout and validates the variant under a row lock. This is existing project behavior (different from the spec's initial preference to reserve only after admin confirmation); confirm the reservation policy with the owner before launch. A saved order is still awaiting WhatsApp confirmation and is not proof of payment. The app should be validated with `flutter analyze` and a non-production test order after a Flutter SDK is available. The Flutter SDK is not installed in the current workspace, so runtime validation could not be performed here.
