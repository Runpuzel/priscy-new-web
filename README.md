# Priscy Luxury Sandals

Mobile-first Next.js storefront and operations dashboard for Priscy Luxury Sandals. The interface follows the supplied screen specification and uses GH₵ pricing, category browsing, product variants, order detail capture, WhatsApp handoff, order confirmation, and admin navigation.

## Run locally

```bash
npm install
cp .env.example .env.local
npm run dev
```

## Configuration / launch blockers

- Set the official WhatsApp business number in `NEXT_PUBLIC_WHATSAPP_NUMBER` (international Ghana format, e.g. `23324XXXXXXX`). The confirmation page currently uses a clearly identified placeholder until the official number is provided.
- Configure the Supabase URL and publishable key in `.env.local`.
- `supabase/schema.sql` contains the initial tables and row-level security policies. It is not applied yet because the connected Supabase project's database/auth/rest health checks currently report unhealthy and its SQL endpoint times out.
- Seed real products, variants and stock; replace illustrative storefront catalog data and imagery with approved brand assets.
- Admin screens currently demonstrate the required operating views with sample figures; they are not production-authenticated or connected to live tables. Do not use for real orders or payment verification until Supabase integration, server-side order/stock validation, admin role enforcement, and audit logging are implemented and tested.

## Important order-handling requirement

The visual checkout flow demonstrates the customer journey but does not yet persist orders. Production checkout must call a trusted server-side function that rechecks current price and variant stock, creates a unique reference, persists order/item snapshots, and then returns the message and configured WhatsApp URL. Never treat the client-side sample price, order creation screen, or WhatsApp handoff as proof of payment or confirmed order.
