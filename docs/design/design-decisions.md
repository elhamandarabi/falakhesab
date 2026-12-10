# Architecture decision records

## ADR-01 – Backend
- **Issue:** Which backend should store the data, sign users in and keep each business's data separate?
- **Selected:** Supabase – managed PostgreSQL with Auth, Row Level Security and Realtime.
- **Alternative:** A custom Node.js/Express API server with its own database and login code.
- **Trade-off:** Less code to write and secure, access rules inside the database, live updates and two-step login out of the box. Disadvantages: dependence on one vendor, and because business logic runs in the browser, data security depends completely on correct RLS policies.
- **References:** https://supabase.com/docs/guides/database/postgres/row-level-security · https://supabase.com/docs/guides/realtime

## ADR-02 – Data model
- **Issue:** How should many different document types (invoices, receipts, tickets, payslips and others) be stored?
- **Selected:** One generic `records` table: id, business_id, type, data (JSON), updated_at, updated_by.
- **Alternative:** A separate table with fixed columns for every document type.
- **Trade-off:** One common way to load, save, track history and synchronise all types; new types need no database change. Disadvantages: the database cannot check field types inside the JSON, so validation is done in the application, and reports are calculated in the browser instead of with SQL.
- **Reference:** https://www.postgresql.org/docs/current/datatype-json.html
