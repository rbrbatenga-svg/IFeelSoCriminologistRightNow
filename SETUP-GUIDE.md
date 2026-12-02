# IFeelSoCriminologistRightNow — Setup Guide

**Order:** GitHub → Firebase Hosting → Supabase (database + file storage + admin login)

Until Part 3 is finished, the live site shows an "Almost there" notice. That's expected.

```
crim-library/
├── public/
│   ├── index.html      ← the whole website (library + admin panel)
│   └── config.js       ← your Supabase URL + key go here (Part 3)
├── supabase/
│   └── setup.sql       ← creates tables, security rules, storage, admins, starting content
├── firebase.json       ← Firebase Hosting settings
└── SETUP-GUIDE.md
```

> **No lesson files go in GitHub.** PDFs and videos are uploaded through the site's admin
> panel into Supabase Storage. That keeps the site small and fast.

---

## Part 1 — GitHub

1. Go to **github.com → New repository**.
   - Name: e.g. `crim-library`
   - Public or Private: either works.
   - Don't add a README (this folder already has one).
2. Upload the files:
   - **Easiest:** on the empty repo page, click **uploading an existing file**. Drag in
     everything *inside* the `crim-library` folder, including the `public` and `supabase`
     folders. Then **Commit changes**.
   - **Or with Git:**
     ```bash
     cd crim-library
     git init
     git add .
     git commit -m "First version"
     git branch -M main
     git remote add origin https://github.com/<your-username>/crim-library.git
     git push -u origin main
     ```
3. To work on the files on your computer, clone the repo: `git clone https://github.com/<your-username>/crim-library.git`.
   Part 2 needs a local copy.

---

## Part 2 — Firebase Hosting (auto-publish from GitHub)

Firebase's GitHub link is set up with the **Firebase CLI**, run once from your computer.

1. Install **Node.js (LTS)** from nodejs.org if you don't have it.
2. Create the Firebase project: **console.firebase.google.com → Add project** (e.g. `ifeelsocriminologist`).
   Google Analytics is optional. Spark (free) plan is enough.
3. In a terminal:
   ```bash
   npm install -g firebase-tools
   firebase login
   cd crim-library            # your local copy of the GitHub repo
   firebase init hosting
   ```
   Answer the prompts like this:

   | Prompt | Answer |
   |---|---|
   | Project | *Use an existing project* → pick the one from step 2 |
   | What do you want to use as your public directory? | `public` |
   | Configure as a single-page app (rewrite all urls to /index.html)? | **No** |
   | Set up automatic builds and deploys with GitHub? | **Yes** → log in to GitHub → enter `your-username/crim-library` |
   | Set up the workflow to run a build script before every deploy? | **No** |
   | Set up automatic deployment to your site's live channel when a PR is merged? | **Yes** → branch `main` |
   | File public/index.html already exists. Overwrite? | **No** ⚠️ |
   | firebase.json already exists. Overwrite? | **No** (if asked) |

   This creates `.firebaserc` and `.github/workflows/firebase-hosting-*.yml`. It also stores a
   deploy key as a GitHub secret automatically.
4. Push the new files:
   ```bash
   git add .
   git commit -m "Add Firebase Hosting"
   git push
   ```
5. Open **GitHub → your repo → Actions** and wait for the green check (about 1 minute).
   Your site is live at:
   - `https://<firebase-project-id>.web.app`
   - `https://<firebase-project-id>.firebaseapp.com`

   From now on, **every push to `main` re-publishes the site automatically.**
   For a first deploy without waiting, run `firebase deploy --only hosting`.

---

## Part 3 — Supabase (database, files, admin login)

### 3.1 Create the project
1. **supabase.com → New project.** Pick a name, a strong database password (save it), and region
   **Southeast Asia (Singapore)**, which is closest to the Philippines.
2. ⚠️ The **Free plan allows only 2 active projects per account.** If you already have two
   (e.g. LYNQ 2026 + LYNQ 2027), you have two options:
   - Create this project under a **different Supabase account**, e.g. sign up with
     rex.batenga@jmc.edu.ph.
   - Upgrade one organization to Pro.

