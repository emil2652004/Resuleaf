# Resuleaf backend

The API that the app calls for AI features and for reading uploaded resumes.
It holds the Gemini key, checks who is calling and counts AI use.

## Setup

Needs Node.js 22.12 or newer.

1. In the Supabase SQL editor, run `supabase/schema.sql`, then
   `supabase/usage.sql`.
2. Copy `.env.example` to `.env` and fill in the two keys. Git ignores `.env`.
3. Run `npm install`, then `npm run dev`.
4. Open http://localhost:8080/health. It should show `{"status":"ok"}`.

`npm test` needs no keys and no network.

## Using it from the app

The app reads the server's address from `API_URL` in `config/supabase.json`.

- **Phone on USB:** use `http://localhost:8080` and run
  `adb reverse tcp:8080 tcp:8080` each time the phone is plugged in. It lets
  the phone reach this computer. `adb` is in `platform-tools` in the Android
  SDK folder.
- **Android emulator:** use `http://10.0.2.2:8080`.
- **Hosted:** use its `https://` address. The app refuses any other address
  without https.

Rebuild the app after changing it; a hot reload is not enough.

## Hosting on Render

[`render.yaml`](../render.yaml) describes the server. It uses the free plan,
which sleeps after 15 minutes without requests and takes about a minute to wake.

1. Push the code to GitHub.
2. In the Render dashboard, choose **New > Blueprint** and pick the repository.
3. Fill in the keys it asks for, with the values from `.env`. Leave both
   `REVENUECAT_` keys empty to keep payments off.
4. When it is live, `https://<server>/health` shows `{"status":"ok"}`.
5. Put the address in `API_URL` in `config/supabase.json` and rebuild the app.

Test purchases do not count there unless `REVENUECAT_ALLOW_SANDBOX` is `true`.

## Endpoints

All but `/health` are `POST` and need `Authorization: Bearer <Supabase token>`.
The shapes of the requests are in `src/schemas.js`.

| Path | Send | Get |
|---|---|---|
| `/health` (GET) | | `status` |
| `/ai/improve-summary` | `summary`, `skills`, `experience` (at least one) | `suggestion` |
| `/ai/improve-bullets` | `description`, optional `role`, `company` | `suggestion`, one bullet per line |
| `/ai/tailor` | `resume`, `jobDescription` | `summary`, `skills`, `missingSkills` |
| `/ai/ats-score` | `resume`, `jobDescription`, `contact` (`email`, `phone`) | `score`, `matchedKeywords`, `missingKeywords`, `warnings`, `fixes` |
| `/parse/resume` | multipart, PDF or DOCX up to 5 MB in `file` | `resume`, in the shape of the app's `ResumeData` |

| `/billing/sync` | | `plan` (`free` or `pro`), after asking RevenueCat |

`/webhooks/revenuecat` is for RevenueCat only and checks the webhook secret.

Every answer except `/health` also has `usage` (`used`, `limit`). Errors look
like `{ "error": { "code", "message" } }`, and the message can be shown to the
user. Codes to handle: `unauthorized`, `limit_reached` (monthly allowance used
up), `rate_limited`, and `ai_busy`, `ai_timeout` or `ai_failed` (not counted).

## Privacy

- Resume text and tokens are never logged. Uploads stay in memory.
- Gemini is called with `store: false`, so Google does not keep the requests as
  history. **On Gemini's free tier, Google may still use the content to improve
  its products.** Turn on billing for the Gemini project before real users send
  resumes.
- Email, phone and name are not sent to Gemini, except by `/parse/resume`, which
  has to read the whole document. The custom section and the location of a job
  are not sent either.

## Payments

Off until `REVENUECAT_API_KEY` and `REVENUECAT_WEBHOOK_SECRET` are set. The app
is never believed about a plan: the server asks RevenueCat whether the
entitlement `resuleaf_pro` is active and writes the answer to `profiles`. That happens
when the app starts or buys something, and on every webhook. A plan also ends by
itself on its end date.

1. Run `supabase/usage.sql` again. It adds `profiles.pro_until`.
2. In RevenueCat, create an entitlement with the identifier `resuleaf_pro`, attach the
   products to it, and put them in the current offering.
3. Create a secret API key, version **V1**, and fill in the settings in `.env`.
4. Once the server has a public address, add a webhook to
   `https://<server>/webhooks/revenuecat` with the webhook secret as its
   authorization header value.
5. Put the app's **public** key in `REVENUECAT_KEY` in `config/supabase.json`.
   A Test Store key works without a Google Play account, but only in debug
   builds. It also needs `REVENUECAT_ALLOW_SANDBOX=true` here.

The limit of 2 resumes on the free plan, and which templates need Pro, are
checked in the app only.

## Limits

Rate limits are counted in memory: with several copies of the server, each has
its own count. The monthly allowance is in the database and always exact.
