# Login setup (all free)

The app code for every login method is ready. Each one only needs a switch
or a key in a dashboard. Do the steps in this order.

App details you will need:

| What | Value |
|---|---|
| Package name | `com.studymate.ai` |
| SHA-1 (this computer's signing key) | `5A:CD:EC:46:16:46:1E:F8:6E:EA:63:A7:AE:ED:0F:69:55:A5:63:94` |
| Redirect URL (deep link) | `com.studymate.ai://login-callback` |
| Supabase callback URL | `https://wxovlxmlzzlawyfxeatj.supabase.co/auth/v1/callback` |

---

## 0. Push the database changes (1 min)

In the project folder:

```
npx supabase db push --remote
```

This adds college / course / semester to profiles and makes Google / GitHub
names and photos appear in the profile.

## 1. Supabase: redirect URL (1 min)

Supabase Dashboard → **Authentication → URL Configuration** → *Redirect URLs*
→ **Add URL** → `com.studymate.ai://login-callback` → Save.

Without this, Google, GitHub, magic links and "forgot password" cannot come back to the app.

## 2. Guest login (30 sec)

**Authentication → Sign In / Providers** → turn ON **Allow anonymous sign-ins** → Save.

Also turn ON **Allow manual linking** (same page, or under *Auth settings*).
This lets a guest later press "Link Google" without losing data.

## 3. Email code (2 min)

Email is already on. To send a **6-digit code** (not only a link):

**Authentication → Emails → Templates → Magic Link** → put this in the body:

```html
<h2>Your StudyMate AI code</h2>
<p>Enter this code in the app: <b style="font-size:24px">{{ .Token }}</b></p>
<p>Or tap: <a href="{{ .ConfirmationURL }}">Sign in</a></p>
```

### Email limit (important)

Supabase's built-in email sends only a few emails per hour. For a demo or
real students, connect free SMTP:

1. Make a free account at **brevo.com** (300 emails/day free).
2. Brevo → *SMTP & API* → copy server, port, login and SMTP key.
3. Supabase → **Authentication → Emails → SMTP Settings** → Enable custom SMTP → paste them.
   Sender email = the email you signed up to Brevo with.

## 4. Continue with Google (10 min)

1. Open **console.cloud.google.com** → create project "StudyMate AI".
2. **APIs & Services → OAuth consent screen** → External → app name, your
   email → Save. (Testing mode is fine; add your test Gmail accounts under *Test users*,
   or press *Publish app*.)
3. **Credentials → Create credentials → OAuth client ID → Web application**
   - Authorized redirect URI: `https://wxovlxmlzzlawyfxeatj.supabase.co/auth/v1/callback`
   - Copy the **Client ID** and **Client secret**.
4. **Create credentials → OAuth client ID → Android**
   - Package name `com.studymate.ai`, SHA-1 from the table above. (Nothing to copy.)
5. Supabase → **Authentication → Sign In / Providers → Google** → Enable →
   paste the *Web* Client ID and secret → turn ON **Skip nonce checks** → Save.
6. Give the **Web Client ID** to the app so it shows the phone's account picker
   (no browser). Build with:

   ```
   flutter build apk --release --dart-define=GOOGLE_WEB_CLIENT_ID=xxxx.apps.googleusercontent.com
   ```

   or paste it as the `defaultValue` of `googleWebClientId` in `lib/core/config.dart`.
   Without it the button still works, through the browser.

## 5. Continue with GitHub (5 min)

1. github.com → **Settings → Developer settings → OAuth Apps → New OAuth App**
   - Homepage URL: `https://wxovlxmlzzlawyfxeatj.supabase.co`
   - Callback URL: `https://wxovlxmlzzlawyfxeatj.supabase.co/auth/v1/callback`
2. Copy Client ID, then **Generate a new client secret**.
3. Supabase → **Providers → GitHub** → Enable → paste both → Save.

## 6. Fingerprint lock

Nothing to set up. In the app: **Profile → Security → Fingerprint lock**.

---

## Not free (left out on purpose)

- Phone number OTP: every SMS costs money (Twilio etc.).
- Sign in with Apple: needs a paid Apple developer account.
- Facebook: needs business verification.
