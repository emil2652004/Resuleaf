# Resuleaf

Resuleaf is an Android app for building resumes. Fill in a form, pick a
template and share a PDF, with AI help for the writing and for fitting a resume
to a job. It is built with Flutter, with a small Node.js backend and Supabase.

## Features

- **Resume builder** with a preview and PDF export. It covers work, education,
  skills, projects, certifications, languages, awards, volunteering and a
  section of your own.
- **Eight templates:** Professional, Modern Blue and Minimal are free.
  Executive, Slate, Timeline, Coral and Emerald need Pro.
- **AI Writer:** improves your summary and job descriptions.
- **ATS Checker:** scores a resume against a job description and lists the
  matching and missing keywords.
- **Job Tailoring:** fits your summary and skills to a job.
- **Upload Resume:** imports an existing PDF or Word file.
- **Works offline:** resumes are saved on the device and synced to your account.
- **Sign-in** by email, or with Google if you set it up.

| | Free | Pro |
|---|---|---|
| Resumes | 2 | Unlimited |
| Templates | 3 | All 8 |
| AI uses per month | 10 | 500 |

## How it fits together

| Folder | What it holds |
|---|---|
| [`lib/`](lib) | The Flutter app, one folder per feature |
| [`backend/`](backend) | Express API for AI, resume import and payments |
| [`supabase/`](supabase) | Database schema, access rules and their tests |
| [`config/`](config) | The app's build settings |
| [`test/`](test) | The app's tests |

The app signs in and syncs resumes through Supabase. AI requests go through the
backend, which holds the Gemini key, checks who is calling and counts AI use.
Payments use RevenueCat and are optional.

## Getting started

You need Flutter with Dart 3.14.2 or newer, Node.js 22.12 or newer, a Supabase
project and a Gemini API key.

1. **Get the code.**

   ```sh
   git clone https://github.com/emil2652004/Resuleaf.git
   cd Resuleaf
   flutter pub get
   ```

2. **Set up Supabase.** Follow [supabase/README.md](supabase/README.md) to
   create the tables and turn on sign-in.

3. **Configure the app.** Copy `config/supabase.example.json` to
   `config/supabase.json` and fill in your project's URL and publishable key.

4. **Start the backend.** Copy `backend/.env.example` to `backend/.env`, fill in
   the Gemini and Supabase keys, then:

   ```sh
   cd backend
   npm install
   npm run dev
   ```

5. **Run the app** from the project folder, in a second terminal:

   ```sh
   flutter run --dart-define-from-file=config/supabase.json
   ```

   In VS Code, the "Resuleaf" launch configuration passes the settings for you.

`API_URL` in `config/supabase.json` depends on where the app runs. A phone on
USB uses `http://localhost:8080`, after `adb reverse tcp:8080 tcp:8080`. The
Android emulator uses `http://10.0.2.2:8080`.

`config/supabase.json` and `backend/.env` are ignored by git. Never commit them,
and never put the Supabase secret key in the app's settings.

## Tests

```sh
flutter test
```

```sh
cd backend
npm test
```

The backend tests need no keys and no network.

## More documentation

- [Backend](backend/README.md): endpoints, limits, privacy and payments.
- [Supabase](supabase/README.md): sign-in, sync and Google sign-in.

The PDF templates use Noto Sans, under the
[SIL Open Font License](assets/fonts/OFL.txt).
