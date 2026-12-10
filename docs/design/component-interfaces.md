# Components and interfaces

| Component | Responsibility | Output / connection |
|---|---|---|
| Web client (app.js, i18n.js, config.js) | All screens in four languages, #/ routes | Calls the data access layer; shows results of the accounting engine |
| Accounting engine (in app.js) | Turns every record into debit/credit postings in the base currency; builds reports | Reports, balances, Travel overview, PDF/CSV export |
| Data access layer (supabase-js 2.45.4) | Sign-in, loading records, saving with a conflict check, files, live updates; localStorage in demo mode | HTTPS REST to Supabase, WebSocket for live changes |
| Supabase Auth | Sign-up, sign-in, password reset, two-step login | Session token (JWT) |
| Supabase PostgreSQL, Storage, Realtime | Data, RLS policies, falak_* functions, attachments, change events | Rows, query results, change events |
| Netlify | Static hosting with security headers | HTML, CSS, JavaScript |

## End-to-end example: ticket sold to a sub-agent
1. Web client: ticket form (IST – KBL, sell 610, cost 540); checks airline and customer.
2. Data access layer: builds `{id, business_id, type: "ticket", data, updated_at, updated_by}` and sends it with the session token.
3. PostgreSQL: RLS checks membership and edit rights, inserts the row (201 Created) or returns an error.
4. Realtime: broadcasts the INSERT to other browsers of the same business.
5. Accounting engine: debit receivable 610 / credit ticket sales 610; debit ticket cost 540 / credit airline payable 540 → profit 70.

## Representative API call (placeholders only)
```
POST https://<project-ref>.supabase.co/rest/v1/records
apikey: <public anon key>
Authorization: Bearer <user session token>
Content-Type: application/json

{ "id": "<new id>", "business_id": "<business id>", "type": "ticket",
  "data": { "date": "2026-10-28", "passenger": "Test Passenger", "pnr": "ABC123",
            "airline": "<airline id>", "route": "IST – KBL", "customer": "<agent id>",
            "sell": 610, "cost": 540, "refunded": false },
  "updated_at": "2026-10-28T10:00:00Z", "updated_by": "user@example.com" }
```
Updates are sent only where `updated_at` still equals the loaded value; otherwise the save is refused with a conflict message.
