# Setting up sign-in and sync

## Supabase

1. Create a project at https://supabase.com.
2. Copy `config/supabase.example.json` to `config/supabase.json` and fill in the
   project URL and the publishable (or anon) key. Never use the service-role or
   secret key. The file is ignored by git.
3. In the SQL editor, run each of these on its own:
   - `schema.sql`: without it, resumes stay on the device.
   - `usage.sql`: without it, the backend's AI features fail.
   - `delete_account.sql`: without it, "Delete account" fails.

   Then run `tests/rls_test.sql` to check that accounts cannot reach each
   other's rows.
4. Under Authentication > URL Configuration, add this redirect URL:
   `com.resumeai.mobile://login-callback`
5. Under Authentication > Providers, keep Email turned on. Set the minimum
   password length to 8 to match the app.

Supabase's built-in email sender only allows a few messages per hour and may
only deliver to your team's addresses. Set up custom SMTP before real users.

## Google sign-in (optional)

The button stays hidden until `GOOGLE_WEB_CLIENT_ID` is set.

1. In Google Cloud Console, create a project and set up the OAuth consent
   screen.
2. Create an OAuth client of type **Web application**. Add the callback URL
   that Supabase shows on its Google provider page.
3. Create an OAuth client of type **Android** with package name
   `com.resumeai.mobile` and the SHA-1 of your debug keystore:

       keytool -list -v -alias androiddebugkey -storepass android -keystore "%USERPROFILE%\.android\debug.keystore"

4. In Supabase, under Authentication > Providers > Google, turn it on and enter
   the **web** client ID and secret.
5. Put the **web** client ID in `config/supabase.json`.

When you create the release keystore (Phase J), add another Android client with
its SHA-1. After the first Play upload, also add the SHA-1 of Google Play's app
signing key.

## Running

    flutter run --dart-define-from-file=config/supabase.json

In VS Code, the "Resuleaf" launch configuration passes this for you. Builds need
the same flag:

    flutter build apk --release --dart-define-from-file=config/supabase.json
