# Supabase project connection

The connected Priscy project (`ggznhxnsfngzswxztnkk`) already has its own production-oriented schema, RLS policies, auth profiles, delivery zones, and order RPC functions. Flutter uses those existing database objects:

- `products` + `product_images` + `product_variants` for the public catalogue.
- `profiles` for admin role validation (`role = admin`).
- `delivery_zones` for delivery choices and current fees.
- `create_order_with_reservation(...)` for validated order creation and price/stock snapshots.

**Do not apply the former starter `schema.sql` or custom order-RPC migration to this project.** They defined a conflicting set of tables/columns and have been removed. No table or record was dropped during this connection work. Existing seeded catalog rows and profile are preserved.

The additive `flutter_checkout_rpc.sql` wrapper has been applied to the live project and its `anon`/`authenticated` execution grants verified. It does not accept a user ID from the client. The underlying order RPC briefly reserves inventory for 15 minutes at checkout, then includes reservation state in availability checks. This is the behavior already configured in the live project and differs from the written first-release preference to reserve only after an administrator confirms. Review that policy with the store owner before launch.

Public publishable key is configured in Flutter as a safe client key. Never put the Supabase service-role/secret key in the Flutter application.