### 3.2 Run the setup script
1. In the project: **SQL Editor → New query**.
2. Open `supabase/setup.sql`, copy **everything**, paste, and click **Run**.
3. You should see "Success". This script:
   - creates the tables (programs, subjects, topics, materials, site text, admins)
   - turns on **Row Level Security**: everyone can view, only admins can change anything
   - creates the public storage bucket **`library`** (50 MB per file, the Free plan's maximum)
   - makes these three accounts **Owners**: rbrbatenga@gmail.com, rex.batenga@jmc.edu.ph,
     rexbelli.dev@gmail.com
   - adds the starting content:
     - **Bachelor (BSCrim):** 6 board exam areas
     - **Masteral (MSCJ), 1st Year:** Advanced Theories of Crime Causation (35 topics), Advanced
       Victimology and Restorative Justice System (empty), Sociology of Deviance and Social
       Control (empty)

   It's safe to run again. It never duplicates content.

### 3.3 Put your keys in `config.js`
1. **Project Settings → API Keys.** Copy the **Publishable key** (`sb_publishable_…`), or on older
   projects, the **anon public** key.
2. **Project Settings → Data API** (or the **Connect** button). Copy the **Project URL**
   (`https://xxxx.supabase.co`).
3. Edit `public/config.js` (on GitHub, click the file → ✏️ pencil):
   ```js
   SUPABASE_URL: 'https://xxxx.supabase.co',
   SUPABASE_KEY: 'sb_publishable_xxxxxxxx',
   ```
   Commit. Firebase re-publishes automatically.
   - ✅ The publishable/anon key is *meant* to be public. The security rules protect your data.
   - ❌ **Never** paste the `secret` / `service_role` key anywhere in this project.

### 3.4 Tell Supabase where your site lives
**Authentication → URL Configuration**
- **Site URL:** `https://<firebase-project-id>.web.app`
- **Redirect URLs** (Add URL for each):
  - `https://<firebase-project-id>.web.app/**`
  - `https://<firebase-project-id>.firebaseapp.com/**`
  - `http://localhost:5000/**` (only if you test locally with `firebase serve`)
  - Later, if you connect a custom domain, add it here too.

### 3.5 Turn on "Sign in with Google"
1. **Supabase → Authentication → Sign In / Providers → Google.** Copy the **Callback URL**
   (looks like `https://xxxx.supabase.co/auth/v1/callback`). Leave this tab open.
2. **console.cloud.google.com.** Create or select a project, then go to
   **APIs & Services → Google Auth Platform** (older UI: *OAuth consent screen*):
   - **Branding:** app name `IFeelSoCriminologistRightNow` and your support e-mail.
   - **Audience:** **External**, then **Publish app**. While it's left in "Testing", only test
     users you list can sign in.
   - **Clients → Create client → Web application:**
     - **Authorized JavaScript origins:** `https://<firebase-project-id>.web.app` and
       `https://<firebase-project-id>.firebaseapp.com`
     - **Authorized redirect URIs:** the Supabase **Callback URL** from step 1
     - Create, then copy the **Client ID** and **Client secret**.
3. Back in Supabase's Google provider: switch **Enable**, paste the Client ID and secret, and click
   **Save**.

E-mail sign-in links also work, with no extra setup. They use Supabase's built-in e-mailer, which
sends only a few e-mails per hour. That's fine for admins.

> If **rex.batenga@jmc.edu.ph** is a school Google Workspace account, the school may block
> third-party Google sign-ins. In that case, use the **"Send link"** e-mail option for that address.

### 3.6 First sign-in
1. Open your site, scroll to the footer, and click **Admin sign in → Continue with Google**.
2. Pick one of your three e-mails. The header shows **ADMIN** plus a ⚙️ gear.
3. Anyone else who signs in is told they aren't on the admin list and is signed out
   automatically. Visitors never need to sign in.

---

## Using the admin panel

| To… | Do this |
|---|---|
| Upload PDFs / videos / PPT / Word / images | Open a subject → open a topic → **Upload files** (or **Upload** at the top for whole-subject files). Several files at once is fine. |
| Add a big video | Upload it to **YouTube (Unlisted)** or **Google Drive** (*Share → Anyone with the link*). Then use **Add link / video**. It plays right on the site. |
| Rename / move a file to another topic | ✏️ on the file |
| Reorder anything | ↑ / ↓ buttons |
| Add one topic / paste a whole list | **Topic** / **Many topics** (one per line; leading numbers are removed) |
| Add a new subject (2nd Year, etc.) | Program page → **Add subject**. Type the group, e.g. `2nd Year`. |
| Add a new program | Home → **Add program** |
| Change site title, tagline, footer | ⚙️ → **Site text** |
| Add a collaborator | ⚙️ → **Admins & collaborators** → enter their e-mail → **Add**. They sign in with Google using that exact address. |
| Remove a collaborator | Same tab → remove icon (owners only) |
| Check storage space | ⚙️ → **Storage** |

**Roles**
- **Owner** (your 3 e-mails): everything, including adding and removing collaborators.
- **Collaborator:** can upload, edit and delete content, but can't manage admins.
- An owner can only be removed in the SQL editor:
  ```sql
  delete from public.admins where email = 'someone@gmail.com';
  ```

**Deleting** a topic, subject or program also deletes its files from storage. The site asks
you to confirm first.

---

## Bachelor review books

The six board-exam books from your old site were extracted into `bachelor-review-books.zip`:
CLJ, LEA, CDI, FS, CA and CRIM (about 5.2 MB total). Upload each one into its subject:
**Bachelor → subject → Upload**.

---

## Free plan limits

| Limit | Free plan | Tip |
|---|---|---|
| Max size per file | 50 MB | Split big PDFs, or use a Google Drive link |
| Total storage | 1 GB | Put videos on YouTube (Unlisted) or Drive as links. Links use **0** storage. |
| Bandwidth | 5 GB / month | Same tip: videos as links |
| Inactivity | Paused after 1 week with no activity | Just open the site or dashboard now and then. Restore from the dashboard if paused. |

---

## Troubleshooting

| Problem | Fix |
|---|---|
| "Almost there" page | `config.js` still has the placeholder URL/key (3.3) |
| `redirect_uri_mismatch` from Google | The Google client's **Authorized redirect URI** must be exactly Supabase's Callback URL (3.5) |
| Google sign-in returns to the wrong site / localhost | Fix **Site URL** and **Redirect URLs** in Supabase (3.4) |
| Signed in but "isn't on the admin list" | The e-mail isn't in `public.admins`, or there's a typo. Check: `select * from public.admins;` |
| "Your account doesn't have permission" | Same as above, or the e-mail isn't confirmed yet |
| Upload fails: "too big" | File is over 50 MB. Use a YouTube/Drive link. |
| PowerPoint/Word preview is blank | The Office viewer needs a public file; give it a few seconds, or use **Download** |
| Site didn't update after a push | GitHub → **Actions** tab → check the run. Then hard-refresh (Ctrl+Shift+R). |
