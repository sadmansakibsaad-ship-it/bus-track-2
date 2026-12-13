# BusTrack – setup guide (no installs, browser only)

Everything below is done in a web browser. You only need **Notepad** (to open the SQL files) and an internet connection.
Total time: about 30–40 minutes the first time.

**What you will end up with:** a public website (`https://something.vercel.app`) where anyone can search buses, compare them, read reviews, and sign up; passengers can review, report and save favourites; you (admin) can verify live route updates and handle reports. All data lives in Supabase (PostgreSQL).

**What is in this folder**

| File | What it is |
|---|---|
| `index.html` | Home: search buses between two stops, sort, compare up to 3 |
| `bus.html` | One bus: ratings, reliability score, reviews, report, save |
| `routes.html` | Route list and route detail (stops, buses, updates, alternatives) |
| `login.html` | Log in / create account |
| `account.html` | Profile, saved buses/routes, my reviews and reports |
| `admin.html` | Admin panel (only for admins) |
| `config.js` | **The only file you edit** – your Supabase address and key |
| `app.js`, `style.css` | Shared code and styling |
| `sql/01_schema.sql` | The 17 tables (your relational schema) |
| `sql/02_security.sql` | Sign-up trigger, admin role, Row Level Security |
| `sql/03_views_and_search.sql` | Reliability score, rating views, bus search function |
| `sql/04_sample_data.sql` | Demo buses, routes, stops, fares, reviews (fictional) |
| `sql/00_reset.sql` | Only if you want to wipe everything and start over |

---

## PART A – Create the database (Supabase)

**A1. Account.** Go to **supabase.com** → *Start your project* → sign up (GitHub or email).

**A2. New project.** *New project* → name `bustrack` → choose a **Database password** (click *Generate* and **save it in a note**) → region: the closest one (e.g. Singapore) → plan: **Free** → *Create new project*. Wait 1–2 minutes until the dashboard finishes loading.

**A3. Let people sign up without email confirmation** (makes the demo smooth).
Left menu **Authentication** → **Sign In / Providers** (older layout: *Providers*) → **Email** → turn **OFF** "Confirm email" → **Save**.

**A4. Run the SQL files, in this order.** Left menu **SQL Editor** → **New query**.
For each of the four files:
1. Open the file from the `sql` folder with Notepad. Press `Ctrl+A`, then `Ctrl+C`.
2. In the SQL Editor click into the big box, `Ctrl+A` (to clear the old text), `Ctrl+V`.
3. Click **Run** (or `Ctrl+Enter`).
4. You should see **Success. No rows returned**. (Notices about "policy does not exist, skipping" are normal.) If a pop-up says the query contains *destructive operations* (file 02 does), click **Run this query** – it only removes policies that don't exist yet.

Order: **01_schema → 02_security → 03_views_and_search → 04_sample_data**. Use a **New query** each time.

**A5. Check.** Left menu **Table Editor** – you should see 17 tables (`app_user`, `bus`, `review`, …). Click `bus` → 8 rows. Click `fare` → hundreds of rows.

**A6. Copy two values** you will need later. Left menu **Project Settings** (gear) → **API** (or press the **Connect** button at the top):
- **Project URL** – looks like `https://abcdxyz.supabase.co`
- **anon / publishable key** – a long text starting with `eyJ…` (or `sb_publishable_…`)

Paste both in a note. ⚠️ **Never** use the *service_role* or *secret* key anywhere. The anon key is meant to be public; the security rules from file 02 protect your data.

---

## PART B – Put the files on GitHub

**B1.** Unzip `bustrack.zip` on your computer (right-click → *Extract All*).

**B2. Account.** github.com → *Sign up* (skip if you have one).

**B3. New repository.** Top-right **+** → **New repository** → name `bustrack` → **Public** → *Create repository*.

**B4. Upload.** On the empty repository page click **uploading an existing file**. Open the unzipped `bustrack` folder, select **everything inside it** (the HTML files, `app.js`, `style.css`, `config.js`, README, and the `sql` folder) and **drag them into the browser**. Wait for the upload bars to finish. *Commit changes* (green button).
Check: the repository front page lists the `.html` files **directly** (not inside another folder) plus the `sql` folder.

**B5. Put your Supabase values in `config.js`.** Click `config.js` → click the **pencil** icon (Edit) → replace the two placeholder texts with the Project URL and anon key from A6, keeping the quotation marks:

```js
window.BUSTRACK_CONFIG = {
  SUPABASE_URL: "https://abcdxyz.supabase.co",
  SUPABASE_ANON_KEY: "eyJ...your key..."
};
```
Click **Commit changes** → *Commit changes*.

---

