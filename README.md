# NEXORA MOBILEHUB

**Smart Retail. Simple Management.**

A mobile-first multi-shop management system for mobile retail, accessories, billing and repair operations. Built under NEXORA DIGITAL.

## Current build
- Responsive dashboard prototype for Android, tablet and desktop
- Navigation for products, POS billing, purchases, customers, repairs, payments, reports, settings and staff
- Sample dashboard metrics and transactions are illustrative only
- Initial Supabase PostgreSQL schema with shop membership roles and Row Level Security policies

## Important
The dashboard is still a UI prototype. Authentication and live business workflows are not connected yet. Never use sample figures as real shop data. Never place a Supabase service-role key in browser code.

## Architecture
- Frontend: HTML, CSS and JavaScript
- Backend: Supabase Auth + PostgreSQL + Storage
- Hosting: GitHub Pages or Cloudflare Pages
- Multi-shop isolation: records carry `shop_id`; database Row Level Security limits access to a user's shop memberships.

## Database setup
1. Create a Supabase project.
2. Open **SQL Editor** in that project.
3. Open `supabase/schema.sql` from this repository and copy its full contents.
4. Paste into SQL Editor and run it.
5. The signed-in owner onboarding flow will call `create_shop('Your Shop Name')` to create a shop and assign the caller as owner.

Do not share your Supabase password, service-role key, or access token in chat.

## Development milestones
1. Supabase project setup and secure authentication/shop onboarding
2. Products, categories, stock and IMEI/serial tracking
3. POS billing, invoices and payment collection
4. Purchases, customers, suppliers, repairs and warranty
5. Expenses, reports, staff permissions, PWA and security testing
