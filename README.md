# MangaSpace — Flutter starter

Windows + Android manga reader prototype with a black minimalist UI.

## Admin login
- Username in the app: `pampam192`
- Password: create it in your Supabase Auth project; it is never hard-coded.
- The admin login screen uses Supabase email/password authentication.
- Configure `ADMIN_EMAIL` as the email address of the Supabase admin account.

## Supabase setup
1. Create a Supabase project.
2. In Authentication, create the administrator user with the email used for `ADMIN_EMAIL` and a password you choose.
3. Create database tables for manga, chapters and pages, plus a Storage bucket for covers/pages.
4. Configure Row Level Security so public/anonymous users can only read published manga, chapters and pages.
5. Restrict inserts, updates and deletes to the administrator. Do not rely on hiding the admin UI as security.
6. Never put a Supabase service-role key or admin password in the app.

## Run
```bash
flutter pub get
flutter run -d windows \
  --dart-define=SUPABASE_URL=YOUR_SUPABASE_URL \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY \
  --dart-define=ADMIN_EMAIL=YOUR_ADMIN_EMAIL
```

For Android, replace `-d windows` with `-d android`.

## Status
The login form and Supabase sign-in call are implemented. The catalog still uses sample data; manga uploads, database-backed catalog, chapter image rendering, offline downloads, and production packaging remain to be implemented. This is source code, not a compiled installer.


## Windows one-click build
On a Windows computer with Flutter SDK and Visual Studio 2022
(Desktop development with C++) installed, double-click `СОБРАТЬ_EXE.bat`.
The release output is normally in:
`build/windows/x64/runner/Release/`.
Copy the entire `Release` folder when distributing the app, not just the EXE.


## First manga upload (current implementation)

1. Run `supabase/migrations/001_manga_admin.sql` in Supabase SQL Editor.
2. Create the administrator account in Supabase Authentication -> Users.
3. Copy that user's UUID and run the INSERT statement at the bottom of the SQL file,
   replacing `YOUR_AUTH_USER_UUID`.
4. Configure GitHub Actions secrets: `SUPABASE_URL`, `SUPABASE_ANON_KEY`,
   and `ADMIN_EMAIL`, then build the Windows app.
5. In MangaSpace, sign in with username `pampam192` and the password for the
   Supabase Auth account. The app checks administrator membership on the server.
6. Use Admin -> Добавить мангу. For now, the cover is entered as an HTTPS image URL.
   Image-file upload, chapters, and editing/deleting are the next implementation steps.

The SQL migration creates the `manga` table and Row Level Security policies.
Never add a service-role key to the app or GitHub build arguments.
