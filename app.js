/* =====================================================================
   BusTrack shared helpers. Every page calls BT.boot(...) first.
   ===================================================================== */
const BT = (() => {
  const cfg = window.BUSTRACK_CONFIG || {};
  const configured = !!cfg.SUPABASE_URL && !!cfg.SUPABASE_ANON_KEY &&
    !cfg.SUPABASE_URL.includes("YOUR-PROJECT") && !cfg.SUPABASE_ANON_KEY.startsWith("PASTE-");
  let sb = null;

  // ---- small utilities --------------------------------------------------
  // Escape text before putting it into HTML (blocks script injection from user comments).
  const esc = (v) => String(v ?? "").replace(/[&<>"']/g, (c) =>
    ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));

  const num = (v, d = 1) => (v === null || v === undefined || v === "") ? "–" : Number(v).toFixed(d);
  const taka = (v) => (v === null || v === undefined) ? "–" : "৳" + Number(v).toFixed(0);

  function fmtTime(t) {                       // "06:30:00" -> "6:30 AM"
    if (!t) return "–";
    const [h, m] = t.split(":").map(Number);
    return `${((h + 11) % 12) + 1}:${String(m).padStart(2, "0")} ${h < 12 ? "AM" : "PM"}`;
  }
  const fmtDate = (iso) => iso ? new Date(iso).toLocaleString("en-GB",
    { day: "2-digit", month: "short", year: "numeric", hour: "2-digit", minute: "2-digit" }) : "–";

  function stars(n) {                         // 4.4 -> ★★★★☆
    const r = Math.round(Number(n) || 0);
    return `<span class="stars" title="${num(n, 2)} / 5">` +
      "★".repeat(r) + `<span class="off">${"★".repeat(5 - r)}</span></span>`;
  }
  function scoreBadge(s) {
    if (s === null || s === undefined) return `<span class="score none" title="No reviews yet">n/a</span>`;
    const cls = s >= 75 ? "hi" : s >= 55 ? "mid" : "lo";
    return `<span class="score ${cls}" title="Reliability score (0-100)">${Number(s).toFixed(0)}</span>`;
  }
  const bar = (v) => `<div class="rating-bar"><div style="width:${Math.min(100, (Number(v) || 0) * 20)}%"></div></div>`;
  const param = (k) => new URLSearchParams(location.search).get(k);
  const $ = (sel, root = document) => root.querySelector(sel);

  function alertBox(msg, type = "danger", target = "#alerts") {
    const el = typeof target === "string" ? $(target) : target;
    if (!el) return;
    el.innerHTML = `<div class="alert alert-${type} alert-dismissible fade show" role="alert">
      ${esc(msg)}<button type="button" class="btn-close" data-bs-dismiss="alert"></button></div>`;
    window.scrollTo({ top: 0, behavior: "smooth" });
  }

  // Throw a readable error when Supabase returns one.
  function must(res) {
    if (res.error) throw new Error(res.error.message || String(res.error));
    return res.data;
  }

  // Collapsible box that shows the SQL behind a page (nice for the viva).
  function sqlBox(queries) {
    const host = $("#sql-box");
    if (!host) return;
    host.innerHTML = `<details class="sql-box"><summary>SQL used on this page</summary><pre>${esc(queries.join("\n\n"))}</pre></details>`;
  }

  // ---- layout -----------------------------------------------------------
  function renderNav(active, ctx) {
    const link = (href, key, label) =>
      `<li class="nav-item"><a class="nav-link ${active === key ? "active" : ""}" href="${href}">${label}</a></li>`;
    let right = `<li class="nav-item"><a class="btn btn-sm btn-warning" href="login.html">Log in / Sign up</a></li>`;
    if (ctx.user) {
      right = `<li class="nav-item d-flex align-items-center me-2 text-white-50 small">${esc(ctx.profile?.name || ctx.user.email)}
                 <span class="badge ms-2 ${ctx.role === "admin" ? "bg-warning text-dark" : "bg-light text-dark"}">${ctx.role}</span></li>
               <li class="nav-item"><button id="logout-btn" class="btn btn-sm btn-outline-light">Log out</button></li>`;
    }
    $("#site-nav").innerHTML = `
      <nav class="navbar navbar-expand-md bt-nav navbar-dark">
        <div class="container">
          <a class="navbar-brand" href="index.html">🚌 Bus<span>Track</span></a>
          <button class="navbar-toggler" data-bs-toggle="collapse" data-bs-target="#nav-menu"><span class="navbar-toggler-icon"></span></button>
          <div class="collapse navbar-collapse" id="nav-menu">
            <ul class="navbar-nav me-auto">
              ${link("index.html", "home", "Find a bus")}
              ${link("routes.html", "routes", "Routes")}
              ${ctx.user ? link("account.html", "account", "My account") : ""}
              ${ctx.role === "admin" ? link("admin.html", "admin", "Admin") + link("manage.html", "manage", "Manage data") : ""}
            </ul>
            <ul class="navbar-nav align-items-md-center gap-1">${right}</ul>
          </div>
        </div>
      </nav>`;
    const out = $("#logout-btn");
    if (out) out.onclick = async () => { await sb.auth.signOut(); location.href = "index.html"; };
    $("#site-footer").innerHTML =
      `<div class="container py-4 text-center">BusTrack · CSE370 Database Systems project · all demo data is fictional</div>`;
  }

  // ---- boot -------------------------------------------------------------
  // opts: { requireLogin, requireAdmin }
  // Returns { sb, user, profile, role } where role is guest | passenger | admin,
  // or null when the page should stop (not configured / not allowed).
  async function boot(active, opts = {}) {
    const ctx = { sb: null, user: null, profile: null, role: "guest" };
    if (!configured) {
      renderNav(active, ctx);
      $("#app").innerHTML = `<div class="alert alert-warning mt-4"><h5>Almost there: connect the database</h5>
        Open <code>config.js</code> and paste your Supabase <b>Project URL</b> and <b>anon public key</b>
        (Supabase → Project Settings → API), then reload this page.</div>`;
      return null;
    }
    sb = supabase.createClient(cfg.SUPABASE_URL, cfg.SUPABASE_ANON_KEY);
    ctx.sb = sb;
    try {
      const { data } = await sb.auth.getSession();
      ctx.user = data.session ? data.session.user : null;
      if (ctx.user) {
        const [p, a] = await Promise.all([
          sb.from("app_user").select("user_id,name,email,phone").eq("user_id", ctx.user.id).maybeSingle(),
          sb.from("admin").select("user_id").eq("user_id", ctx.user.id).maybeSingle()
        ]);
        ctx.profile = p.data;
        ctx.role = a.data ? "admin" : "passenger";
      }
    } catch (e) { console.error(e); }
    renderNav(active, ctx);

    if ((opts.requireLogin || opts.requireAdmin) && !ctx.user) {
      location.href = "login.html?next=" + encodeURIComponent(location.pathname.split("/").pop() + location.search);
      return null;
    }
    if (opts.requireAdmin && ctx.role !== "admin") {
      $("#app").innerHTML = `<div class="alert alert-danger mt-4">This page is for admins only.</div>`;
      return null;
    }
    return ctx;
  }

  return { esc, num, taka, fmtTime, fmtDate, stars, scoreBadge, bar, param, $, alertBox, must, sqlBox, boot,
           get sb() { return sb; } };
})();