## PART C – Publish on Vercel

**C1.** vercel.com → **Sign Up** → choose **Continue with GitHub** (plan: Hobby/free).
**C2.** **Add New… → Project** → find `bustrack` → **Import**.
**C3.** Leave everything as is, except **Framework Preset: Other**. (No build command, no output directory.) Click **Deploy**.
**C4.** After ~30 seconds you get a **Congratulations** page and a URL like `https://bustrack-yourname.vercel.app`. Open it – the home page should show stops in the drop-downs.

Any time you change a file on GitHub (pencil → commit), Vercel republishes by itself within a minute.

---

## PART D – Tell Supabase your website address

Supabase → **Authentication** → **URL Configuration**: set **Site URL** to your Vercel address and add the same address under **Redirect URLs** → **Save**.

---

## PART E – Create the admin account (you)

1. Open your website → **Log in / Sign up** → **Create account** with your email and a password.
2. Supabase → **SQL Editor** → New query:
   ```sql
   select make_admin('your.email@example.com');
   ```
   (use the exact email you just signed up with) → **Run**. You should see `… is now an admin`.
3. On the website **log out and log in again**. The menu now shows **Admin**.

Anyone else who signs up is a **passenger**. There is deliberately no way to become admin from the website – only this SQL, which only you can run.

---

## PART F – Demo script for your viva (≈5 minutes)

1. **Search & fares** – Home: From *Farmgate* → To *Shahbag* → Search. Show several buses and fares; sort by *Cheapest* / *Best rated*. Click **SQL used on this page** to show the join.
2. **Compare** – tick 2–3 buses → *Compare selected* (ratings per category, reliability score).
3. **Live update banner** – the yellow banners come from `route_update` rows that an admin published.
4. **Bus page** – click a bus: rating breakdown, routes served, operator contacts, reviews.
5. **Sign up as a new passenger** – write a review (watch the average and score change), send a report, save the bus; show **My account**.
6. **Admin** – log in as admin: verify/publish a route update, change a report's status, set a bus to *Maintenance* (it disappears from search).
7. **Security** – in Supabase *Table Editor* show `app_user` has no password column (Supabase Auth keeps it); explain RLS: a passenger cannot edit buses, read others' reports, or make themselves admin.
8. **Schema ↔ ER** – show `admin`/`passenger` as subclasses of `app_user` (8A), `fare` as a weak entity of `service`, `alternative_route` as a recursive M:N.

Reliability score formula (derived, not stored): `average of the 4 sub-ratings × 20 − 2 points per open (not dismissed) report`, minimum 0.

---

## PART G – If something goes wrong

| Problem | Fix |
|---|---|
| Page says "Almost there: connect the database" | `config.js` still has the placeholders. Redo B5 and wait a minute for Vercel. |
| "Invalid API key" | The key was pasted with a missing letter or extra space. Copy it again. Use the *anon/publishable* key. |
| Stop lists are empty | Files 01–04 not all run, or 02 failed. Table Editor → `bus_stop` should have 20 rows. Re-run in order (or run `00_reset.sql` first, then 01–04). |
| "Could not find the function search_buses" | File 03 not run, or wait ~1 minute / SQL Editor: `notify pgrst, 'reload schema';` and run. |
| Run 04 shows *"Demo accounts were skipped"* | Your Supabase refused the demo-user insert. Everything else still loads; reviews/reports are skipped. Create 2–3 accounts on the website and write a few reviews yourself. |
| Sign-up says "email rate limit exceeded" | Free Supabase limits emails. Make sure A3 (Confirm email OFF) is done; wait a few minutes. |
| I'm admin but can't write reviews | By design: admin and passenger are separate (disjoint) types. Use a second account as passenger. |
| I want to start from zero | SQL Editor: run `00_reset.sql`, then 01, 02, 03, 04. |
| Page is blank after editing | A typo in a file. On GitHub open the file → *History* → revert, or re-upload the original. |
| Free project paused | Supabase pauses free projects after a week of no use. Open the dashboard and click *Restore*. Open the site once before your viva. |

---

## Notes on design choices (good to say in the viva)

- **Password** is not a column: Supabase Auth keeps it (hashed). `app_user.user_id` equals the Auth id.
- A **trigger** on sign-up creates the `app_user` and `passenger` rows automatically.
- **Row Level Security** is the backend's access control: the browser talks to the database directly, so the database itself decides who may read or write.
- Extra constraints beyond the diagram: CHECKs on ratings (1–5), non-negative fares, `from_stop <> to_stop`; `fare.from_stop`/`to_stop` also reference `bus_stop`; `route_number` is unique.
- All buses, operators and people in the sample data are **fictional**.
