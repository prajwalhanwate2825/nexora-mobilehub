# NEXORA MOBILEHUB

**Smart Retail. Simple Management.**

A mobile-first web application prototype for mobile retail shops, developed under NEXORA DIGITAL.

## Current build
- Responsive dashboard for Android, tablet and desktop layouts
- Navigation prototype for products, POS billing, purchases, customers, repairs, payments, reports, settings and staff
- Sample dashboard metrics and transaction rows (illustrative only)

## Important
This is an early UI prototype. The sample values are not real business data. Authentication, Supabase database, multi-shop data isolation, live billing, inventory and reports are not connected yet.

## Planned architecture
- Frontend: HTML, CSS and JavaScript
- Backend: Supabase Auth + PostgreSQL + Storage
- Hosting: GitHub Pages or Cloudflare Pages
- Multi-shop security: each shop's records will be scoped by `shop_id` and protected with database Row Level Security (RLS).

## Next milestones
1. Authentication and shop onboarding
2. Products, categories, stock and IMEI/serial tracking
3. POS billing, invoices and payment collection
4. Purchases, customers, suppliers, repairs and warranty
5. Expenses, reports, roles, PWA and security testing
