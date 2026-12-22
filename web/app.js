const API_BASE = window.location.origin;
const TOKEN_KEY = "fitx_admin_jwt";
const SIDEBAR_KEY = "fitx_sidebar_collapsed";

const state = {
  token: localStorage.getItem(TOKEN_KEY) || "",
  overview: null,
  activeView: "overview",
  globalBranch: "ALL",
  timeframe: "7D",
  biGroup: "ALL",
  memberQuery: "",
  memberFilter: "ALL",
  memberClub: "ALL",
  memberSafety: "ALL",
  memberCohort: "ALL",
  memberSort: "NAME",
  ticketStatus: "ALL",
  ticketCategory: "ALL",
  ticketPriority: "ALL",
  ticketQuery: "",
  sdMode: "INBOX",
  selectedTicketID: "",
  classView: "CARDS",
  classCat: "ALL",
  classClub: "ALL",
  classOcc: "ALL",
  classQuery: "",
  coachStatus: "ALL",
  coachClub: "ALL",
  coachQuery: "",
  clubCrowd: "ALL",
  clubCity: "ALL",
  clubQuery: "",
  payStatus: "ALL",
  payMethod: "ALL",
  payQuery: "",
  ptStatus: "ALL",
  bcPreviewMode: "LOCK",
};

const VIEW_META = {
  overview: ["Overview & Live 24/7 Gate", "Real-time operational telemetry synced with FITX iOS App"],
  analytics: ["Analytics & Business Intelligence", "Pengelompokan chart cerdas: Demand 24/7, Revenue & Funnel, serta Performa Studio"],
  members: ["Members CRM", "Onboarding, kepatuhan 24/7 (PAR-Q & darurat), reset strike, freeze, & ekspor CSV"],
  services: ["Service Desk & Member Care", "Kelola Free Trial leads, cuti medis, laporan fasilitas, & notifikasi penyelesaian iOS"],
  classes: ["Classes & Studio Ops", "Kelola jadwal Pilates Reformer, Les Mills, edit/hapus kelas, & roster check-in"],
  coaches: ["Coaches & Personal Trainers", "Kelola profil coach, cabang penugasan, slot PT 1-on-1, & akun iOS Coach Mode"],
  clubs: ["Clubs & Crowd Control", "Atur keramaian 10 cabang FITX 24/7 secara langsung ke iOS"],
  payments: ["Finance, Midtrans & Plans", "Ledger pembayaran Midtrans, settle pending VA, edit harga paket, & sesi PT"],
  broadcast: ["Broadcast Push Notification", "Segmentasi audiens, template kampanye, live iOS preview, & log pengiriman"],
};

const CLASS_ART = {
  workout_pilates: "assets/workout_pilates.jpg",
  workout_strength: "assets/workout_strength.jpg",
  workout_muaythai: "assets/workout_muaythai.jpg",
  workout_cardio: "assets/workout_cardio.jpg",
  workout_yoga: "assets/workout_yoga.jpg",
  cat_all: "assets/cat_all.jpg",
};

const TIMEFRAME_MULT = { TODAY: 0.25, "7D": 1, "30D": 4.2, "90D": 12.5 };

const $ = (sel) => document.querySelector(sel);
const $$ = (sel) => Array.from(document.querySelectorAll(sel));

function esc(str) {
  return String(str ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

function initials(name) {
  return String(name || "FX")
    .trim()
    .split(/\s+/)
    .slice(0, 2)
    .map((w) => w[0] || "")
    .join("")
    .toUpperCase();
}

function formatIDR(amount) {
  return "Rp " + Number(amount || 0).toLocaleString("id-ID");
}

function formatCompactIDR(amount) {
  const n = Number(amount || 0);
  if (n >= 1e9) return `Rp ${(n / 1e9).toFixed(1)}M`;
  if (n >= 1e6) return `Rp ${(n / 1e6).toFixed(1)}jt`;
  if (n >= 1e3) return `Rp ${Math.round(n / 1e3)}rb`;
  return formatIDR(n);
}

function downloadCSV(filename, headers, rows) {
  const csvCell = (v) => `"${String(v ?? "").replace(/"/g, '""')}"`;
  const lines = [headers.map(csvCell).join(","), ...rows.map((r) => r.map(csvCell).join(","))];
  const blob = new Blob([lines.join("\n")], { type: "text/csv;charset=utf-8;" });
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  URL.revokeObjectURL(url);
  showToast(`CSV diunduh: ${filename}`);
}

function updateClock() {
  const now = new Date();
  const time = now.toLocaleTimeString("id-ID", { hour: "2-digit", minute: "2-digit", hour12: false });
  const day = now.toLocaleDateString("en-GB", { weekday: "short", day: "numeric", month: "short" });
  const el = $("#live-clock");
  if (el) el.textContent = `${time} WIB • ${day}`;
}
updateClock();
setInterval(updateClock, 15000);

let toastTimer;
function showToast(msg) {
  const el = $("#toast");
  el.textContent = msg;
  el.hidden = false;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => {
    el.hidden = true;
  }, 2900);
}

async function api(method, path, body) {
  const headers = { "Content-Type": "application/json" };
  if (state.token) {
    headers.Authorization = `Bearer ${state.token}`;
  }
  const res = await fetch(`${API_BASE}${path}`, {
    method,
    headers,
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    throw new Error(data.error || `HTTP ${res.status}`);
  }
  return data;
}

function setLoggedIn(isIn) {
  $("#login-screen").hidden = isIn;
  $("#app-shell").hidden = !isIn;
}

async function loadOverview() {
  const data = await api("GET", "/api/v1/admin/overview");
  state.overview = data;
  if (data.operator.role === "CLUB_STAFF" && data.operator.assigned_club_id && state.globalBranch === "ALL") {
    state.globalBranch = data.operator.assigned_club_id;
  }
  renderAll();
}

function isHQ() {
  return state.overview?.operator?.role === "SUPER_ADMIN";
}

function canEditClub(clubID) {
  if (isHQ()) return true;
  return state.overview?.operator?.assigned_club_id === clubID;
}

function branchMultiplier() {
  return state.globalBranch === "ALL" ? 1 : 0.24;
}

function scopedData(ov) {
  const br = state.globalBranch;
  if (br === "ALL") {
    return {
      members: ov.members,
      classes: ov.classes,
      coaches: ov.coaches || [],
      checkins: ov.checkins,
      tickets: ov.tickets || [],
      payments: ov.payments,
      clubs: ov.clubs,
    };
  }
  const memberIDs = new Set(ov.members.filter((m) => m.home_club_id === br).map((m) => m.id));
  return {
    members: ov.members.filter((m) => m.home_club_id === br),
    classes: ov.classes.filter((c) => c.club_id === br),
    coaches: (ov.coaches || []).filter((c) => c.club_id === br),
    checkins: ov.checkins.filter((ci) => ci.club_id === br),
    tickets: (ov.tickets || []).filter((t) => t.club_id === br),
    payments: ov.payments.filter((p) => memberIDs.has(p.user_id)),
    clubs: ov.clubs.filter((c) => c.id === br),
  };
}

function renderAll() {
  const ov = state.overview;
  if (!ov) return;

  $("#op-name").textContent = ov.operator.name;
  $("#op-avatar").textContent = initials(ov.operator.name);
  $("#op-role").textContent = `${ov.operator.role}${ov.operator.assigned_club_id ? ` • ${ov.operator.assigned_club_id.toUpperCase()}` : " • ALL 10 CLUBS"}`;
  $("#scope-badge").textContent = ov.scope === "HQ" ? "HQ COMMAND • ALL 10 CLUBS" : `BRANCH • ${(ov.operator.assigned_club_id || "").toUpperCase()}`;

  $("#nav-count-gate").textContent = String(ov.kpis.today_checkins);
  $("#nav-count-members").textContent = String(ov.kpis.total_members);
  $("#nav-count-tickets").textContent = String(ov.kpis.open_tickets || 0);
  $("#nav-count-classes").textContent = String(ov.classes.length);
  $("#nav-count-coaches").textContent = String((ov.coaches || []).length);
  $("#nav-count-clubs").textContent = String(ov.clubs.length);
  $("#nav-count-payments").textContent = String(ov.payments.length);

  populateSelects(ov);
  renderOverview(ov);
  renderAnalyticsBI(ov);
  renderMembers(ov);
  renderTickets(ov);
  renderClasses(ov);
  renderCoaches(ov);
  renderClubs(ov);
  renderPaymentsAndPT(ov);
  renderBroadcastLog(ov);
}

// ===== Shared Interactive SVG Chart Builders =====

function sparklineSVG(points, strokeColor) {
  const max = Math.max(...points, 1);
  const min = Math.min(...points, 0);
  const span = Math.max(1, max - min);
  const step = 76 / Math.max(1, points.length - 1);
  const coords = points.map((v, i) => `${(1 + i * step).toFixed(1)},${(30 - ((v - min) / span) * 24).toFixed(1)}`);
  return `
    <svg class="sparkline" viewBox="0 0 78 34" aria-hidden="true">
      <polyline fill="none" stroke="${strokeColor}" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" points="${coords.join(" ")}"/>
    </svg>
  `;
}

function buildDualTrafficSVG(ov, targetElID, peakPillID) {
  const scoped = scopedData(ov);
  const mult = branchMultiplier() * (state.timeframe === "TODAY" ? 0.85 : state.timeframe === "7D" ? 1 : state.timeframe === "30D" ? 1.25 : 1.4);
  const base = [14, 10, 8, 7, 11, 26, 54, 74, 62, 46, 38, 44, 52, 42, 48, 62, 82, 98, 116, 108, 84, 58, 34, 22]
    .map((v) => Math.max(2, Math.round(v * mult)));
  const curHour = new Date().getHours();
  base[curHour] = Math.round(base[curHour] + scoped.checkins.length * 6);
  const maxVal = Math.max(...base, 1);

  const w = 680;
  const h = 220;
  const padX = 18;
  const chartH = 174;
  const slotW = (w - padX * 2) / 24;
  const barW = Math.max(10, slotW - 8);
  const gradId = `barGrad_${targetElID}`;
  const areaId = `areaGrad_${targetElID}`;

  const centers = base.map((val, hr) => {
    const bh = Math.max(8, Math.round((val / maxVal) * (chartH - 22)));
    const cx = padX + hr * slotW + slotW / 2;
    const y = chartH - bh;
    return { hr, val, bh, cx, y };
  });

  // Smooth cubic curve path over hourly centers
  let lineD = `M ${centers[0].cx.toFixed(1)} ${centers[0].y.toFixed(1)}`;
  for (let i = 1; i < centers.length; i++) {
    const p0 = centers[i - 1];
    const p1 = centers[i];
    const mx = ((p0.cx + p1.cx) / 2).toFixed(1);
    lineD += ` C ${mx} ${p0.y.toFixed(1)}, ${mx} ${p1.y.toFixed(1)}, ${p1.cx.toFixed(1)} ${p1.y.toFixed(1)}`;
  }
  const areaD = `${lineD} L ${centers[centers.length - 1].cx.toFixed(1)} ${chartH} L ${centers[0].cx.toFixed(1)} ${chartH} Z`;

  const bars = centers.map((pt) => {
    const x = pt.cx - barW / 2;
    const isPeak = pt.val === maxVal;
    const isNow = pt.hr === curHour;
    const fill = isPeak ? "#abf900" : isNow ? "#22d3ee" : `url(#${gradId})`;
    const estClasses = Math.max(1, Math.round(pt.val * 0.34));
    const hrLabel = `${String(pt.hr).padStart(2, "0")}:00 WIB`;
    const tipTitle = `${hrLabel}${isPeak ? " • PEAK HOUR" : isNow ? " • LIVE NOW" : ""}`;
    const tipBody = `${pt.val} gate taps • ~${estClasses} studio auto check-ins`;
    const xLabel = pt.hr % 3 === 0 ? `<text x="${pt.cx.toFixed(1)}" y="${h - 8}" text-anchor="middle" fill="#8b95a7" font-size="10" font-weight="600">${String(pt.hr).padStart(2, "0")}:00</text>` : "";
    return `
      <g>
        <rect class="bar-rect" x="${x.toFixed(1)}" y="${pt.y}" width="${barW.toFixed(1)}" height="${pt.bh}" rx="5" fill="${fill}"
          data-tip-title="${esc(tipTitle)}" data-tip-body="${esc(tipBody)}"/>
        ${isPeak || isNow ? `<circle cx="${pt.cx.toFixed(1)}" cy="${pt.y}" r="4.5" fill="${isPeak ? "#abf900" : "#22d3ee"}" stroke="#07090d" stroke-width="2"/>` : ""}
        ${xLabel}
      </g>
    `;
  }).join("");

  const peakPt = centers.reduce((a, b) => (b.val > a.val ? b : a), centers[0]);
  const pillEl = document.getElementById(peakPillID);
  if (pillEl) pillEl.textContent = `Peak: ${String(peakPt.hr).padStart(2, "0")}:00 WIB (${peakPt.val} taps)`;

  document.getElementById(targetElID).innerHTML = `
    <svg class="traffic-svg" viewBox="0 0 ${w} ${h}" preserveAspectRatio="none" role="img" aria-label="24/7 turnstile traffic chart">
      <defs>
        <linearGradient id="${gradId}" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stop-color="#abf900" stop-opacity="0.62"/>
          <stop offset="100%" stop-color="#abf900" stop-opacity="0.08"/>
        </linearGradient>
        <linearGradient id="${areaId}" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stop-color="#22d3ee" stop-opacity="0.22"/>
          <stop offset="100%" stop-color="#22d3ee" stop-opacity="0.0"/>
        </linearGradient>
      </defs>
      <line x1="${padX}" y1="${chartH}" x2="${w - padX}" y2="${chartH}" stroke="rgba(255,255,255,0.09)"/>
      <line x1="${padX}" y1="${chartH * 0.5}" x2="${w - padX}" y2="${chartH * 0.5}" stroke="rgba(255,255,255,0.05)" stroke-dasharray="4 4"/>
      <path d="${areaD}" fill="url(#${areaId})"/>
      ${bars}
      <path d="${lineD}" fill="none" stroke="#22d3ee" stroke-width="2" stroke-opacity="0.85" pointer-events="none"/>
    </svg>
  `;
}

function renderRevenueDonut(ov) {
  const scoped = scopedData(ov);
  const buckets = {
    "Pilatex Reformer": { amount: 0, color: "#abf900" },
    "All-Club 24/7": { amount: 0, color: "#22d3ee" },
    "Personal Trainer": { amount: 0, color: "#fb923c" },
  };
  let paidTotal = 0;
  for (const p of scoped.payments) {
    if (p.status !== "PAID") continue;
    paidTotal += p.amount_idr;
    if (p.plan_id.includes("pilatex")) buckets["Pilatex Reformer"].amount += p.amount_idr;
    else if (p.plan_id.includes("pt")) buckets["Personal Trainer"].amount += p.amount_idr;
    else buckets["All-Club 24/7"].amount += p.amount_idr;
  }
  const entries = Object.entries(buckets);
  const denom = paidTotal || 1;
  const r = 64;
  const circ = 2 * Math.PI * r;
  let offset = 0;

  const rings = entries.map(([label, v]) => {
    const seg = (v.amount / denom) * circ;
    const pct = Math.round((v.amount / denom) * 100);
    const dash = `${seg.toFixed(1)} ${(circ - seg).toFixed(1)}`;
    const out = `<circle class="bar-rect" cx="84" cy="84" r="${r}" fill="none" stroke="${v.color}" stroke-width="17"
      stroke-dasharray="${dash}" stroke-dashoffset="${(-offset).toFixed(1)}" transform="rotate(-90 84 84)"
      data-tip-title="${esc(label)}" data-tip-body="${esc(formatIDR(v.amount))} (${pct}% dari revenue lunas)"/>`;
    offset += seg;
    return out;
  }).join("");

  const legend = entries.map(([label, v]) => {
    const pct = Math.round((v.amount / denom) * 100);
    return `
      <div class="legend-item">
        <span class="legend-left"><span class="dot" style="background:${v.color}"></span> ${esc(label)}</span>
        <strong class="mono">${pct}%</strong>
      </div>
    `;
  }).join("");

  $("#revenue-donut").innerHTML = `
    <div class="donut-wrap">
      <svg viewBox="0 0 168 168" width="168" height="168" aria-label="Revenue breakdown donut chart">
        <circle cx="84" cy="84" r="${r}" fill="none" stroke="rgba(255,255,255,0.07)" stroke-width="17"/>
        ${rings}
      </svg>
      <div class="donut-center">
        <strong>${esc(formatCompactIDR(paidTotal))}</strong>
        <span>Paid Total</span>
      </div>
    </div>
    <div class="donut-legend">${legend}</div>
  `;
}

// ===== View 1: Overview =====

function renderOverview(ov) {
  const scoped = scopedData(ov);
  const paidRev = scoped.payments.filter((p) => p.status === "PAID").reduce((s, p) => s + p.amount_idr, 0);
  const activeMem = scoped.members.filter((m) => m.membership_status !== "FROZEN").length;
  const frozenMem = scoped.members.length - activeMem;
  const openTkt = scoped.tickets.filter((t) => t.status !== "RESOLVED").length;

  const branchLabel = state.globalBranch === "ALL"
    ? `${ov.clubs.length}/10 FITX Clubs Online 24/7`
    : `${(ov.clubs.find((c) => c.id === state.globalBranch)?.name || state.globalBranch)} Focus`;
  $("#exec-greeting").textContent = `Welcome back, ${ov.operator.name}`;
  $("#exec-summary").textContent = `${branchLabel} • ${openTkt} tiket layanan aktif • Filter waktu: ${state.timeframe}`;

  const totalCap = scoped.classes.reduce((s, c) => s + c.capacity, 0) || 1;
  const totalBooked = scoped.classes.reduce((s, c) => s + c.booked_count, 0);
  const occPct = Math.round((totalBooked / totalCap) * 100);

  $("#kpi-grid").innerHTML = `
    <article class="kpi-card">
      <div class="kpi-top">
        <span class="kpi-icon"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87"/></svg></span>
        <span class="trend-pill">+14.2%</span>
      </div>
      <div class="kpi-bottom">
        <div>
          <div class="kpi-label">Active Members</div>
          <div class="kpi-value">${activeMem} <span class="muted" style="font-size:0.95rem">/ ${scoped.members.length}</span></div>
          <div class="kpi-sub">${frozenMem} frozen • ${openTkt} tiket layanan</div>
        </div>
        ${sparklineSVG([12, 15, 14, 18, 21, 24, 29], "#abf900")}
      </div>
    </article>

    <article class="kpi-card">
      <div class="kpi-top">
        <span class="kpi-icon cyan"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><path d="M14 14h3v3h-3zm4 4h3v3h-3z"/></svg></span>
        <span class="trend-pill" style="color:var(--cyan);background:var(--cyan-soft)">24/7 QR</span>
      </div>
      <div class="kpi-bottom">
        <div>
          <div class="kpi-label">Gate Check-Ins</div>
          <div class="kpi-value">${scoped.checkins.length}</div>
          <div class="kpi-sub">Redis Anti-Replay Active</div>
        </div>
        ${sparklineSVG([5, 9, 13, 12, 18, 24, 28 + scoped.checkins.length * 4], "#22d3ee")}
      </div>
    </article>

    <article class="kpi-card">
      <div class="kpi-top">
        <span class="kpi-icon"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="2" y="5" width="20" height="14" rx="2"/><path d="M2 10h20"/></svg></span>
        <span class="trend-pill">Midtrans</span>
      </div>
      <div class="kpi-bottom">
        <div>
          <div class="kpi-label">Settled Revenue</div>
          <div class="kpi-value">${esc(formatIDR(paidRev))}</div>
          <div class="kpi-sub">${scoped.payments.length} orders (${scoped.payments.filter((p) => p.status === "PENDING").length} pending)</div>
        </div>
        ${sparklineSVG([8, 12, 15, 16, 22, 27, 33], "#abf900")}
      </div>
    </article>

    <article class="kpi-card">
      <div class="kpi-top">
        <span class="kpi-icon orange"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M13 2 3 14h9l-1 8 10-12h-9l1-8z"/></svg></span>
        <span class="trend-pill" style="color:var(--orange);background:var(--orange-soft)">${occPct}% Fill</span>
      </div>
      <div class="kpi-bottom">
        <div>
          <div class="kpi-label">Studio Occupancy</div>
          <div class="kpi-value">${totalBooked} <span class="muted" style="font-size:0.95rem">/ ${totalCap}</span></div>
          <div class="kpi-sub">${scoped.classes.length} kelas • ${ov.kpis.scheduled_pt} PT aktif</div>
        </div>
        ${sparklineSVG([11, 14, 16, 17, 21, 20, 26], "#fb923c")}
      </div>
    </article>
  `;

  buildDualTrafficSVG(ov, "traffic-chart", "peak-pill");
  renderRevenueDonut(ov);

  $("#gate-tbody").innerHTML = scoped.checkins.length
    ? scoped.checkins.map((c) => `
      <tr>
        <td class="mono">${esc(c.checked_in_at)}</td>
        <td>
          <div class="member-cell">
            <div class="avatar-circle avatar-sm">${esc(initials(c.member_name))}</div>
            <div>
              <strong>${esc(c.member_name)}</strong>
              <div class="muted tiny mono">${esc(c.user_id)}</div>
            </div>
          </div>
        </td>
        <td>${esc(c.club_name)}</td>
        <td>${(c.auto_checked_in_classes && c.auto_checked_in_classes.length)
          ? `<span class="badge badge-lime">${esc(c.auto_checked_in_classes.join(", "))}</span>`
          : `<span class="badge">Gym Floor 24/7</span>`}</td>
      </tr>
    `).join("")
    : `<tr><td colspan="4" class="muted">Belum ada tap Gate 24/7 di cabang ini.</td></tr>`;

  $("#overview-clubs").innerHTML = scoped.clubs.slice(0, 6).map((club) => renderClubMiniRow(club)).join("");
}

// ===== View 1B: Smart-Grouped Analytics & BI =====

function renderAnalyticsBI(ov) {
  const scoped = scopedData(ov);
  const brName = state.globalBranch === "ALL" ? "All 10 Clubs" : (ov.clubs.find((c) => c.id === state.globalBranch)?.name || state.globalBranch);
  $("#bi-scope-caption").textContent = `Scope: ${brName} • ${state.timeframe}`;

  // Apply smart group filter visibility
  $$("[data-bi-section]").forEach((sec) => {
    sec.hidden = state.biGroup !== "ALL" && sec.dataset.biSection !== state.biGroup;
  });

  // Dynamic Executive Auto-Insights
  const topClass = [...scoped.classes].sort((a, b) => (b.booked_count / Math.max(1, b.capacity)) - (a.booked_count / Math.max(1, a.capacity)))[0];
  const safetyGaps = scoped.members.filter((m) => !m.health_waiver_signed || !m.emergency_contact_name).length;
  const pendingPay = scoped.payments.filter((p) => p.status === "PENDING");
  const pendingSum = pendingPay.reduce((s, p) => s + p.amount_idr, 0);

  $("#bi-insights-grid").innerHTML = `
    <article class="insight-card">
      <span class="insight-kicker">Highest Studio Demand</span>
      <strong>${esc(topClass ? topClass.title : "Les Mills BODYPUMP")}</strong>
      <p class="muted tiny">${topClass ? `${Math.round((topClass.booked_count / Math.max(1, topClass.capacity)) * 100)}% terisi (${topClass.booked_count}/${topClass.capacity}) — pertimbangkan tambah slot jam 19:30.` : "Semua studio optimal."}</p>
    </article>
    <article class="insight-card cyan">
      <span class="insight-kicker">24/7 Peak Window</span>
      <strong>18:00 – 20:00 WIB (After-Work Surge)</strong>
      <p class="muted tiny">Okupansi rata-rata mencapai 88–94% di hari kerja; jam subuh 05:00–07:00 naik +19%.</p>
    </article>
    <article class="insight-card orange">
      <span class="insight-kicker">Actionable Ops Alert</span>
      <strong>${safetyGaps} Safety Gap • ${pendingPay.length} Pending VA</strong>
      <p class="muted tiny">${pendingPay.length > 0 ? `${formatIDR(pendingSum)} menunggu settle di Finance` : "Semua invoice lunas"} • ${safetyGaps} member perlu lengkapi PAR-Q/Kontak Darurat.</p>
    </article>
  `;

  // Group 1: Dual Traffic Chart + 7-Day x 6-Block Utilization Heatmap
  buildDualTrafficSVG(ov, "bi-traffic-chart", "bi-peak-badge");
  renderHeatmap();

  // Group 2: Multi-Series Stacked Revenue + Member Conversion Funnel
  renderStackedRevenueChart(ov);
  renderConversionFunnel(ov);

  // Group 3: Studio Category Occupancy Ranking + 10-Club Performance Matrix
  renderStudioCategoryRanking(scoped);
  renderBranchBenchmarkMatrix(ov);
}

function renderHeatmap() {
  const days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
  const blocks = ["00–04", "04–08", "08–12", "12–16", "16–20", "20–24"];
  const matrix = [
    [14, 58, 42, 36, 92, 54],
    [12, 62, 46, 38, 95, 58],
    [15, 64, 44, 40, 91, 52],
    [14, 59, 45, 42, 88, 56],
    [18, 55, 48, 46, 84, 66],
    [22, 48, 86, 74, 68, 45],
    [18, 36, 78, 66, 58, 34],
  ];
  const brShift = state.globalBranch === "ALL" ? 0 : (state.globalBranch.charCodeAt(0) % 11) - 5;

  const cellStyle = (pct) => {
    if (pct >= 80) return "background:rgba(171,249,0,0.88);color:#090b0f;";
    if (pct >= 60) return "background:rgba(171,249,0,0.46);color:#f4f7fb;";
    if (pct >= 40) return "background:rgba(34,211,238,0.28);color:#e6f9fc;";
    if (pct >= 20) return "background:rgba(34,211,238,0.12);color:#9fb6c4;";
    return "background:rgba(255,255,255,0.04);color:#6e7788;";
  };

  let html = `<div class="heatmap-grid"><span></span>${blocks.map((b) => `<span class="hm-head">${b}</span>`).join("")}`;
  days.forEach((d, rIdx) => {
    html += `<span class="hm-day">${d}</span>`;
    blocks.forEach((b, cIdx) => {
      const pct = Math.max(8, Math.min(99, matrix[rIdx][cIdx] + brShift));
      const status = pct >= 80 ? "Peak Load" : pct >= 55 ? "Busy" : pct >= 30 ? "Moderate" : "Quiet 24/7";
      html += `<div class="hm-cell" style="${cellStyle(pct)}" data-tip-title="${d} • ${b} WIB" data-tip-body="${pct}% club utilization (${status})">${pct}%</div>`;
    });
  });
  html += `</div>
    <div class="hm-scale">
      <span>Quiet</span>
      <i style="background:rgba(255,255,255,0.06)"></i>
      <i style="background:rgba(34,211,238,0.25)"></i>
      <i style="background:rgba(171,249,0,0.45)"></i>
      <i style="background:rgba(171,249,0,0.9)"></i>
      <span>Peak (90%+)</span>
    </div>`;
  $("#bi-heatmap").innerHTML = html;
}

function renderStackedRevenueChart(ov) {
  const scoped = scopedData(ov);
  const tf = state.timeframe;
  const mult = TIMEFRAME_MULT[tf] * branchMultiplier();
  const labels = tf === "TODAY"
    ? ["06h", "09h", "12h", "15h", "18h", "21h"]
    : tf === "7D"
      ? ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
      : tf === "30D"
        ? ["W1", "W2", "W3", "W4"]
        : ["Oct", "Nov", "Dec"];

  const livePaid = scoped.payments.filter((p) => p.status === "PAID").reduce((s, p) => s + p.amount_idr, 0);
  const series = labels.map((lbl, idx) => {
    const wave = 0.8 + ((idx * 37) % 45) / 100;
    const allClub = Math.round(1450000 * mult * wave);
    const pilatex = Math.round(1150000 * mult * (0.75 + ((idx * 23) % 50) / 100));
    const pt = Math.round(920000 * mult * (0.7 + ((idx * 19) % 55) / 100));
    const boost = idx === labels.length - 1 ? livePaid : 0;
    return { lbl, allClub, pilatex: pilatex + Math.round(boost * 0.4), pt: pt + Math.round(boost * 0.6) };
  });

  const maxTotal = Math.max(...series.map((s) => s.allClub + s.pilatex + s.pt), 1);
  const w = 640;
  const h = 215;
  const padX = 24;
  const chartH = 168;
  const slotW = (w - padX * 2) / series.length;
  const barW = Math.min(44, Math.max(18, slotW * 0.48));

  const trendPts = [];
  const groups = series.map((s, i) => {
    const total = s.allClub + s.pilatex + s.pt;
    const cx = padX + i * slotW + slotW / 2;
    const x = cx - barW / 2;
    const hClub = Math.max(4, Math.round((s.allClub / maxTotal) * (chartH - 22)));
    const hPil = Math.max(4, Math.round((s.pilatex / maxTotal) * (chartH - 22)));
    const hPT = Math.max(4, Math.round((s.pt / maxTotal) * (chartH - 22)));
    const yClub = chartH - hClub;
    const yPil = yClub - hPil;
    const yPT = yPil - hPT;
    trendPts.push(`${cx.toFixed(1)},${(yPT - 4).toFixed(1)}`);

    const tip = `Total ${formatIDR(total)} • All-Club ${formatCompactIDR(s.allClub)}, Pilatex ${formatCompactIDR(s.pilatex)}, PT ${formatCompactIDR(s.pt)}`;
    return `
      <g class="bar-rect" data-tip-title="${esc(s.lbl)} Revenue Breakdown" data-tip-body="${esc(tip)}">
        <rect x="${x.toFixed(1)}" y="${yClub}" width="${barW.toFixed(1)}" height="${hClub}" rx="4" fill="#22d3ee" fill-opacity="0.88"/>
        <rect x="${x.toFixed(1)}" y="${yPil}" width="${barW.toFixed(1)}" height="${hPil}" rx="4" fill="#abf900" fill-opacity="0.92"/>
        <rect x="${x.toFixed(1)}" y="${yPT}" width="${barW.toFixed(1)}" height="${hPT}" rx="4" fill="#fb923c" fill-opacity="0.92"/>
        <text x="${cx.toFixed(1)}" y="${h - 10}" text-anchor="middle" fill="#8b95a7" font-size="11" font-weight="700">${esc(s.lbl)}</text>
      </g>
    `;
  }).join("");

  $("#bi-revenue-chart").innerHTML = `
    <svg class="traffic-svg" viewBox="0 0 ${w} ${h}" preserveAspectRatio="none" role="img" aria-label="Multi-series stacked revenue chart">
      <line x1="${padX}" y1="${chartH}" x2="${w - padX}" y2="${chartH}" stroke="rgba(255,255,255,0.09)"/>
      <line x1="${padX}" y1="${chartH * 0.5}" x2="${w - padX}" y2="${chartH * 0.5}" stroke="rgba(255,255,255,0.05)" stroke-dasharray="4 4"/>
      ${groups}
      <polyline fill="none" stroke="#ffffff" stroke-width="2" stroke-dasharray="5 4" stroke-opacity="0.72" points="${trendPts.join(" ")}" pointer-events="none"/>
    </svg>
  `;
}

function renderConversionFunnel(ov) {
  const scoped = scopedData(ov);
  const mult = Math.round(12 * TIMEFRAME_MULT[state.timeframe] * branchMultiplier()) || 1;
  const leads = Math.max(18, scoped.members.length * 6 + mult * 3);
  const active = Math.max(8, Math.round(leads * 0.64));
  const studio = Math.max(5, Math.round(active * 0.72));
  const upsell = Math.max(3, Math.round(studio * 0.54));

  const stages = [
    { name: "Free Trial & App Leads", count: leads, pct: 100, grad: "linear-gradient(90deg,#22d3ee,#38bdf8)" },
    { name: "Active All-Club 24/7", count: active, pct: Math.round((active / leads) * 100), grad: "linear-gradient(90deg,#7ce600,#abf900)" },
    { name: "Weekly Studio Bookers", count: studio, pct: Math.round((studio / leads) * 100), grad: "linear-gradient(90deg,#abf900,#d4ff5e)" },
    { name: "Pilatex / PT 1-on-1 Upsell", count: upsell, pct: Math.round((upsell / leads) * 100), grad: "linear-gradient(90deg,#fb923c,#fdba74)" },
  ];

  $("#bi-funnel").innerHTML = stages.map((st) => `
    <div class="funnel-stage">
      <div class="funnel-meta">
        <strong>${esc(st.name)}</strong>
        <span class="mono">${st.count} users <span class="muted">(${st.pct}%)</span></span>
      </div>
      <div class="funnel-bar-bg">
        <div class="funnel-bar-fill" style="width:${Math.max(16, st.pct)}%;background:${st.grad}"
          data-tip-title="${esc(st.name)}" data-tip-body="${st.count} users • ${st.pct}% conversion from top of funnel">
          ${st.pct}%
        </div>
      </div>
    </div>
  `).join("");
}

function renderStudioCategoryRanking(scoped) {
  const byCat = new Map();
  for (const c of scoped.classes) {
    const cur = byCat.get(c.category) || { booked: 0, cap: 0, count: 0 };
    cur.booked += c.booked_count;
    cur.cap += c.capacity;
    cur.count += 1;
    byCat.set(c.category, cur);
  }
  const labels = {
    pilatex: "Pilates Reformer",
    lesmills: "Les Mills BODYPUMP",
    combat: "Muay Thai & Boxing",
    cycling: "HYROX & Cycling",
    yoga: "Yoga & TRX",
    cardio: "Zumba & Cardio",
  };
  const rows = [...byCat.entries()]
    .map(([cat, v]) => ({ label: labels[cat] || cat, pct: Math.round((v.booked / Math.max(1, v.cap)) * 100), ...v }))
    .sort((a, b) => b.pct - a.pct);

  $("#bi-category-bars").innerHTML = rows.length
    ? rows.map((r) => `
      <div class="rank-row">
        <div class="rank-top">
          <strong>${esc(r.label)}</strong>
          <span class="mono ${r.pct >= 85 ? "badge badge-orange" : "badge badge-lime"}">${r.pct}% (${r.booked}/${r.cap})</span>
        </div>
        <div class="progress-track"><div class="progress-fill" style="width:${r.pct}%"></div></div>
        <div class="muted tiny">${r.count} jadwal aktif • ${r.cap - r.booked} kursi tersisa</div>
      </div>
    `).join("")
    : `<div class="muted tiny">Belum ada kelas pada cabang terpilih.</div>`;
}

function renderBranchBenchmarkMatrix(ov) {
  const rows = ov.clubs.map((c) => {
    const memCount = ov.members.filter((m) => m.home_club_id === c.id).length;
    const clsCount = ov.classes.filter((cl) => cl.club_id === c.id).length;
    const score = c.crowd_level === "Active" ? 88 : c.crowd_level === "Moderate" ? 68 : 44;
    return { club: c, memCount, clsCount, score };
  }).sort((a, b) => b.score - a.score);

  $("#bi-branch-matrix").innerHTML = rows.slice(0, 6).map((r) => `
    <div class="rank-row">
      <div class="rank-top">
        <span class="club-title-row"><span class="dot ${crowdDotClass(r.club.crowd_level)}"></span> <strong>${esc(r.club.name)}</strong></span>
        <span class="badge ${r.club.crowd_level === "Quiet" ? "badge-lime" : r.club.crowd_level === "Moderate" ? "badge-cyan" : "badge-orange"}">${esc(r.club.crowd_level)} • ${r.score}%</span>
      </div>
      <div class="progress-track"><div class="progress-fill" style="width:${r.score}%"></div></div>
      <div class="muted tiny">${esc(r.club.city)} • ${r.memCount} home members • ${r.clsCount} studio classes</div>
    </div>
  `).join("");
}

// ===== Shared Mini KPI Strip Renderer =====

function renderKPIStrip(targetID, items, iconPath) {
  const el = $(`#${targetID}`);
  if (!el) return;
  el.innerHTML = items.map((k) => `
    <article class="kpi-card">
      <div class="kpi-top">
        <div class="kpi-icon ${k.cls || ""}">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${iconPath}</svg>
        </div>
        <span class="trend-pill">${esc(k.trend)}</span>
      </div>
      <div class="kpi-bottom">
        <div>
          <div class="kpi-label">${esc(k.label)}</div>
          <div class="kpi-value">${esc(k.value)}</div>
          <div class="kpi-sub">${esc(k.sub)}</div>
        </div>
        ${sparklineSVG(k.pts, k.color)}
      </div>
    </article>
  `).join("");
}

// ===== View 2: Members CRM =====

function getFilteredMembers(ov) {
  const q = state.memberQuery.trim().toLowerCase();
  const list = ov.members.filter((m) => {
    if (state.globalBranch !== "ALL" && m.home_club_id !== state.globalBranch) return false;
    if (state.memberClub !== "ALL" && m.home_club_id !== state.memberClub) return false;
    if (state.memberFilter !== "ALL" && m.membership_status !== state.memberFilter) return false;
    if (state.memberSafety === "COMPLIANT" && (!m.health_waiver_signed || !m.emergency_contact_name)) return false;
    if (state.memberSafety === "MISSING" && m.health_waiver_signed && m.emergency_contact_name) return false;
    if (state.memberSafety === "STRIKES" && m.late_cancel_strikes < 1) return false;
    if (state.memberCohort === "VIP" && (m.pilatex_credits + m.pt_sessions) < 5) return false;
    if (state.memberCohort === "MISSING_SAFETY" && m.health_waiver_signed && m.emergency_contact_name) return false;
    if (state.memberCohort === "FROZEN" && m.membership_status !== "FROZEN") return false;
    if (state.memberCohort === "STRIKES" && m.late_cancel_strikes < 1) return false;
    return !q ||
      m.name.toLowerCase().includes(q) ||
      m.email.toLowerCase().includes(q) ||
      m.phone.toLowerCase().includes(q) ||
      m.id.toLowerCase().includes(q);
  });

  if (state.memberSort === "CREDITS") {
    list.sort((a, b) => (b.pilatex_credits + b.pt_sessions) - (a.pilatex_credits + a.pt_sessions));
  } else if (state.memberSort === "STRIKES") {
    list.sort((a, b) => b.late_cancel_strikes - a.late_cancel_strikes);
  } else {
    list.sort((a, b) => a.name.localeCompare(b.name));
  }
  return list;
}

function renderMembers(ov) {
  const scoped = scopedData(ov).members;
  const active = scoped.filter((m) => m.membership_status !== "FROZEN").length;
  const frozen = scoped.length - active;
  const compliant = scoped.filter((m) => m.health_waiver_signed && m.emergency_contact_name).length;
  const compPct = Math.round((compliant / Math.max(1, scoped.length)) * 100);
  const totalPilatex = scoped.reduce((s, m) => s + m.pilatex_credits, 0);
  const totalPT = scoped.reduce((s, m) => s + m.pt_sessions, 0);
  const withStrikes = scoped.filter((m) => m.late_cancel_strikes > 0).length;

  renderKPIStrip("mem-kpi-grid", [
    { label: "Active Member Base", value: `${active} / ${scoped.length}`, sub: `${Math.round((active / Math.max(1, scoped.length)) * 100)}% aktif akses 24/7`, trend: "+14% MoM", color: "#abf900", cls: "", pts: [4, 5, 5, 6, 7, Math.max(1, active)] },
    { label: "Frozen / At-Risk Cohort", value: `${frozen} frozen`, sub: `${withStrikes} member memiliki strike`, trend: frozen ? "Win-Back" : "Healthy", color: "#22d3ee", cls: "cyan", pts: [3, 2, 2, 1, 2, Math.max(1, frozen)] },
    { label: "24/7 Safety Compliance", value: `${compPct}%`, sub: `${compliant}/${scoped.length} PAR-Q & Kontak Darurat OK`, trend: compPct === 100 ? "100% OK" : `${scoped.length - compliant} Pending`, color: compPct >= 80 ? "#abf900" : "#fb923c", cls: compPct >= 80 ? "" : "orange", pts: [60, 68, 72, 76, 80, Math.max(20, compPct)] },
    { label: "Active Credit Wallet", value: `${totalPilatex} Pilatex • ${totalPT} PT`, sub: "Saldo kredit studio & PT 1-on-1", trend: "High LTV", color: "#fb923c", cls: "orange", pts: [14, 18, 22, 25, 28, Math.max(5, totalPilatex + totalPT)] },
  ], `<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/>`);

  const list = getFilteredMembers(ov);
  $("#members-tbody").innerHTML = list.map((m) => {
    const frozenSt = m.membership_status === "FROZEN";
    const statusBadge = frozenSt
      ? `<span class="badge badge-cyan">FROZEN s/d ${esc(m.frozen_until || "-")}</span>`
      : `<span class="badge badge-lime">ACTIVE • ${esc(m.membership_expires_at)}</span>`;
    const ecText = m.emergency_contact_name
      ? `${esc(m.emergency_contact_name)} (${esc(m.emergency_contact_phone)})`
      : `<span class="badge badge-orange">Kontak Darurat Kosong</span>`;
    const waiverBadge = m.health_waiver_signed
      ? `<span class="badge badge-lime">PAR-Q Verified</span>`
      : `<span class="badge badge-orange">No PAR-Q Waiver</span>`;

    return `
      <tr>
        <td>
          <div class="member-cell">
            <div class="avatar-circle avatar-sm">${esc(initials(m.name))}</div>
            <div>
              <strong>${esc(m.name)}</strong>
              <div class="muted tiny">${esc(m.email)} • ${esc(m.phone)}</div>
              <div class="muted tiny mono">${esc(m.id)} • Home: ${esc(m.home_club_id)}</div>
            </div>
          </div>
        </td>
        <td>
          <div><strong>${esc(m.membership_tier)}</strong></div>
          <div style="margin-top:4px">${statusBadge}</div>
        </td>
        <td class="nowrap">
          <div><strong>${m.pilatex_credits}</strong> Pilatex • <strong>${m.pt_sessions}</strong> PT</div>
          <div class="muted tiny">Strikes: <strong style="color:${m.late_cancel_strikes > 0 ? "var(--orange)" : "inherit"}">${m.late_cancel_strikes}/3</strong></div>
        </td>
        <td>
          <div class="tiny">${ecText}</div>
          <div style="margin-top:5px">${waiverBadge}</div>
        </td>
        <td>
          <div class="actions-row">
            <button type="button" class="btn btn-sm btn-secondary" data-inspect-member="${esc(m.id)}">360°</button>
            <button type="button" class="btn btn-sm btn-secondary" data-edit-member="${esc(m.id)}">Edit</button>
            <button type="button" class="btn btn-sm ${frozenSt ? "btn-primary" : "btn-cyan"}"
              data-toggle-freeze="${esc(m.id)}" data-is-frozen="${frozenSt ? "1" : "0"}">
              ${frozenSt ? "Unfreeze" : "Freeze"}
            </button>
            ${isHQ() ? `<button type="button" class="btn btn-sm btn-secondary" data-open-credits="${esc(m.id)}" data-member-name="${esc(m.name)}">Credits</button>` : ""}
          </div>
        </td>
      </tr>
    `;
  }).join("") || `<tr><td colspan="5" class="muted">Tidak ada member yang cocok dengan filter.</td></tr>`;
}

function openMemberInspector(memberID) {
  const ov = state.overview;
  const m = ov?.members.find((x) => x.id === memberID);
  if (!m) return;
  const checkins = ov.checkins.filter((c) => c.user_id === m.id);
  const pays = ov.payments.filter((p) => p.user_id === m.id);
  const bookedClasses = ov.classes.filter((c) => (c.roster || []).some((r) => r.user_id === m.id));
  const needsSafety = !m.health_waiver_signed || !m.emergency_contact_name;

  $("#detail-member-name").textContent = `${m.name} (${m.id})`;
  $("#detail-member-body").innerHTML = `
    <div class="detail-grid">
      <div class="detail-tile"><span>Email &amp; WhatsApp</span><strong>${esc(m.email)} • ${esc(m.phone)}</strong></div>
      <div class="detail-tile"><span>Home Club &amp; Referral</span><strong>${esc(m.home_club_id.toUpperCase())} • <span class="mono">${esc(m.referral_code || "-")}</span></strong></div>
      <div class="detail-tile"><span>Membership Status</span><strong>${esc(m.membership_tier)} (${esc(m.membership_status)})</strong></div>
      <div class="detail-tile"><span>Dompet &amp; Strikes</span><strong>${m.pilatex_credits} Pilatex • ${m.pt_sessions} PT • ${m.late_cancel_strikes}/3 Strikes</strong></div>
      <div class="detail-tile"><span>Kontak Darurat 24/7</span><strong>${m.emergency_contact_name ? `${esc(m.emergency_contact_name)} (${esc(m.emergency_contact_phone)})` : "Belum dilengkapi"}</strong></div>
      <div class="detail-tile"><span>Health Waiver (PAR-Q)</span><strong>${m.health_waiver_signed ? "Disetujui &amp; Aktif" : "Belum disetujui"}</strong></div>
    </div>
    <div class="actions-row">
      <button type="button" class="btn btn-sm btn-primary" data-quick-checkin="${esc(m.id)}" data-quick-club="${esc(m.home_club_id)}">Manual Gate Check-In</button>
      <button type="button" class="btn btn-sm btn-secondary" data-edit-member="${esc(m.id)}">Edit Profil &amp; PAR-Q</button>
      ${m.late_cancel_strikes > 0 ? `<button type="button" class="btn btn-sm btn-orange" data-reset-strikes="${esc(m.id)}">Reset Strikes 0/3</button>` : ""}
      ${needsSafety ? `<button type="button" class="btn btn-sm btn-orange" data-sd-remind-safety="${esc(m.id)}" data-member-name="${esc(m.name)}">Push PAR-Q Reminder</button>` : ""}
      ${isHQ() ? `<button type="button" class="btn btn-sm btn-secondary" data-open-credits="${esc(m.id)}" data-member-name="${esc(m.name)}">Adjust Credits</button>` : ""}
    </div>
    <div class="detail-section">
      <span class="detail-section-title">Active Studio Bookings (${bookedClasses.length})</span>
      <div class="detail-list">
        ${bookedClasses.length ? bookedClasses.map((c) => {
          const r = c.roster.find((x) => x.user_id === m.id);
          return `<div class="detail-list-row"><span><strong>${esc(c.title)}</strong> • ${esc(c.schedule_label)}</span><span class="badge ${r?.status === "WAITLISTED" ? "badge-orange" : "badge-lime"}">${esc(r?.status || "BOOKED")}</span></div>`;
        }).join("") : `<div class="muted tiny">Belum ada kelas terdaftar hari ini.</div>`}
      </div>
    </div>
    <div class="detail-section">
      <span class="detail-section-title">Midtrans &amp; Gate History (${pays.length} payments • ${checkins.length} taps)</span>
      <div class="detail-list">
        ${pays.map((p) => `<div class="detail-list-row"><span class="mono">${esc(p.order_id)} • ${esc(p.plan_name)}</span><span class="badge ${p.status === "PAID" ? "badge-lime" : "badge-orange"}">${esc(formatIDR(p.amount_idr))} • ${esc(p.status)}</span></div>`).join("")}
        ${checkins.map((c) => `<div class="detail-list-row"><span>Gate Tap • ${esc(c.club_name)}</span><span class="muted mono">${esc(c.checked_in_at)}</span></div>`).join("")}
        ${!pays.length && !checkins.length ? `<div class="muted tiny">Belum ada riwayat transaksi atau gate check-in.</div>` : ""}
      </div>
    </div>
  `;
  $("#member-detail-dialog").showModal();
}

// ===== View 2B: Service Desk & 24/7 Member Care Concierge =====

const TICKET_CAT_LABELS = {
  FREE_TRIAL: "Free Trial Lead",
  FREEZE_REQUEST: "Freeze / Medical",
  FACILITY: "Facility / 24/7",
  BILLING: "Billing & Refund",
  ACCOUNT: "Account & Safety",
};

const SD_MACROS = [
  ["Konfirmasi Tour", "Halo! Jadwal Free Trial & club tour FITX 24/7 kamu sudah kami konfirmasi. Silakan tunjukkan kode ini di Front Desk saat tiba."],
  ["Teknisi On-Site", "Terima kasih atas laporannya. Tim teknisi cabang sudah berada di lokasi dan unit akan segera siap digunakan kembali."],
  ["Cuti Disetujui", "Permintaan freeze/cuti medis kamu telah kami proses (+14 hari). Masa aktif membership diperpanjang otomatis tanpa biaya."],
  ["Lengkapi PAR-Q", "Untuk keamanan akses 24/7 tanpa staf, mohon lengkapi Kontak Darurat & persetujuan PAR-Q di menu Profile aplikasi iOS FITX."],
];

function getFilteredTickets(ov) {
  const q = state.ticketQuery.trim().toLowerCase();
  return (ov.tickets || []).filter((t) => {
    if (state.globalBranch !== "ALL" && t.club_id !== state.globalBranch) return false;
    if (state.ticketStatus !== "ALL" && t.status !== state.ticketStatus) return false;
    if (state.ticketCategory !== "ALL" && t.category !== state.ticketCategory) return false;
    if (state.ticketPriority !== "ALL" && t.priority !== state.ticketPriority) return false;
    return !q ||
      t.subject.toLowerCase().includes(q) ||
      t.member_name.toLowerCase().includes(q) ||
      (t.assignee || "").toLowerCase().includes(q) ||
      t.description.toLowerCase().includes(q) ||
      t.id.toLowerCase().includes(q);
  });
}

function ticketStatusBadgeClass(status) {
  if (status === "RESOLVED") return "badge-lime";
  if (status === "IN_PROGRESS") return "badge-cyan";
  return "badge-orange";
}

function renderTicketKPIs(scoped) {
  const all = scoped.tickets || [];
  const openList = all.filter((t) => t.status !== "RESOLVED");
  const highOpen = openList.filter((t) => t.priority === "HIGH").length;
  const trialLeads = all.filter((t) => t.category === "FREE_TRIAL").length;
  const resolvedCount = all.filter((t) => t.status === "RESOLVED").length;
  const resolveRate = Math.round((resolvedCount / Math.max(1, all.length)) * 100);

  const cards = [
    {
      label: "Open & Escalated Queue",
      value: `${openList.length} tickets`,
      sub: `${highOpen} High Priority • ${all.length} total logged`,
      trend: highOpen > 0 ? `${highOpen} Urgent` : "Clear",
      color: "#fb923c",
      cls: "orange",
      pts: [5, 4, 6, 3, 5, Math.max(1, openList.length)],
    },
    {
      label: "Avg First Response & SLA",
      value: "11 min",
      sub: "94% tickets met 30m FITX Care SLA",
      trend: "SLA 94%",
      color: "#abf900",
      cls: "",
      pts: [18, 15, 14, 13, 12, 11],
    },
    {
      label: "Free Trial Leads Pipeline",
      value: `${trialLeads} leads`,
      sub: "1-click convert ke member aktif iOS",
      trend: "Acquisition",
      color: "#22d3ee",
      cls: "cyan",
      pts: [2, 3, 4, 3, 5, Math.max(1, trialLeads)],
    },
    {
      label: "Resolution & Member CSAT",
      value: `${resolveRate}% • 4.9★`,
      sub: `${resolvedCount} selesai & push terkirim ke iOS`,
      trend: "iOS Synced",
      color: "#abf900",
      cls: "",
      pts: [62, 70, 74, 80, 86, Math.max(25, resolveRate)],
    },
  ];

  $("#sd-kpi-grid").innerHTML = cards.map((k) => `
    <article class="kpi-card">
      <div class="kpi-top">
        <div class="kpi-icon ${k.cls}">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg>
        </div>
        <span class="trend-pill">${esc(k.trend)}</span>
      </div>
      <div class="kpi-bottom">
        <div>
          <div class="kpi-label">${esc(k.label)}</div>
          <div class="kpi-value">${esc(k.value)}</div>
          <div class="kpi-sub">${esc(k.sub)}</div>
        </div>
        ${sparklineSVG(k.pts, k.color)}
      </div>
    </article>
  `).join("");
}

function renderTicketDetailPane(t, ov) {
  const pane = $("#sd-detail-pane");
  if (!t) {
    pane.innerHTML = `<div class="muted" style="margin:auto;text-align:center">Pilih salah satu tiket di sebelah kiri atau buat tiket baru untuk membuka konsol tindakan.</div>`;
    return;
  }

  const member = t.member_id ? ov.members.find((m) => m.id === t.member_id) : null;
  const staffPool = ["Andi Wijaya", "Sari Dewi", ...(ov.coaches || []).map((c) => c.name)];
  const uniqueStaff = [...new Set([t.assignee, ...staffPool].filter(Boolean))];

  let memberCtxHtml = "";
  if (member) {
    const frozen = member.membership_status === "FROZEN";
    const needsSafety = !member.health_waiver_signed || !member.emergency_contact_name;
    memberCtxHtml = `
      <div class="sd-member-ctx">
        <div class="sd-member-ctx-top">
          <div class="member-cell">
            <div class="avatar-circle avatar-sm">${esc(initials(member.name))}</div>
            <div>
              <strong>${esc(member.name)}</strong> <span class="muted tiny mono">${esc(member.id)}</span>
              <div class="muted tiny">${esc(member.membership_tier)} • ${member.pilatex_credits} Pilatex • ${member.pt_sessions} PT • Strikes: ${member.late_cancel_strikes}/3</div>
            </div>
          </div>
          <div class="actions-row">
            <span class="badge ${frozen ? "badge-cyan" : "badge-lime"}">${esc(member.membership_status)}</span>
            ${needsSafety ? `<span class="badge badge-orange">Safety Incomplete</span>` : `<span class="badge badge-lime">PAR-Q OK</span>`}
          </div>
        </div>
        <div class="actions-row">
          <button type="button" class="btn btn-sm btn-secondary" data-inspect-member="${esc(member.id)}">Inspect 360°</button>
          <button type="button" class="btn btn-sm ${frozen ? "btn-primary" : "btn-cyan"}" data-toggle-freeze="${esc(member.id)}" data-is-frozen="${frozen ? "1" : "0"}">${frozen ? "Unfreeze Member" : "Approve Freeze 14d"}</button>
          ${member.late_cancel_strikes > 0 ? `<button type="button" class="btn btn-sm btn-orange" data-reset-strikes="${esc(member.id)}">Reset Strikes 0/3</button>` : ""}
          ${needsSafety ? `<button type="button" class="btn btn-sm btn-orange" data-sd-remind-safety="${esc(member.id)}" data-member-name="${esc(member.name)}">Push PAR-Q Reminder iOS</button>` : ""}
          ${isHQ() ? `<button type="button" class="btn btn-sm btn-secondary" data-open-credits="${esc(member.id)}" data-member-name="${esc(member.name)}">Grant Goodwill Credit</button>` : ""}
          <button type="button" class="btn btn-sm btn-ghost" data-quick-checkin="${esc(member.id)}" data-quick-club="${esc(t.club_id || member.home_club_id)}">Unlock Gate</button>
        </div>
      </div>
    `;
  } else {
    memberCtxHtml = `
      <div class="sd-member-ctx lead">
        <div class="sd-member-ctx-top">
          <div>
            <strong>Walk-In / Prospective Lead: ${esc(t.member_name)}</strong>
            <div class="muted tiny">Belum terdaftar sebagai akun iOS • Target cabang ${esc(t.club_name)}</div>
          </div>
          <button type="button" class="btn btn-sm btn-primary" data-sd-convert-lead="${esc(t.id)}">Convert Lead &rarr; Active Member</button>
        </div>
      </div>
    `;
  }

  const msgs = t.messages || [];
  const timelineHtml = msgs.length
    ? msgs.map((m) => {
        const cls = m.kind === "MEMBER_REPLY" ? "member" : m.kind === "INTERNAL" ? "internal" : "system";
        const kindTag = m.kind === "MEMBER_REPLY"
          ? `<span class="badge badge-lime">Sent to Member iOS</span>`
          : m.kind === "INTERNAL"
            ? `<span class="badge badge-orange">Internal Note</span>`
            : `<span class="badge">System</span>`;
        return `
          <div class="sd-msg ${cls}">
            <div class="sd-msg-head">
              <div class="actions-row">
                <strong>${esc(m.author)}</strong>
                ${kindTag}
              </div>
              <span class="muted mono">${esc(m.created_at)}</span>
            </div>
            <div class="sd-msg-body">${esc(m.body)}</div>
          </div>
        `;
      }).join("")
    : `<div class="muted tiny">Belum ada catatan percakapan pada tiket ini.</div>`;

  pane.innerHTML = `
    <div class="sd-detail-head">
      <div>
        <div class="actions-row">
          <span class="badge mono">${esc(t.id)}</span>
          <span class="badge ${ticketStatusBadgeClass(t.status)}">${esc(t.status)}</span>
          <span class="badge">${esc(TICKET_CAT_LABELS[t.category] || t.category)}</span>
          <span class="badge ${t.sla_badge === "Met SLA" ? "badge-lime" : "badge-cyan"}">${esc(t.sla_badge || "SLA Active")}</span>
        </div>
        <h4 class="sd-detail-title">${esc(t.subject)}</h4>
        <div class="muted tiny">${esc(t.club_name)} • Dibuat ${esc(t.created_at)}${t.resolved_by ? ` • Diselesaikan oleh ${esc(t.resolved_by)}` : ""}</div>
      </div>
      <div class="sd-detail-controls">
        <select class="compact-select" data-sd-assignee="${esc(t.id)}" aria-label="Assign staff">
          ${uniqueStaff.map((st) => `<option value="${esc(st)}" ${st === t.assignee ? "selected" : ""}>PIC: ${esc(st)}</option>`).join("")}
        </select>
        <select class="compact-select" data-sd-priority="${esc(t.id)}" aria-label="Prioritas tiket">
          <option value="HIGH" ${t.priority === "HIGH" ? "selected" : ""}>Priority: HIGH</option>
          <option value="NORMAL" ${t.priority !== "HIGH" ? "selected" : ""}>Priority: NORMAL</option>
        </select>
        ${t.status === "RESOLVED"
          ? `<button type="button" class="btn btn-sm btn-orange" data-sd-reopen="${esc(t.id)}">Reopen Ticket</button>`
          : ""}
      </div>
    </div>

    <div class="sd-desc-box">
      <div class="muted tiny" style="margin-bottom:4px;font-weight:700;text-transform:uppercase;letter-spacing:0.05em">Kronologi / Permintaan Awal</div>
      ${esc(t.description || "Tidak ada deskripsi tambahan.")}
    </div>

    ${memberCtxHtml}

    <div>
      <div class="sd-col-head" style="margin-bottom:6px">
        <span>Conversation &amp; Activity Timeline</span>
        <span class="mono">${msgs.length} events</span>
      </div>
      <div class="sd-timeline">${timelineHtml}</div>
    </div>

    <div class="sd-composer">
      <div class="template-chips">
        ${SD_MACROS.map(([label, text]) => `<button type="button" class="chip" data-sd-macro="${esc(text)}">${esc(label)}</button>`).join("")}
      </div>
      <textarea id="sd-reply-input" placeholder="Tulis balasan ke notifikasi iOS member, catatan internal shift, atau ringkasan resolusi..."></textarea>
      <div class="sd-composer-foot">
        <div class="actions-row">
          <button type="button" class="btn btn-sm btn-secondary" data-sd-send="INTERNAL" data-ticket-id="${esc(t.id)}">Add Internal Note</button>
          <button type="button" class="btn btn-sm btn-cyan" data-sd-send="MEMBER_REPLY" data-ticket-id="${esc(t.id)}">${t.member_id ? "Reply to Member iOS" : "Log Outbound Reply"}</button>
        </div>
        ${t.status !== "RESOLVED"
          ? `<button type="button" class="btn btn-sm btn-primary" data-sd-resolve="${esc(t.id)}">Resolve &amp; Notify iOS</button>`
          : `<span class="badge badge-lime">Resolved • ${esc(t.resolved_by || "FITX Care")}</span>`}
      </div>
    </div>
  `;
}

function renderTicketKanban(list) {
  const cols = [
    { key: "OPEN", title: "Open Queue", badge: "badge-orange" },
    { key: "IN_PROGRESS", title: "In Progress", badge: "badge-cyan" },
    { key: "RESOLVED", title: "Resolved", badge: "badge-lime" },
  ];
  $("#sd-kanban-layout").innerHTML = cols.map((col) => {
    const items = list.filter((t) => t.status === col.key);
    return `
      <div class="sd-kanban-col">
        <div class="sd-col-head">
          <span>${col.title}</span>
          <span class="badge ${col.badge} mono">${items.length}</span>
        </div>
        ${items.length ? items.map((t) => `
          <article class="sd-kanban-card ${t.status === "RESOLVED" ? "resolved" : t.priority === "HIGH" ? "high" : ""}">
            <div class="sd-q-top">
              <div class="actions-row">
                <span class="badge mono">${esc(t.id)}</span>
                ${t.priority === "HIGH" ? `<span class="badge badge-orange">HIGH</span>` : ""}
              </div>
              <span class="muted tiny">${esc(t.sla_badge || t.created_at)}</span>
            </div>
            <div class="sd-q-title">${esc(t.subject)}</div>
            <div class="muted tiny">${esc(t.member_name)} • ${esc(t.club_name)}</div>
            <div class="muted tiny">PIC: <strong style="color:var(--text)">${esc(t.assignee || "Unassigned")}</strong> • ${(t.messages || []).length} notes</div>
            <div class="actions-row" style="margin-top:4px">
              <button type="button" class="btn btn-sm btn-secondary" data-sd-open-console="${esc(t.id)}">Open Console</button>
              ${t.status === "OPEN" ? `<button type="button" class="btn btn-sm btn-cyan" data-ticket-action="${esc(t.id)}" data-next-status="IN_PROGRESS">Start</button>` : ""}
              ${t.status !== "RESOLVED" ? `<button type="button" class="btn btn-sm btn-primary" data-ticket-action="${esc(t.id)}" data-next-status="RESOLVED">Resolve</button>` : `<button type="button" class="btn btn-sm btn-orange" data-sd-reopen="${esc(t.id)}">Reopen</button>`}
            </div>
          </article>
        `).join("") : `<div class="muted tiny" style="padding:12px 4px">Tidak ada tiket di kolom ini.</div>`}
      </div>
    `;
  }).join("");
}

function renderSafetyComplianceDesk(scoped) {
  const flagged = scoped.members.filter((m) => !m.health_waiver_signed || !m.emergency_contact_name || m.late_cancel_strikes > 0);
  const badge = $("#sd-compliance-badge");
  badge.textContent = flagged.length ? `${flagged.length} Needs Action` : "100% Compliant";
  badge.className = `badge ${flagged.length ? "badge-orange" : "badge-lime"}`;

  $("#sd-compliance-list").innerHTML = flagged.length
    ? flagged.map((m) => {
        const gaps = [];
        if (!m.health_waiver_signed) gaps.push(`<span class="badge badge-orange">No PAR-Q</span>`);
        if (!m.emergency_contact_name) gaps.push(`<span class="badge badge-orange">No Emergency Contact</span>`);
        if (m.late_cancel_strikes > 0) gaps.push(`<span class="badge badge-cyan">${m.late_cancel_strikes}/3 Strikes</span>`);
        return `
          <div class="sd-compliance-row">
            <div class="member-cell">
              <div class="avatar-circle avatar-sm">${esc(initials(m.name))}</div>
              <div>
                <strong>${esc(m.name)}</strong> <span class="muted tiny">• ${esc(m.home_club_id.toUpperCase())}</span>
                <div class="actions-row" style="margin-top:4px">${gaps.join("")}</div>
              </div>
            </div>
            <div class="actions-row">
              ${(!m.health_waiver_signed || !m.emergency_contact_name)
                ? `<button type="button" class="btn btn-sm btn-primary" data-sd-remind-safety="${esc(m.id)}" data-member-name="${esc(m.name)}">Push Reminder iOS</button>`
                : ""}
              ${m.late_cancel_strikes > 0
                ? `<button type="button" class="btn btn-sm btn-orange" data-reset-strikes="${esc(m.id)}">Reset Strikes</button>`
                : ""}
              <button type="button" class="btn btn-sm btn-secondary" data-inspect-member="${esc(m.id)}">Inspect</button>
            </div>
          </div>
        `;
      }).join("")
    : `<div class="sd-compliance-row"><span class="badge badge-lime">ALL CLEAR</span><span class="muted tiny">Seluruh member pada scope ini telah melengkapi PAR-Q, Kontak Darurat 24/7, dan bebas strike.</span></div>`;
}

function renderTickets(ov) {
  const scoped = scopedData(ov);
  renderTicketKPIs(scoped);
  renderSafetyComplianceDesk(scoped);

  const list = getFilteredTickets(ov);
  $("#sd-queue-count").textContent = String(list.length);

  if (list.length && !list.some((t) => t.id === state.selectedTicketID)) {
    state.selectedTicketID = list[0].id;
  } else if (!list.length) {
    state.selectedTicketID = "";
  }

  const isKanban = state.sdMode === "KANBAN";
  $("#sd-inbox-layout").hidden = isKanban;
  $("#sd-kanban-layout").hidden = !isKanban;

  $("#sd-queue-list").innerHTML = list.length
    ? list.map((t) => {
        const active = t.id === state.selectedTicketID;
        const cls = [active ? "selected" : "", t.priority === "HIGH" ? "high" : "", t.status === "RESOLVED" ? "resolved" : ""].filter(Boolean).join(" ");
        return `
          <button type="button" class="sd-queue-item ${cls}" data-sd-select="${esc(t.id)}">
            <div class="sd-q-top">
              <div class="actions-row">
                <span class="badge mono">${esc(t.id)}</span>
                <span class="badge ${ticketStatusBadgeClass(t.status)}">${esc(t.status)}</span>
                ${t.priority === "HIGH" ? `<span class="badge badge-orange">HIGH</span>` : ""}
              </div>
              <span class="muted tiny">${esc(t.sla_badge || t.created_at)}</span>
            </div>
            <div class="sd-q-title">${esc(t.subject)}</div>
            <div class="sd-q-meta">
              <span>${esc(t.member_name)} • ${esc(t.club_name)}</span>
              <span class="mono">${(t.messages || []).length} msg</span>
            </div>
          </button>
        `;
      }).join("")
    : `<div class="muted tiny" style="padding:14px 6px">Tidak ada tiket layanan yang cocok dengan filter.</div>`;

  const selected = list.find((t) => t.id === state.selectedTicketID) || null;
  renderTicketDetailPane(selected, ov);
  renderTicketKanban(list);
}

// ===== View 3: Classes & Studio Roster =====

function renderClasses(ov) {
  const scopedCls = scopedData(ov).classes;
  const totalBooked = scopedCls.reduce((s, c) => s + c.booked_count, 0);
  const totalCap = scopedCls.reduce((s, c) => s + c.capacity, 0);
  const fillPct = Math.round((totalBooked / Math.max(1, totalCap)) * 100);
  const waitlistCount = scopedCls.reduce((s, c) => s + (c.roster || []).filter((r) => r.status === "WAITLISTED").length, 0);
  const checkedInCount = scopedCls.reduce((s, c) => s + (c.roster || []).filter((r) => r.status === "CHECKED_IN" || r.status === "COMPLETED").length, 0);
  const pilatexCls = scopedCls.filter((c) => c.credit_cost > 0).length;

  renderKPIStrip("cls-kpi-grid", [
    { label: "Scheduled Studio Classes", value: `${scopedCls.length} classes`, sub: `${pilatexCls} premium Pilatex • ${scopedCls.length - pilatexCls} All-Club`, trend: "Live iOS", color: "#abf900", cls: "", pts: [4, 5, 5, 6, 6, Math.max(1, scopedCls.length)] },
    { label: "Live Seat Occupancy", value: `${fillPct}%`, sub: `${totalBooked} / ${totalCap} total kursi terisi`, trend: fillPct >= 75 ? "High Demand" : "Healthy", color: "#22d3ee", cls: "cyan", pts: [58, 64, 68, 71, 73, Math.max(10, fillPct)] },
    { label: "Studio Check-Ins Verified", value: `${checkedInCount} verified`, sub: "Auto check-in via Turnstile & Coach", trend: "Synced", color: "#abf900", cls: "", pts: [1, 2, 3, 2, 4, Math.max(1, checkedInCount)] },
    { label: "Waitlist & Full Sessions", value: `${waitlistCount} waitlisted`, sub: `${scopedCls.filter((c) => c.booked_count >= c.capacity).length} kelas penuh (100%)`, trend: waitlistCount > 0 ? "Promote Ready" : "Open", color: "#fb923c", cls: "orange", pts: [0, 1, 2, 1, 2, Math.max(1, waitlistCount)] },
  ], `<rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/>`);

  const q = state.classQuery.trim().toLowerCase();
  const list = ov.classes.filter((cls) => {
    if (state.globalBranch !== "ALL" && cls.club_id !== state.globalBranch) return false;
    if (state.classClub !== "ALL" && cls.club_id !== state.classClub) return false;
    if (state.classCat !== "ALL" && cls.category !== state.classCat) return false;
    const isFull = cls.booked_count >= cls.capacity;
    if (state.classOcc === "FULL" && !isFull) return false;
    if (state.classOcc === "OPEN" && isFull) return false;
    return !q ||
      cls.title.toLowerCase().includes(q) ||
      cls.instructor.toLowerCase().includes(q) ||
      cls.studio.toLowerCase().includes(q);
  });

  const isTable = state.classView === "TABLE";
  $("#classes-grid").hidden = isTable;
  $("#classes-table-wrap").hidden = !isTable;

  $("#classes-grid").innerHTML = list.map((cls) => {
    const pct = Math.min(100, Math.round((cls.booked_count / Math.max(1, cls.capacity)) * 100));
    const art = CLASS_ART[cls.image_name] || "assets/workout_strength.jpg";
    const takenSet = new Set(cls.taken_spots || []);
    const spotMapHtml = cls.total_spots > 0
      ? `
        <div>
          <div class="muted tiny" style="margin-bottom:5px">${esc(cls.spot_label || "Spot")} Map (${cls.total_spots - takenSet.size} open):</div>
          <div class="spot-map">
            ${Array.from({ length: Math.min(16, cls.total_spots) }, (_, i) => {
              const num = i + 1;
              const taken = takenSet.has(num);
              return `<span class="spot-pill ${taken ? "taken" : ""}" title="${esc(cls.spot_label || "Spot")} #${num} (${taken ? "Taken" : "Available"})">#${num}</span>`;
            }).join("")}
          </div>
        </div>
      `
      : "";

    const rosterHtml = cls.roster.length
      ? cls.roster.map((r) => `
          <div class="roster-item">
            <div class="member-cell">
              <div class="avatar-circle avatar-sm">${esc(initials(r.member_name))}</div>
              <div>
                <strong>${esc(r.member_name)}</strong>
                ${r.spot_number ? `<span class="badge badge-lime">#${r.spot_number}</span>` : ""}
                <div class="muted tiny mono">${esc(r.booking_code)} • ${esc(r.status)}</div>
              </div>
            </div>
            <div>
              ${r.status === "CONFIRMED"
                ? `<button type="button" class="btn btn-sm btn-primary" data-roster-checkin="${esc(cls.id)}" data-roster-member="${esc(r.user_id)}">Check-In</button>`
                : r.status === "WAITLISTED"
                  ? `<button type="button" class="btn btn-sm btn-orange" data-roster-promote="${esc(cls.id)}" data-roster-member="${esc(r.user_id)}">Promote</button>`
                  : `<span class="badge badge-lime">Verified</span>`}
            </div>
          </div>
        `).join("")
      : `<div class="muted tiny">Belum ada peserta terdaftar • klik <strong>+ Enroll</strong> untuk tambah peserta.</div>`;

    return `
      <article class="class-card">
        <div class="class-hero">
          <img src="${art}" alt="${esc(cls.title)}">
          <div class="class-hero-scrim"></div>
          <div class="class-hero-top">
            <span class="badge ${cls.credit_cost > 0 ? "badge-lime" : ""}">${cls.credit_cost > 0 ? `${cls.credit_cost} Kredit Pilatex` : "Included All-Club"}</span>
            <span class="badge ${pct >= 100 ? "badge-orange" : "badge-lime"}">${cls.booked_count}/${cls.capacity} (${pct}%)</span>
          </div>
          <div class="class-hero-bottom">
            <h3>${esc(cls.title)}</h3>
            <p class="muted tiny">${esc(cls.schedule_label)} • ${esc(cls.studio)}</p>
          </div>
        </div>
        <div class="class-body">
          <div class="card-head" style="margin-bottom:0">
            <div class="muted tiny">Coach: <strong style="color:var(--text)">${esc(cls.instructor)}</strong> • ${cls.minutes} min</div>
            <div class="actions-row">
              <button type="button" class="btn btn-sm btn-cyan" data-quick-enroll="${esc(cls.id)}">+ Enroll</button>
              <button type="button" class="btn btn-sm btn-secondary" data-edit-class="${esc(cls.id)}">Edit</button>
              <button type="button" class="btn btn-sm btn-danger" data-delete-class="${esc(cls.id)}" data-class-title="${esc(cls.title)}">Delete</button>
            </div>
          </div>
          <div class="progress-track"><div class="progress-fill" style="width:${pct}%"></div></div>
          ${spotMapHtml}
          <div class="roster-list">${rosterHtml}</div>
        </div>
      </article>
    `;
  }).join("") || `<div class="card muted">Tidak ada jadwal kelas yang cocok dengan filter.</div>`;

  $("#classes-tbody").innerHTML = list.length
    ? list.map((cls) => {
        const pct = Math.min(100, Math.round((cls.booked_count / Math.max(1, cls.capacity)) * 100));
        const wl = (cls.roster || []).filter((r) => r.status === "WAITLISTED").length;
        return `
          <tr>
            <td class="nowrap"><strong>${esc(cls.schedule_label)}</strong><br><span class="muted tiny">${esc(cls.studio)}</span></td>
            <td><strong>${esc(cls.title)}</strong><br><span class="muted tiny">${cls.minutes} min • ${cls.credit_cost > 0 ? `${cls.credit_cost} Kredit Pilatex` : "Included All-Club"}</span></td>
            <td class="nowrap">${esc(cls.instructor)}</td>
            <td style="min-width:130px">
              <div class="nowrap tiny"><strong>${cls.booked_count}/${cls.capacity}</strong> (${pct}%)</div>
              <div class="progress-track" style="margin-top:4px"><div class="progress-fill" style="width:${pct}%"></div></div>
            </td>
            <td class="nowrap">
              <span class="badge badge-lime">${(cls.roster || []).length} tracked</span>
              ${wl > 0 ? `<span class="badge badge-orange">${wl} WL</span>` : ""}
            </td>
            <td>
              <div class="actions-row">
                <button type="button" class="btn btn-sm btn-cyan" data-quick-enroll="${esc(cls.id)}">+ Enroll</button>
                <button type="button" class="btn btn-sm btn-secondary" data-edit-class="${esc(cls.id)}">Edit</button>
                <button type="button" class="btn btn-sm btn-danger" data-delete-class="${esc(cls.id)}" data-class-title="${esc(cls.title)}">Delete</button>
              </div>
            </td>
          </tr>
        `;
      }).join("")
    : `<tr><td colspan="6" class="muted">Tidak ada jadwal kelas yang cocok.</td></tr>`;
}

// ===== View 3B: Coaches & PT =====

function renderCoaches(ov) {
  const scopedCoaches = scopedData(ov).coaches;
  const activeCoaches = scopedCoaches.filter((c) => c.status !== "INACTIVE").length;
  const totalClasses = scopedCoaches.reduce((s, c) => s + c.classes_count, 0);
  const totalPT = scopedCoaches.reduce((s, c) => s + c.scheduled_pt_count + c.completed_pt_count, 0);
  const avgRating = scopedCoaches.length
    ? (scopedCoaches.reduce((s, c) => s + parseFloat(c.rating || "4.9"), 0) / scopedCoaches.length).toFixed(2)
    : "5.00";

  renderKPIStrip("coach-kpi-grid", [
    { label: "Active Coaches (iOS Mode)", value: `${activeCoaches} / ${scopedCoaches.length}`, sub: "Login langsung via app iOS FITX", trend: "RBAC Live", color: "#abf900", cls: "", pts: [2, 3, 3, 4, 4, Math.max(1, activeCoaches)] },
    { label: "Studio Classes Assigned", value: `${totalClasses} classes`, sub: "Pilatex, Les Mills, Muay Thai, HYROX", trend: "Balanced", color: "#22d3ee", cls: "cyan", pts: [3, 4, 4, 5, 5, Math.max(1, totalClasses)] },
    { label: "PT 1-on-1 Sessions", value: `${totalPT} sessions`, sub: `${ov.pt_sessions.filter((p) => p.status === "SCHEDULED").length} scheduled • ${ov.pt_sessions.filter((p) => p.status === "COMPLETED").length} completed`, trend: "High Util", color: "#fb923c", cls: "orange", pts: [1, 2, 2, 3, 4, Math.max(1, totalPT)] },
    { label: "Avg Coach Rating", value: `${avgRating} ★`, sub: "Est. PT payout " + formatCompactIDR(Math.max(1, totalPT) * 350000), trend: "Top Tier", color: "#abf900", cls: "", pts: [4.7, 4.8, 4.8, 4.9, 4.9, Number(avgRating)] },
  ], `<path d="M6.5 6.5h11"/><path d="M6.5 17.5h11"/><path d="M4 9.5v5"/><path d="M20 9.5v5"/><path d="M2 11v2"/><path d="M22 11v2"/><path d="M12 6.5v11"/>`);

  const q = state.coachQuery.trim().toLowerCase();
  const list = (ov.coaches || []).filter((c) => {
    if (state.globalBranch !== "ALL" && c.club_id !== state.globalBranch) return false;
    if (state.coachClub !== "ALL" && c.club_id !== state.coachClub) return false;
    const st = c.status === "INACTIVE" ? "INACTIVE" : "ACTIVE";
    if (state.coachStatus !== "ALL" && st !== state.coachStatus) return false;
    return !q ||
      c.name.toLowerCase().includes(q) ||
      c.specialty.toLowerCase().includes(q) ||
      c.club_name.toLowerCase().includes(q) ||
      (c.email || "").toLowerCase().includes(q);
  });

  $("#coaches-grid").innerHTML = list.map((c) => {
    const art = CLASS_ART[c.image_name] || "assets/workout_strength.jpg";
    const active = c.status !== "INACTIVE";
    const allowed = canEditClub(c.club_id || "bintaro");
    const utilPct = Math.min(100, 35 + (c.classes_count * 18) + ((c.scheduled_pt_count + c.completed_pt_count) * 16));
    const estPayout = (c.classes_count * 250000) + ((c.scheduled_pt_count + c.completed_pt_count) * 350000);
    return `
      <article class="class-card">
        <div class="class-hero">
          <img src="${art}" alt="${esc(c.name)}">
          <div class="class-hero-scrim"></div>
          <div class="class-hero-top">
            <span class="badge ${active ? "badge-lime" : "badge-orange"}">${active ? "ACTIVE • iOS COACH" : "INACTIVE"}</span>
            <span class="badge badge-lime">${esc(c.rating || "5.0")} ★</span>
          </div>
          <div class="class-hero-bottom">
            <h3>${esc(c.name)}</h3>
            <p class="muted tiny">${esc(c.specialty)}</p>
          </div>
        </div>
        <div class="class-body">
          <div class="card-head" style="margin-bottom:0">
            <div class="muted tiny"><strong>${esc(c.club_name)}</strong> • <span class="mono">${esc(c.email || "-")}</span></div>
            <span class="badge badge-cyan">${esc(formatCompactIDR(estPayout))} est.</span>
          </div>
          <div class="coach-meta-grid">
            <div class="coach-stat"><strong>${c.classes_count}</strong><span>Classes</span></div>
            <div class="coach-stat"><strong>${c.scheduled_pt_count}</strong><span>PT Booked</span></div>
            <div class="coach-stat"><strong>${c.completed_pt_count}</strong><span>PT Done</span></div>
          </div>
          <div>
            <div class="club-meter-top"><span class="muted">Weekly Load</span><strong class="mono">${utilPct}%</strong></div>
            <div class="progress-track" style="margin-top:4px"><div class="progress-fill" style="width:${utilPct}%"></div></div>
          </div>
          <div>
            <div class="muted tiny" style="margin-bottom:5px">Slot PT 1-on-1 Tersedia:</div>
            <div class="perk-row">${(c.slots || []).map((sl) => `<span class="perk-tag">${esc(sl)}</span>`).join("")}</div>
          </div>
          <div class="actions-row" style="margin-top:4px">
            <button type="button" class="btn btn-sm btn-primary" data-book-pt-coach="${esc(c.id)}">+ Book PT</button>
            <button type="button" class="btn btn-sm btn-secondary" data-edit-coach="${esc(c.id)}" ${allowed ? "" : "disabled"}>Edit</button>
            <button type="button" class="btn btn-sm btn-ghost" data-copy-text="${esc(c.email || "")}">Copy Login</button>
            <button type="button" class="btn btn-sm ${active ? "btn-orange" : "btn-cyan"}" data-toggle-coach="${esc(c.id)}" data-coach-status="${active ? "INACTIVE" : "ACTIVE"}" ${allowed ? "" : "disabled"}>
              ${active ? "Deactivate" : "Activate"}
            </button>
          </div>
        </div>
      </article>
    `;
  }).join("") || `<div class="card muted">Tidak ada coach yang cocok dengan filter.</div>`;

  const pts = ov.pt_sessions || [];
  $("#coach-pt-pill").textContent = `${pts.length} Sessions`;
  $("#coach-pt-tbody").innerHTML = pts.length
    ? pts.map((pt) => `
      <tr>
        <td class="mono nowrap">${esc(pt.session_code)}</td>
        <td class="nowrap"><strong>${esc(pt.trainer_name)}</strong><br><span class="muted tiny">${esc(pt.club_name)}</span></td>
        <td><strong>${esc(pt.member_name)}</strong><br><span class="muted tiny">${esc(pt.focus_goal)}</span></td>
        <td class="nowrap">${esc(pt.slot_label)}</td>
        <td class="nowrap">
          <div class="actions-row">
            <span class="badge ${pt.status === "COMPLETED" ? "badge-lime" : "badge-cyan"}">${esc(pt.status)}</span>
            ${pt.status === "SCHEDULED" ? `<button type="button" class="btn btn-sm btn-primary" data-complete-pt="${esc(pt.id)}">Sign-Off</button>` : ""}
          </div>
        </td>
      </tr>
    `).join("")
    : `<tr><td colspan="5" class="muted">Belum ada sesi PT 1-on-1 terjadwal.</td></tr>`;
}

// ===== View 4: Clubs & Crowd =====

function crowdDotClass(level) {
  if (level === "Quiet") return "dot-lime";
  if (level === "Moderate") return "dot-cyan";
  return "dot-orange";
}

function renderClubMiniRow(club) {
  const allowed = canEditClub(club.id);
  const levels = ["Quiet", "Moderate", "Active"];
  return `
    <div class="club-mini-row">
      <div>
        <div class="club-title-row">
          <span class="dot ${crowdDotClass(club.crowd_level)}"></span>
          <strong>${esc(club.name)}</strong>
        </div>
        <div class="muted tiny">${esc(club.city)} ${allowed ? "" : "• Read-only"}</div>
      </div>
      <div class="crowd-seg" role="group" aria-label="Crowd level ${esc(club.name)}">
        ${levels.map((lvl) => `
          <button type="button"
            class="crowd-btn ${club.crowd_level === lvl ? "active" : ""}"
            data-crowd-club="${esc(club.id)}"
            data-crowd-level="${lvl}"
            ${allowed ? "" : "disabled"}
          >${lvl}</button>
        `).join("")}
      </div>
    </div>
  `;
}

function renderClubs(ov) {
  const quietN = ov.clubs.filter((c) => c.crowd_level === "Quiet").length;
  const modN = ov.clubs.filter((c) => c.crowd_level === "Moderate").length;
  const actN = ov.clubs.filter((c) => c.crowd_level === "Active").length;
  const estInside = (quietN * 26) + (modN * 54) + (actN * 79);

  renderKPIStrip("club-kpi-grid", [
    { label: "24/7 Turnstiles Online", value: `${ov.clubs.length} / ${ov.clubs.length}`, sub: "Anti-Replay 60s QR active all clubs", trend: "100% Up", color: "#abf900", cls: "", pts: [10, 10, 10, 10, 10, ov.clubs.length] },
    { label: "Est. Live Floor Load", value: `${estInside} members`, sub: `~${Math.round(estInside / (ov.clubs.length * 90) * 100)}% avg across 900+ pro machines`, trend: "Live IoT", color: "#22d3ee", cls: "cyan", pts: [280, 340, 410, 460, 430, estInside] },
    { label: "Branch Crowd Distribution", value: `${actN} Active • ${modN} Mod`, sub: `${quietN} cabang dalam kondisi Quiet`, trend: "Balanced", color: "#fb923c", cls: "orange", pts: [2, 3, 4, 3, 2, Math.max(1, actN)] },
    { label: "Home Members & Studios", value: `${ov.members.length} • ${ov.classes.length} cls`, sub: "Akses All-Club lintas 5 kota", trend: "24/7 Access", color: "#abf900", cls: "", pts: [5, 6, 6, 7, 8, ov.members.length] },
  ], `<path d="M6 22V4a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2v18"/><path d="M2 22h20"/>`);

  const q = state.clubQuery.trim().toLowerCase();
  const list = ov.clubs.filter((club) => {
    if (state.clubCrowd !== "ALL" && club.crowd_level !== state.clubCrowd) return false;
    if (state.clubCity !== "ALL" && club.city !== state.clubCity) return false;
    return !q || club.name.toLowerCase().includes(q) || club.address.toLowerCase().includes(q) || club.city.toLowerCase().includes(q);
  });

  const levels = ["Quiet", "Moderate", "Active"];
  $("#clubs-grid").innerHTML = list.map((club) => {
    const homeMembers = ov.members.filter((m) => m.home_club_id === club.id).length;
    const clubClasses = ov.classes.filter((c) => c.club_id === club.id).length;
    const allowed = canEditClub(club.id);
    const loadPct = club.crowd_level === "Active" ? 84 : club.crowd_level === "Moderate" ? 58 : 28;
    const estFloor = Math.round((loadPct / 100) * 90);
    const badgeCls = club.crowd_level === "Quiet" ? "badge-lime" : club.crowd_level === "Moderate" ? "badge-cyan" : "badge-orange";

    return `
      <article class="card club-card">
        <div class="club-card-head">
          <div>
            <div class="club-title-row">
              <span class="dot ${crowdDotClass(club.crowd_level)}"></span>
              <h3>${esc(club.name)}</h3>
            </div>
            <p class="muted tiny" style="margin-top:3px">${esc(club.city)} • ${homeMembers} home members • ${clubClasses} studio classes</p>
          </div>
          <span class="badge ${badgeCls}">${esc(club.crowd_level)}</span>
        </div>

        <p class="muted tiny">${esc(club.address)}</p>

        <div class="club-meter">
          <div class="club-meter-top">
            <span class="muted">Est. Floor Load (90+ Pro Machines)</span>
            <strong class="mono">${estFloor}/90 (${loadPct}%)</strong>
          </div>
          <div class="progress-track"><div class="progress-fill" style="width:${loadPct}%"></div></div>
          <div class="muted tiny">Turnstile QR 24/7: <strong style="color:var(--lime)">ONLINE</strong> • ${allowed ? "Kontrol aktif" : "Read-only scope"}</div>
        </div>

        <div class="perk-row">${(club.perks || []).map((pk) => `<span class="perk-tag">${esc(pk)}</span>`).join("")}</div>

        <div class="club-crowd-bar" role="group" aria-label="Crowd level ${esc(club.name)}">
          ${levels.map((lvl) => `
            <button type="button"
              class="crowd-btn ${club.crowd_level === lvl ? "active" : ""}"
              data-crowd-club="${esc(club.id)}"
              data-crowd-level="${lvl}"
              ${allowed ? "" : "disabled"}
            >${lvl}</button>
          `).join("")}
        </div>
      </article>
    `;
  }).join("") || `<div class="card muted">Tidak ada cabang yang cocok.</div>`;
}

// ===== View 5: Finance, Plans, Promos & PT =====

function getFilteredPayments(ov) {
  const q = state.payQuery.trim().toLowerCase();
  return ov.payments.filter((p) => {
    if (state.payStatus !== "ALL" && p.status !== state.payStatus) return false;
    if (state.payMethod !== "ALL" && p.payment_method !== state.payMethod) return false;
    return !q || p.order_id.toLowerCase().includes(q) || p.plan_name.toLowerCase().includes(q) || p.user_id.toLowerCase().includes(q);
  });
}

function renderPaymentsAndPT(ov) {
  const allPays = ov.payments || [];
  const paidAll = allPays.filter((p) => p.status === "PAID");
  const pendingAll = allPays.filter((p) => p.status === "PENDING");
  const grossRev = paidAll.reduce((s, p) => s + p.amount_idr, 0);
  const pendingRev = pendingAll.reduce((s, p) => s + p.amount_idr, 0);
  const aov = Math.round(grossRev / Math.max(1, paidAll.length));
  const activePromos = (ov.promos || []).filter((p) => p.active).length;

  renderKPIStrip("fin-kpi-grid", [
    { label: "Gross Settled Revenue", value: formatCompactIDR(grossRev), sub: `${paidAll.length} transaksi PAID terverifikasi`, trend: "+21% WoW", color: "#abf900", cls: "", pts: [2.1, 2.8, 3.4, 4.1, 4.9, Math.max(1, grossRev / 1e6)] },
    { label: "Pending VA Exposure", value: formatCompactIDR(pendingRev), sub: `${pendingAll.length} invoice menunggu settlement`, trend: pendingAll.length ? "Actionable" : "Cleared", color: "#fb923c", cls: "orange", pts: [0.9, 0.7, 0.5, 0.4, 0.3, Math.max(0.1, pendingRev / 1e6)] },
    { label: "Avg Order Value (AOV)", value: formatCompactIDR(aov), sub: "Mix All-Club, Pilatex 10-Pack & PT", trend: "High ARPU", color: "#22d3ee", cls: "cyan", pts: [680, 740, 820, 910, 1020, Math.max(200, aov / 1000)] },
    { label: "PT Pipeline & Promos", value: `${ov.pt_sessions.length} PT • ${activePromos} Promos`, sub: `${ov.plans.length} paket aktif sinkron ke iOS`, trend: "Commercial", color: "#abf900", cls: "", pts: [2, 3, 4, 4, 5, Math.max(1, activePromos + ov.pt_sessions.length)] },
  ], `<rect x="2" y="5" width="20" height="14" rx="2"/><line x1="2" y1="10" x2="22" y2="10"/>`);

  // Payment channel mix breakdown bar
  const methodTotals = new Map();
  for (const p of paidAll) {
    methodTotals.set(p.payment_method, (methodTotals.get(p.payment_method) || 0) + p.amount_idr);
  }
  const mixColors = ["#abf900", "#22d3ee", "#fb923c", "#a78bfa", "#38bdf8"];
  const mixEntries = [...methodTotals.entries()].sort((a, b) => b[1] - a[1]);
  const mixTotal = Math.max(1, grossRev);
  $("#fin-method-mix").innerHTML = mixEntries.length
    ? `
      <div class="mix-bar">
        ${mixEntries.map(([name, val], i) => `<div class="mix-seg" style="width:${Math.max(6, Math.round((val / mixTotal) * 100))}%;background:${mixColors[i % mixColors.length]}" data-tip-title="${esc(name)}" data-tip-body="${esc(formatIDR(val))} (${Math.round((val / mixTotal) * 100)}%)"></div>`).join("")}
      </div>
      <div class="mix-legend">
        ${mixEntries.map(([name, val], i) => `
          <span class="mix-legend-item">
            <i class="dot" style="background:${mixColors[i % mixColors.length]}"></i>
            <strong>${esc(name)}</strong>
            <span class="muted mono">${esc(formatCompactIDR(val))} (${Math.round((val / mixTotal) * 100)}%)</span>
          </span>
        `).join("")}
      </div>
    `
    : `<div class="muted tiny">Belum ada pembayaran PAID tercatat.</div>`;

  const pays = getFilteredPayments(ov);
  const paidTotal = pays.filter((p) => p.status === "PAID").reduce((s, p) => s + p.amount_idr, 0);
  $("#revenue-pill").textContent = formatIDR(paidTotal);

  $("#payments-tbody").innerHTML = pays.length
    ? pays.map((p) => {
        const stCls = p.status === "PAID" ? "badge-lime" : p.status === "REFUNDED" ? "badge-cyan" : "badge-orange";
        return `
          <tr>
            <td class="mono nowrap">${esc(p.order_id)}</td>
            <td><strong>${esc(p.plan_name)}</strong><br><span class="muted tiny mono">${esc(p.user_id)}</span></td>
            <td class="nowrap">${esc(p.payment_method)}</td>
            <td class="mono nowrap"><strong>${esc(formatIDR(p.amount_idr))}</strong></td>
            <td class="nowrap">
              <div class="actions-row">
                <span class="badge ${stCls}">${esc(p.status)}</span>
                ${p.status === "PENDING" && isHQ() ? `<button type="button" class="btn btn-sm btn-primary" data-settle-order="${esc(p.order_id)}">Settle PAID</button>` : ""}
                ${p.status === "PAID" && isHQ() ? `<button type="button" class="btn btn-sm btn-ghost" data-refund-order="${esc(p.order_id)}">Refund</button>` : ""}
              </div>
            </td>
          </tr>
        `;
      }).join("")
    : `<tr><td colspan="5" class="muted">Tidak ada transaksi yang cocok.</td></tr>`;

  const ptList = ov.pt_sessions.filter((pt) => state.ptStatus === "ALL" || pt.status === state.ptStatus);
  $("#pt-tbody").innerHTML = ptList.length
    ? ptList.map((pt) => `
      <tr>
        <td><strong>${esc(pt.member_name)}</strong><br><span class="muted tiny">${esc(pt.focus_goal)}</span></td>
        <td class="nowrap">${esc(pt.trainer_name)}<br><span class="muted tiny">${esc(pt.slot_label)}</span></td>
        <td class="nowrap"><span class="badge ${pt.status === "COMPLETED" ? "badge-lime" : "badge-cyan"}">${esc(pt.status)}</span></td>
        <td class="nowrap">
          ${pt.status === "SCHEDULED"
            ? `<button type="button" class="btn btn-sm btn-primary" data-complete-pt="${esc(pt.id)}">Sign-Off</button>`
            : `<span class="badge badge-lime">Verified</span>`}
        </td>
      </tr>
    `).join("")
    : `<tr><td colspan="4" class="muted">Tidak ada sesi PT yang cocok.</td></tr>`;

  $("#plans-grid").innerHTML = (ov.plans || []).map((pl) => `
    <article class="plan-card">
      <div class="card-head" style="margin-bottom:0">
        <strong>${esc(pl.name)}</strong>
        ${pl.popular ? `<span class="badge badge-lime">POPULAR</span>` : ""}
      </div>
      <div class="plan-price">${esc(formatIDR(pl.price_idr))} <span class="muted tiny">/ ${pl.duration_days} hari</span></div>
      <p class="muted tiny">${esc(pl.tagline)}</p>
      <div style="margin-top:auto">
        <button type="button" class="btn btn-sm btn-secondary" data-edit-plan="${esc(pl.id)}" ${isHQ() ? "" : "disabled"}>
          ${isHQ() ? "Edit Harga & Durasi" : "HQ Only"}
        </button>
      </div>
    </article>
  `).join("");

  $("#promos-grid").innerHTML = (ov.promos || []).map((pr) => {
    const pct = Math.min(100, Math.round((pr.redemptions / Math.max(1, pr.max_redemptions)) * 100));
    return `
      <article class="plan-card">
        <div class="card-head" style="margin-bottom:0">
          <span class="promo-code-chip">${esc(pr.code)}</span>
          <span class="badge ${pr.active ? "badge-lime" : "badge-orange"}">${pr.active ? "ACTIVE" : "PAUSED"}</span>
        </div>
        <div><strong>${esc(pr.discount_label)}</strong><div class="muted tiny">${esc(pr.target_plan)}</div></div>
        <div>
          <div class="club-meter-top"><span class="muted">Redemptions</span><strong class="mono">${pr.redemptions}/${pr.max_redemptions} (${pct}%)</strong></div>
          <div class="progress-track" style="margin-top:4px"><div class="progress-fill" style="width:${pct}%"></div></div>
        </div>
        <div class="actions-row" style="margin-top:auto">
          <button type="button" class="btn btn-sm btn-ghost" data-copy-text="${esc(pr.code)}">Copy Code</button>
          <button type="button" class="btn btn-sm ${pr.active ? "btn-orange" : "btn-primary"}" data-toggle-promo="${esc(pr.id)}" ${isHQ() ? "" : "disabled"}>
            ${pr.active ? "Pause" : "Activate"}
          </button>
        </div>
      </article>
    `;
  }).join("");
}

// ===== View 6: Broadcast Studio, Automations & Audit Log =====

function computeBroadcastReach(ov, targetVal) {
  if (!ov) return 0;
  if (!targetVal || targetVal === "all") return ov.members.length;
  if (targetVal === "active") return ov.members.filter((m) => m.membership_status !== "FROZEN").length;
  if (targetVal === "frozen") return ov.members.filter((m) => m.membership_status === "FROZEN").length;
  if (targetVal.startsWith("club:")) {
    const cid = targetVal.slice(5);
    return ov.members.filter((m) => m.home_club_id === cid).length;
  }
  return ov.members.some((m) => m.id === targetVal) ? 1 : 0;
}

function updateBroadcastReachPill() {
  const reach = computeBroadcastReach(state.overview, $("#bc-target")?.value);
  const pill = $("#bc-reach-pill");
  if (pill) pill.textContent = `Reach: ${reach} device${reach === 1 ? "" : "s"}`;
}

function renderBroadcastLog(ov) {
  const list = ov.broadcasts || [];
  const autos = ov.automations || [];
  const totalDevices = list.reduce((s, b) => s + b.sent_count, 0);
  const activeAutos = autos.filter((a) => a.active).length;

  renderKPIStrip("bc-kpi-grid", [
    { label: "Campaigns Sent", value: `${list.length} blasts`, sub: "Instant delivery ke FITX iOS Inbox", trend: "Active", color: "#abf900", cls: "", pts: [1, 2, 2, 3, 3, Math.max(1, list.length)] },
    { label: "Total Devices Reached", value: `${totalDevices} pushes`, sub: `${ov.members.length} perangkat iOS terdaftar`, trend: "99.4% Sent", color: "#22d3ee", cls: "cyan", pts: [4, 7, 9, 11, 14, Math.max(1, totalDevices)] },
    { label: "Avg Push Tap / Open Rate", value: "68.4%", sub: "+11.2% vs gym industry benchmark", trend: "High CTR", color: "#abf900", cls: "", pts: [52, 56, 61, 63, 66, 68.4] },
    { label: "Lifecycle Automations", value: `${activeAutos} / ${autos.length} live`, sub: `${autos.reduce((s, a) => s + a.sent_today, 0)} auto-pushes sent today`, trend: "Always-On", color: "#fb923c", cls: "orange", pts: [2, 2, 3, 3, 3, Math.max(1, activeAutos)] },
  ], `<path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/>`);

  updateBroadcastReachPill();

  $("#bc-automations-grid").innerHTML = autos.map((a) => `
    <article class="auto-card ${a.active ? "on" : ""}">
      <div class="card-head" style="margin-bottom:0">
        <strong>${esc(a.name)}</strong>
        <span class="badge ${a.active ? "badge-lime" : "badge-orange"}">${a.active ? "LIVE" : "PAUSED"}</span>
      </div>
      <p class="muted tiny">Trigger: ${esc(a.trigger)}</p>
      <div class="actions-row">
        <span class="perk-tag">${esc(a.channel)}</span>
        <span class="perk-tag">${a.sent_today} sent today</span>
        <span class="perk-tag">${esc(a.conversion_rate)}</span>
      </div>
      <div style="margin-top:auto">
        <button type="button" class="btn btn-sm ${a.active ? "btn-secondary" : "btn-primary"}" data-toggle-auto="${esc(a.id)}">
          ${a.active ? "Pause Automation" : "Enable Automation"}
        </button>
      </div>
    </article>
  `).join("");

  $("#broadcast-tbody").innerHTML = list.length
    ? list.map((b) => `
      <tr>
        <td class="mono nowrap">${esc(b.sent_at)}</td>
        <td class="nowrap"><span class="badge badge-cyan">${esc(b.target_label)}</span></td>
        <td><strong>${esc(b.title)}</strong><br><span class="muted tiny">${esc(b.body)}</span></td>
        <td class="nowrap"><span class="badge badge-lime">${b.sent_count} devices</span></td>
        <td class="muted tiny nowrap">${esc(b.sent_by)}</td>
      </tr>
    `).join("")
    : `<tr><td colspan="5" class="muted">Belum ada broadcast terkirim.</td></tr>`;
}

// ===== Dynamic Select Population =====

function setOptionsPreserving(el, html, fallbackVal) {
  if (!el) return;
  const prev = el.value;
  el.innerHTML = html;
  if (prev && Array.from(el.options).some((o) => o.value === prev)) {
    el.value = prev;
  } else if (fallbackVal !== undefined) {
    el.value = fallbackVal;
  }
}

function populateSelects(ov) {
  const allClubOpts = `<option value="ALL">All 10 Clubs</option>` +
    ov.clubs.map((c) => `<option value="${esc(c.id)}">${esc(c.name)}</option>`).join("");
  setOptionsPreserving($("#global-branch-filter"), allClubOpts, state.globalBranch);
  $("#global-branch-filter").disabled = !isHQ();

  setOptionsPreserving($("#member-club-filter"), allClubOpts, state.memberClub);
  setOptionsPreserving($("#class-club-filter"), allClubOpts, state.classClub);
  setOptionsPreserving($("#coach-club-filter"), allClubOpts, state.coachClub);

  const cities = [...new Set(ov.clubs.map((c) => c.city))];
  setOptionsPreserving(
    $("#club-city-filter"),
    `<option value="ALL">All Cities</option>` + cities.map((ci) => `<option value="${esc(ci)}">${esc(ci)}</option>`).join(""),
    state.clubCity
  );

  const allowedClubs = isHQ() ? ov.clubs : ov.clubs.filter((c) => c.id === ov.operator.assigned_club_id);
  const clubEditOpts = allowedClubs.map((c) => `<option value="${esc(c.id)}">${esc(c.name)}</option>`).join("");
  setOptionsPreserving($("#cls-club"), clubEditOpts);
  setOptionsPreserving($("#coach-club"), clubEditOpts);
  setOptionsPreserving($("#mem-club"), clubEditOpts);
  setOptionsPreserving($("#ci-club"), clubEditOpts);
  setOptionsPreserving($("#tkt-club"), clubEditOpts);

  const activeCoaches = (ov.coaches || []).filter((c) => c.status !== "INACTIVE");
  const coachOpts = activeCoaches.length
    ? activeCoaches.map((c) => `<option value="${esc(c.name)}">${esc(c.name)} (${esc(c.club_name)})</option>`).join("")
    : `<option value="Coach Raka">Coach Raka</option>`;
  setOptionsPreserving($("#cls-instructor"), coachOpts);

  const memberOpts = ov.members.map((m) => `<option value="${esc(m.id)}">${esc(m.name)} (${esc(m.id)})</option>`).join("");
  setOptionsPreserving($("#ci-member"), memberOpts);
  setOptionsPreserving($("#tkt-member"), `<option value="">Walk-In / Free Trial Lead</option>` + memberOpts);
  setOptionsPreserving($("#enroll-member"), memberOpts);
  setOptionsPreserving($("#ptb-member"), memberOpts);
  setOptionsPreserving($("#mp-member"), memberOpts);

  const classOpts = ov.classes.map((c) => `<option value="${esc(c.id)}">${esc(c.title)} — ${esc(c.schedule_label)} (${c.booked_count}/${c.capacity})</option>`).join("");
  setOptionsPreserving($("#enroll-class"), classOpts);

  const trainerOpts = activeCoaches.map((c) => `<option value="${esc(c.id)}">${esc(c.name)} (${esc(c.club_name)})</option>`).join("");
  setOptionsPreserving($("#ptb-trainer"), trainerOpts);

  const planOpts = (ov.plans || []).map((pl) => `<option value="${esc(pl.id)}">${esc(pl.name)} — ${esc(formatIDR(pl.price_idr))}</option>`).join("");
  setOptionsPreserving($("#mp-plan"), planOpts);

  const bcOpts = `
    <optgroup label="Smart Segments">
      <option value="all">Semua Member (${ov.members.length})</option>
      <option value="active">Hanya Member Aktif (${ov.members.filter((m) => m.membership_status !== "FROZEN").length})</option>
      <option value="frozen">Member Frozen — Win-Back (${ov.members.filter((m) => m.membership_status === "FROZEN").length})</option>
      ${ov.clubs.slice(0, 6).map((c) => `<option value="club:${esc(c.id)}">Cabang ${esc(c.name)}</option>`).join("")}
    </optgroup>
    <optgroup label="Individual Member">
      ${memberOpts}
    </optgroup>
  `;
  setOptionsPreserving($("#bc-target"), bcOpts, "all");
  updateBroadcastReachPill();
}

function switchView(view) {
  state.activeView = view;
  $$(".nav-item").forEach((btn) => btn.classList.toggle("active", btn.dataset.view === view));
  $$(".view-panel").forEach((sec) => {
    sec.hidden = sec.id !== `view-${view}`;
  });
  const [title, subtitle] = VIEW_META[view] || ["FITX Ops", ""];
  $("#view-title").textContent = title;
  $("#view-subtitle").textContent = subtitle;
}

// ===== Floating Chart Tooltip Interaction =====
const tooltipEl = $("#chart-tooltip");
document.addEventListener("pointermove", (e) => {
  const hit = e.target.closest?.("[data-tip-title]");
  if (!hit) {
    tooltipEl.hidden = true;
    return;
  }
  $("#tip-title").textContent = hit.dataset.tipTitle;
  $("#tip-body").textContent = hit.dataset.tipBody || "";
  tooltipEl.hidden = false;
  const x = Math.min(window.innerWidth - 255, e.clientX + 14);
  const y = Math.max(12, e.clientY - 54);
  tooltipEl.style.left = `${x}px`;
  tooltipEl.style.top = `${y}px`;
});

// ===== Keyboard & Global Filter Wiring =====
document.addEventListener("keydown", (e) => {
  if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "k") {
    e.preventDefault();
    if (!$("#app-shell").hidden) $("#global-search").focus();
  }
});

$("#global-branch-filter").addEventListener("change", (e) => {
  state.globalBranch = e.target.value;
  if (state.overview) renderAll();
});

$$("[data-timeframe]").forEach((btn) => {
  btn.addEventListener("click", () => {
    state.timeframe = btn.dataset.timeframe;
    $$("[data-timeframe]").forEach((b) => b.classList.toggle("active", b === btn));
    if (state.overview) {
      renderOverview(state.overview);
      renderAnalyticsBI(state.overview);
    }
  });
});

$$("[data-bi-group]").forEach((btn) => {
  btn.addEventListener("click", () => {
    state.biGroup = btn.dataset.biGroup;
    $$("[data-bi-group]").forEach((b) => b.classList.toggle("active", b === btn));
    if (state.overview) renderAnalyticsBI(state.overview);
  });
});

$("#global-search").addEventListener("input", (e) => {
  state.memberQuery = e.target.value;
  $("#member-search").value = state.memberQuery;
  if (state.memberQuery.trim()) switchView("members");
  if (state.overview) renderMembers(state.overview);
});

// Login & Auth
$$("[data-fill-email]").forEach((btn) => {
  btn.addEventListener("click", () => {
    $("#login-email").value = btn.dataset.fillEmail;
    $("#login-password").value = btn.dataset.fillPass;
  });
});

$("#login-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const errEl = $("#login-error");
  errEl.hidden = true;
  try {
    const res = await api("POST", "/api/v1/auth/login", {
      email: $("#login-email").value.trim(),
      password: $("#login-password").value,
    });
    const role = res.user?.role || "MEMBER";
    if (role !== "SUPER_ADMIN" && role !== "CLUB_STAFF") {
      throw new Error(`Akun ${role} menggunakan aplikasi iOS FITX GYM, bukan Web Admin Portal.`);
    }
    state.token = res.access_token;
    state.globalBranch = role === "CLUB_STAFF" && res.user.assigned_club_id ? res.user.assigned_club_id : "ALL";
    localStorage.setItem(TOKEN_KEY, state.token);
    setLoggedIn(true);
    await loadOverview();
    showToast(`Selamat datang, ${res.user.name} (${role})`);
  } catch (err) {
    errEl.textContent = err.message;
    errEl.hidden = false;
  }
});

$("#btn-logout").addEventListener("click", () => {
  state.token = "";
  state.overview = null;
  state.globalBranch = "ALL";
  localStorage.removeItem(TOKEN_KEY);
  setLoggedIn(false);
});

if (localStorage.getItem(SIDEBAR_KEY) === "1") {
  $("#app-shell").classList.add("sidebar-collapsed");
}
$("#btn-toggle-sidebar")?.addEventListener("click", () => {
  const collapsed = $("#app-shell").classList.toggle("sidebar-collapsed");
  localStorage.setItem(SIDEBAR_KEY, collapsed ? "1" : "0");
});

$("#btn-refresh").addEventListener("click", async () => {
  try {
    await loadOverview();
    showToast("Seluruh data & analitik diperbarui dari Go API");
  } catch (err) {
    showToast(err.message);
  }
});

$$(".nav-item").forEach((btn) => btn.addEventListener("click", () => switchView(btn.dataset.view)));
$$("[data-jump-view]").forEach((btn) => btn.addEventListener("click", () => switchView(btn.dataset.jumpView)));

// Member Cohort & Filters & Export
$$("[data-member-cohort]").forEach((btn) => btn.addEventListener("click", () => {
  state.memberCohort = btn.dataset.memberCohort;
  $$("[data-member-cohort]").forEach((b) => b.classList.toggle("active", b === btn));
  if (state.overview) renderMembers(state.overview);
}));
$$("[data-member-filter]").forEach((btn) => btn.addEventListener("click", () => {
  state.memberFilter = btn.dataset.memberFilter;
  $$("[data-member-filter]").forEach((b) => b.classList.toggle("active", b === btn));
  if (state.overview) renderMembers(state.overview);
}));
$("#member-club-filter").addEventListener("change", (e) => { state.memberClub = e.target.value; if (state.overview) renderMembers(state.overview); });
$("#member-safety-filter").addEventListener("change", (e) => { state.memberSafety = e.target.value; if (state.overview) renderMembers(state.overview); });
$("#member-sort").addEventListener("change", (e) => { state.memberSort = e.target.value; if (state.overview) renderMembers(state.overview); });
$("#member-search").addEventListener("input", (e) => { state.memberQuery = e.target.value; $("#global-search").value = state.memberQuery; if (state.overview) renderMembers(state.overview); });

$("#btn-export-members").addEventListener("click", () => {
  if (!state.overview) return;
  const rows = getFilteredMembers(state.overview).map((m) => [
    m.id, m.name, m.email, m.phone, m.home_club_id, m.membership_tier, m.membership_status,
    m.pilatex_credits, m.pt_sessions, m.late_cancel_strikes, m.emergency_contact_name, m.health_waiver_signed ? "YES" : "NO",
  ]);
  downloadCSV("fitx-members-crm.csv", ["ID", "Name", "Email", "Phone", "Club", "Tier", "Status", "Pilatex", "PT", "Strikes", "Emergency", "PAR-Q"], rows);
});

$("#btn-export-gate").addEventListener("click", () => {
  if (!state.overview) return;
  const rows = scopedData(state.overview).checkins.map((c) => [
    c.checked_in_at, c.user_id, c.member_name, c.club_name, (c.auto_checked_in_classes || []).join("; "),
  ]);
  downloadCSV("fitx-gate-checkins.csv", ["Time", "MemberID", "Member", "Club", "AutoCheckIn"], rows);
});

$("#btn-export-payments").addEventListener("click", () => {
  if (!state.overview) return;
  const rows = getFilteredPayments(state.overview).map((p) => [
    p.order_id, p.user_id, p.plan_name, p.payment_method, p.amount_idr, p.status, p.created_at,
  ]);
  downloadCSV("fitx-midtrans-ledger.csv", ["OrderID", "MemberID", "Plan", "Method", "AmountIDR", "Status", "CreatedAt"], rows);
});

// Service Desk Filters, Mode Switch & CSV Export
$$("[data-sd-mode]").forEach((btn) => btn.addEventListener("click", () => {
  state.sdMode = btn.dataset.sdMode;
  $$("[data-sd-mode]").forEach((b) => b.classList.toggle("active", b === btn));
  if (state.overview) renderTickets(state.overview);
}));
$("#btn-export-tickets").addEventListener("click", () => {
  if (!state.overview) return;
  const rows = getFilteredTickets(state.overview).map((t) => [
    t.id, t.status, t.priority, t.category, t.assignee || "", t.member_name, t.club_name, t.subject, t.created_at, t.resolution_note || "",
  ]);
  downloadCSV("fitx-service-desk.csv", ["TicketID", "Status", "Priority", "Category", "Assignee", "Member", "Club", "Subject", "CreatedAt", "Resolution"], rows);
});
$$("[data-ticket-status]").forEach((btn) => btn.addEventListener("click", () => {
  state.ticketStatus = btn.dataset.ticketStatus;
  $$("[data-ticket-status]").forEach((b) => b.classList.toggle("active", b === btn));
  if (state.overview) renderTickets(state.overview);
}));
$("#ticket-category-filter").addEventListener("change", (e) => { state.ticketCategory = e.target.value; if (state.overview) renderTickets(state.overview); });
$("#ticket-priority-filter").addEventListener("change", (e) => { state.ticketPriority = e.target.value; if (state.overview) renderTickets(state.overview); });
$("#ticket-search").addEventListener("input", (e) => { state.ticketQuery = e.target.value; if (state.overview) renderTickets(state.overview); });

// Class View Mode & Filters
$$("[data-class-view]").forEach((btn) => btn.addEventListener("click", () => {
  state.classView = btn.dataset.classView;
  $$("[data-class-view]").forEach((b) => b.classList.toggle("active", b === btn));
  if (state.overview) renderClasses(state.overview);
}));
$("#class-cat-filter").addEventListener("change", (e) => { state.classCat = e.target.value; if (state.overview) renderClasses(state.overview); });
$("#class-club-filter").addEventListener("change", (e) => { state.classClub = e.target.value; if (state.overview) renderClasses(state.overview); });
$("#class-occ-filter").addEventListener("change", (e) => { state.classOcc = e.target.value; if (state.overview) renderClasses(state.overview); });
$("#class-search").addEventListener("input", (e) => { state.classQuery = e.target.value; if (state.overview) renderClasses(state.overview); });

// Coach Filters
$$("[data-coach-status-filter]").forEach((btn) => btn.addEventListener("click", () => {
  state.coachStatus = btn.dataset.coachStatusFilter;
  $$("[data-coach-status-filter]").forEach((b) => b.classList.toggle("active", b === btn));
  if (state.overview) renderCoaches(state.overview);
}));
$("#coach-club-filter").addEventListener("change", (e) => { state.coachClub = e.target.value; if (state.overview) renderCoaches(state.overview); });
$("#coach-search").addEventListener("input", (e) => { state.coachQuery = e.target.value; if (state.overview) renderCoaches(state.overview); });

// Club Filters
$$("[data-club-crowd-filter]").forEach((btn) => btn.addEventListener("click", () => {
  state.clubCrowd = btn.dataset.clubCrowdFilter;
  $$("[data-club-crowd-filter]").forEach((b) => b.classList.toggle("active", b === btn));
  if (state.overview) renderClubs(state.overview);
}));
$("#club-city-filter").addEventListener("change", (e) => { state.clubCity = e.target.value; if (state.overview) renderClubs(state.overview); });
$("#club-search").addEventListener("input", (e) => { state.clubQuery = e.target.value; if (state.overview) renderClubs(state.overview); });

// Payment & PT Filters
$("#pay-status-filter").addEventListener("change", (e) => { state.payStatus = e.target.value; if (state.overview) renderPaymentsAndPT(state.overview); });
$("#pay-method-filter").addEventListener("change", (e) => { state.payMethod = e.target.value; if (state.overview) renderPaymentsAndPT(state.overview); });
$("#pay-search").addEventListener("input", (e) => { state.payQuery = e.target.value; if (state.overview) renderPaymentsAndPT(state.overview); });
$("#pt-status-filter").addEventListener("change", (e) => { state.ptStatus = e.target.value; if (state.overview) renderPaymentsAndPT(state.overview); });

// Broadcast Templates, Reach Counter, Dual Preview & Export
const BC_TEMPLATES = {
  pilatex: ["promo", "Classes & Pilatex", "Flash Promo Pilatex 10-Pack — Hemat 15%!", "Booking bed Reformer favoritmu sekarang + gratis Grip Socks X-Squad khusus minggu ini."],
  winback: ["promo", "Membership Store", "Kangen Latihan di FITX? Unfreeze Tanpa Biaya!", "Aktifkan kembali akses 24/7 All-Club kamu hari ini dan dapatkan bonus 1 sesi InBody Scan."],
  maintenance: ["access", "Clubs 24/7 Map", "Info Kalibrasi Sauna & Ice Bath (02:00–04:00 WIB)", "Area gym floor & turnstile 24/7 tetap buka normal selama perawatan rutin area sauna."],
  parq: ["access", "Profile & PAR-Q", "Lengkapi Kontak Darurat & PAR-Q 24/7", "Untuk keamanan akses 24/7 tanpa staf, mohon lengkapi Kontak Darurat & persetujuan Health Waiver di halaman Profile."],
  waitlist: ["class", "Classes & Pilatex", "Slot Studio Favorit Kamu Baru Dibuka!", "Ada kursi kosong di Les Mills BODYPUMP & Pilates Reformer malam ini. Amankan spotmu sebelum penuh."],
  renewal: ["promo", "Membership Store", "Perpanjang Lebih Awal — Bonus +2 Kredit Pilatex!", "Khusus X-Squad VIP: perpanjang paket Quarterly hari ini untuk bonus 2 kredit Reformer otomatis."],
};
$$("[data-tpl]").forEach((btn) => btn.addEventListener("click", () => {
  const [cat, link, title, body] = BC_TEMPLATES[btn.dataset.tpl] || [];
  if (!title) return;
  $("#bc-category").value = cat;
  $("#bc-deeplink").value = link;
  $("#bc-title").value = title;
  $("#bc-body").value = body;
  $("#preview-title").textContent = title;
  $("#preview-body").textContent = body;
  $("#preview-deeplink").textContent = `Opens: ${link} →`;
  if (btn.dataset.tpl === "winback") {
    $("#bc-target").value = "frozen";
    updateBroadcastReachPill();
  }
}));

$("#bc-target").addEventListener("change", updateBroadcastReachPill);
$("#bc-deeplink").addEventListener("change", (e) => { $("#preview-deeplink").textContent = `Opens: ${e.target.value} →`; });
$$("[data-bc-preview]").forEach((btn) => btn.addEventListener("click", () => {
  state.bcPreviewMode = btn.dataset.bcPreview;
  $$("[data-bc-preview]").forEach((b) => b.classList.toggle("active", b === btn));
  const isInApp = state.bcPreviewMode === "INAPP";
  $("#phone-time-el").hidden = isInApp;
  $("#phone-inapp-head").hidden = !isInApp;
}));

$("#btn-export-broadcasts").addEventListener("click", () => {
  if (!state.overview) return;
  const rows = (state.overview.broadcasts || []).map((b) => [b.sent_at, b.target_label, b.category, b.title, b.sent_count, b.sent_by]);
  downloadCSV("fitx-broadcast-audit.csv", ["SentAt", "Segment", "Category", "Headline", "Delivered", "Operator"], rows);
});

$("#bc-title").addEventListener("input", (e) => { $("#preview-title").textContent = e.target.value.trim() || "Flash Promo Pilatex 10-Pack"; });
$("#bc-body").addEventListener("input", (e) => { $("#preview-body").textContent = e.target.value.trim() || "Tulis pesan di sebelah kiri untuk melihat preview notifikasi iOS secara langsung."; });

// Modal Openers
function openNewClassDialog() {
  $("#class-dialog-title").textContent = "Buat Jadwal Kelas Baru";
  $("#cls-submit-btn").textContent = "Publikasikan ke iOS";
  $("#cls-id").value = "";
  $("#cls-title").value = "";
  $("#cls-category").value = "pilatex";
  $("#cls-schedule").value = "Tomorrow, 18:30 WIB";
  $("#cls-capacity").value = "18";
  $("#cls-minutes").value = "45";
  $("#cls-credit").value = "0";
  $("#class-dialog").showModal();
}
function openRegisterMemberDialog() {
  $("#member-dialog-title").textContent = "Register Member Baru (Front Desk)";
  $("#member-submit-btn").textContent = "Aktifkan Member";
  $("#member-form").reset();
  $("#mem-edit-id").value = "";
  $("#mem-email").readOnly = false;
  $("#mem-pilatex-wrap").hidden = false;
  $("#mem-pt-wrap").hidden = false;
  $("#mem-phone").value = "+62812";
  $("#mem-pilatex").value = "3";
  $("#mem-pt").value = "1";
  $("#mem-waiver").checked = true;
  $("#member-dialog").showModal();
}
$("#btn-new-class").addEventListener("click", openNewClassDialog);
$("#btn-new-class-2").addEventListener("click", openNewClassDialog);
$("#btn-open-checkin").addEventListener("click", () => $("#checkin-dialog").showModal());
$("#btn-register-member").addEventListener("click", openRegisterMemberDialog);
$("#btn-open-enroll").addEventListener("click", () => {
  $("#enroll-spot").value = "";
  $("#enroll-dialog").showModal();
});
$("#btn-open-pt-book").addEventListener("click", () => $("#pt-book-dialog").showModal());
$("#btn-open-pt-book-coach").addEventListener("click", () => $("#pt-book-dialog").showModal());
$("#btn-manual-pay").addEventListener("click", () => $("#manual-pay-dialog").showModal());
$("#btn-add-promo").addEventListener("click", () => {
  if (!isHQ()) {
    showToast("Pembuatan promo voucher hanya tersedia untuk HQ Super Admin.");
    return;
  }
  $("#promo-form").reset();
  $("#prm-max").value = "50";
  $("#promo-dialog").showModal();
});
$("#btn-add-ticket").addEventListener("click", () => {
  $("#ticket-form").reset();
  $("#ticket-dialog").showModal();
});
$("#btn-add-coach").addEventListener("click", () => {
  $("#coach-dialog-title").textContent = "Tambah Coach / PT Baru";
  $("#coach-submit-btn").textContent = "Buat Coach & Akun iOS";
  $("#coach-id").value = "";
  $("#coach-name").value = "";
  $("#coach-specialty").value = "";
  $("#coach-email").value = "";
  $("#coach-email").required = true;
  $("#coach-password").value = "coach247";
  $("#coach-auth-row").hidden = false;
  $("#coach-phone").value = "+6281200001122";
  $("#coach-image").value = "workout_strength";
  $("#coach-slots").value = "Today, 18:00 WIB; Tomorrow, 09:00 WIB; Tomorrow, 17:30 WIB";
  $("#coach-dialog").showModal();
});

$$("[data-close-dialog]").forEach((btn) => btn.addEventListener("click", () => document.getElementById(btn.dataset.closeDialog)?.close()));
$$("dialog.modal-dialog").forEach((dlg) => dlg.addEventListener("click", (e) => { if (e.target === dlg) dlg.close(); }));

// Delegated Action Handler
document.body.addEventListener("click", async (e) => {
  const crowdBtn = e.target.closest("[data-crowd-club]");
  if (crowdBtn && !crowdBtn.disabled) {
    try {
      await api("PUT", `/api/v1/admin/clubs/${crowdBtn.dataset.crowdClub}/crowd`, { crowd_level: crowdBtn.dataset.crowdLevel });
      await loadOverview();
      showToast(`Crowd status cabang diperbarui ke ${crowdBtn.dataset.crowdLevel}`);
    } catch (err) { showToast(err.message); }
    return;
  }

  const inspectBtn = e.target.closest("[data-inspect-member]");
  if (inspectBtn) { openMemberInspector(inspectBtn.dataset.inspectMember); return; }

  const resetStrikeBtn = e.target.closest("[data-reset-strikes]");
  if (resetStrikeBtn) {
    try {
      await api("POST", `/api/v1/admin/members/${resetStrikeBtn.dataset.resetStrikes}/reset-strikes`);
      $("#member-detail-dialog").close();
      await loadOverview();
      showToast("Late-cancel strike member direset ke 0/3!");
    } catch (err) { showToast(err.message); }
    return;
  }

  const quickCIBtn = e.target.closest("[data-quick-checkin]");
  if (quickCIBtn) {
    try {
      await api("POST", "/api/v1/admin/checkins/manual", { member_id: quickCIBtn.dataset.quickCheckin, club_id: quickCIBtn.dataset.quickClub });
      $("#member-detail-dialog").close();
      await loadOverview();
      showToast("Gate 24/7 terbuka & check-in manual tercatat!");
    } catch (err) { showToast(err.message); }
    return;
  }

  const freezeBtn = e.target.closest("[data-toggle-freeze]");
  if (freezeBtn) {
    const id = freezeBtn.dataset.toggleFreeze;
    const isFrozen = freezeBtn.dataset.isFrozen === "1";
    try {
      if (isFrozen) {
        await api("POST", `/api/v1/admin/members/${id}/unfreeze`);
        showToast("Membership diaktifkan kembali!");
      } else {
        await api("POST", `/api/v1/admin/members/${id}/freeze`, { days: 14 });
        showToast("Membership di-freeze 14 hari");
      }
      await loadOverview();
    } catch (err) { showToast(err.message); }
    return;
  }

  const creditBtn = e.target.closest("[data-open-credits]");
  if (creditBtn) {
    $("#member-detail-dialog").close();
    $("#credits-member-id").value = creditBtn.dataset.openCredits;
    $("#credits-member-label").textContent = `Member: ${creditBtn.dataset.memberName} (${creditBtn.dataset.openCredits})`;
    $("#credits-pilatex").value = "1";
    $("#credits-pt").value = "0";
    $("#credits-note").value = "";
    $("#credits-dialog").showModal();
    return;
  }

  const checkInBtn = e.target.closest("[data-roster-checkin]");
  if (checkInBtn) {
    try {
      await api("POST", `/api/v1/coach/classes/${checkInBtn.dataset.rosterCheckin}/roster/${checkInBtn.dataset.rosterMember}/checkin`);
      await loadOverview();
      showToast("Peserta berhasil di-check-in studio!");
    } catch (err) { showToast(err.message); }
    return;
  }

  const promoBtn = e.target.closest("[data-roster-promote]");
  if (promoBtn) {
    try {
      await api("POST", `/api/v1/coach/classes/${promoBtn.dataset.rosterPromote}/roster/${promoBtn.dataset.rosterMember}/promote`);
      await loadOverview();
      showToast("Peserta waitlist dipromosikan!");
    } catch (err) { showToast(err.message); }
    return;
  }

  const editClassBtn = e.target.closest("[data-edit-class]");
  if (editClassBtn) {
    const cls = state.overview?.classes.find((c) => c.id === editClassBtn.dataset.editClass);
    if (!cls) return;
    $("#class-dialog-title").textContent = `Edit ${cls.title}`;
    $("#cls-submit-btn").textContent = "Simpan Perubahan";
    $("#cls-id").value = cls.id;
    $("#cls-title").value = cls.title;
    $("#cls-category").value = cls.category;
    $("#cls-club").value = cls.club_id;
    $("#cls-instructor").value = cls.instructor;
    $("#cls-schedule").value = cls.schedule_label;
    $("#cls-capacity").value = String(cls.capacity);
    $("#cls-minutes").value = String(cls.minutes);
    $("#cls-credit").value = String(cls.credit_cost);
    $("#class-dialog").showModal();
    return;
  }

  const delClassBtn = e.target.closest("[data-delete-class]");
  if (delClassBtn) {
    if (!window.confirm(`Hapus kelas "${delClassBtn.dataset.classTitle}" dari jadwal?`)) return;
    try {
      await api("DELETE", `/api/v1/admin/classes/${delClassBtn.dataset.deleteClass}`);
      await loadOverview();
      showToast("Kelas dihapus dari jadwal");
    } catch (err) { showToast(err.message); }
    return;
  }

  const ptBtn = e.target.closest("[data-complete-pt]");
  if (ptBtn) {
    try {
      await api("POST", `/api/v1/coach/pt/${ptBtn.dataset.completePt}/complete`);
      await loadOverview();
      showToast("Sesi PT diverifikasi selesai (+450 kcal ke member)");
    } catch (err) { showToast(err.message); }
    return;
  }

  const settleBtn = e.target.closest("[data-settle-order]");
  if (settleBtn) {
    try {
      await api("POST", `/api/v1/admin/payments/${settleBtn.dataset.settleOrder}/settle`);
      await loadOverview();
      showToast("Pembayaran Midtrans ditandai PAID & membership diperpanjang!");
    } catch (err) { showToast(err.message); }
    return;
  }

  const editPlanBtn = e.target.closest("[data-edit-plan]");
  if (editPlanBtn && !editPlanBtn.disabled) {
    const pl = state.overview?.plans.find((p) => p.id === editPlanBtn.dataset.editPlan);
    if (!pl) return;
    $("#plan-dialog-title").textContent = `Edit ${pl.name}`;
    $("#plan-id").value = pl.id;
    $("#plan-price").value = String(pl.price_idr);
    $("#plan-days").value = String(pl.duration_days);
    $("#plan-tagline").value = pl.tagline;
    $("#plan-popular").checked = !!pl.popular;
    $("#plan-dialog").showModal();
    return;
  }

  const tktBtn = e.target.closest("[data-ticket-action]");
  if (tktBtn) {
    const nextStatus = tktBtn.dataset.nextStatus;
    const note = nextStatus === "RESOLVED" ? "Diselesaikan oleh tim FITX Care." : "";
    try {
      await api("PUT", `/api/v1/admin/tickets/${tktBtn.dataset.ticketAction}`, { status: nextStatus, resolution_note: note });
      await loadOverview();
      showToast(nextStatus === "RESOLVED" ? "Tiket diselesaikan & notifikasi dikirim ke iOS!" : "Status tiket diperbarui ke IN_PROGRESS");
    } catch (err) { showToast(err.message); }
    return;
  }

  const sdSelect = e.target.closest("[data-sd-select]");
  if (sdSelect) {
    state.selectedTicketID = sdSelect.dataset.sdSelect;
    if (state.overview) renderTickets(state.overview);
    return;
  }

  const sdOpenConsole = e.target.closest("[data-sd-open-console]");
  if (sdOpenConsole) {
    state.selectedTicketID = sdOpenConsole.dataset.sdOpenConsole;
    state.sdMode = "INBOX";
    $$("[data-sd-mode]").forEach((b) => b.classList.toggle("active", b.dataset.sdMode === "INBOX"));
    if (state.overview) renderTickets(state.overview);
    return;
  }

  const sdMacro = e.target.closest("[data-sd-macro]");
  if (sdMacro) {
    const input = $("#sd-reply-input");
    if (input) {
      input.value = sdMacro.dataset.sdMacro;
      input.focus();
    }
    return;
  }

  const sdSend = e.target.closest("[data-sd-send]");
  if (sdSend) {
    const input = $("#sd-reply-input");
    const body = input?.value.trim() || "";
    if (!body) {
      showToast("Tulis pesan atau pilih quick-reply macro terlebih dahulu.");
      input?.focus();
      return;
    }
    const kind = sdSend.dataset.sdSend;
    try {
      await api("POST", `/api/v1/admin/tickets/${sdSend.dataset.ticketId}/messages`, { kind, body });
      await loadOverview();
      showToast(kind === "MEMBER_REPLY" ? "Balasan tercatat & notifikasi terkirim ke iOS!" : "Catatan internal shift ditambahkan!");
    } catch (err) { showToast(err.message); }
    return;
  }

  const sdResolve = e.target.closest("[data-sd-resolve]");
  if (sdResolve) {
    const customNote = $("#sd-reply-input")?.value.trim() || "Diselesaikan oleh tim FITX Care.";
    try {
      await api("PUT", `/api/v1/admin/tickets/${sdResolve.dataset.sdResolve}`, { status: "RESOLVED", resolution_note: customNote });
      await loadOverview();
      showToast("Tiket diselesaikan & notifikasi terkirim ke iOS!");
    } catch (err) { showToast(err.message); }
    return;
  }

  const sdReopen = e.target.closest("[data-sd-reopen]");
  if (sdReopen) {
    try {
      await api("PUT", `/api/v1/admin/tickets/${sdReopen.dataset.sdReopen}`, { status: "OPEN" });
      await loadOverview();
      showToast("Tiket dibuka kembali untuk tindak lanjut!");
    } catch (err) { showToast(err.message); }
    return;
  }

  const sdConvert = e.target.closest("[data-sd-convert-lead]");
  if (sdConvert) {
    const t = (state.overview?.tickets || []).find((x) => x.id === sdConvert.dataset.sdConvertLead);
    if (!t) return;
    openRegisterMemberDialog();
    const cleanName = t.member_name.replace(/\s*\(.*?\)\s*/g, "").trim();
    const emailSlug = cleanName.toLowerCase().replace(/[^a-z0-9]+/g, ".").replace(/^\.|\.$/g, "") || "lead";
    $("#mem-name").value = cleanName;
    $("#mem-email").value = `${emailSlug}@fitxgym.id`;
    $("#mem-club").value = t.club_id || "bintaro";
    return;
  }

  const sdRemind = e.target.closest("[data-sd-remind-safety]");
  if (sdRemind) {
    try {
      await api("POST", "/api/v1/admin/broadcast", {
        target_member_id: sdRemind.dataset.sdRemindSafety,
        category: "access",
        title: "Lengkapi Keamanan 24/7 (PAR-Q & Kontak Darurat)",
        body: "Halo! Mohon lengkapi Kontak Darurat & persetujuan Health Waiver (PAR-Q) di halaman Profile aplikasi FITX untuk kenyamanan akses gym 24/7.",
      });
      await loadOverview();
      showToast(`Reminder keamanan 24/7 dikirim ke iOS ${sdRemind.dataset.memberName || "member"}!`);
    } catch (err) { showToast(err.message); }
    return;
  }

  const concierge = e.target.closest("[data-concierge-action]");
  if (concierge) {
    const act = concierge.dataset.conciergeAction;
    if (act === "gate") {
      $("#checkin-dialog").showModal();
    } else if (act === "trial") {
      openRegisterMemberDialog();
      $("#mem-tier").value = "FREE TRIAL PASS";
      $("#mem-pilatex").value = "1";
      $("#mem-pt").value = "0";
    } else if (act === "facility") {
      $("#ticket-form").reset();
      $("#tkt-category").value = "FACILITY";
      $("#tkt-priority").value = "HIGH";
      $("#tkt-subject").value = "Laporan Fasilitas / Sauna 24/7: ";
      $("#ticket-dialog").showModal();
    } else if (act === "lostfound") {
      $("#ticket-form").reset();
      $("#tkt-category").value = "FACILITY";
      $("#tkt-priority").value = "NORMAL";
      $("#tkt-subject").value = "Lost & Found: ";
      $("#ticket-dialog").showModal();
    }
    return;
  }

  const editCoachBtn = e.target.closest("[data-edit-coach]");
  if (editCoachBtn && !editCoachBtn.disabled) {
    const coach = (state.overview?.coaches || []).find((c) => c.id === editCoachBtn.dataset.editCoach);
    if (!coach) return;
    $("#coach-dialog-title").textContent = `Edit ${coach.name}`;
    $("#coach-submit-btn").textContent = "Simpan Perubahan";
    $("#coach-id").value = coach.id;
    $("#coach-name").value = coach.name;
    $("#coach-specialty").value = coach.specialty;
    $("#coach-club").value = coach.club_id || "bintaro";
    $("#coach-phone").value = coach.phone || "";
    $("#coach-image").value = coach.image_name || "workout_strength";
    $("#coach-slots").value = (coach.slots || []).join("; ");
    $("#coach-email").required = false;
    $("#coach-auth-row").hidden = true;
    $("#coach-dialog").showModal();
    return;
  }

  const toggleCoachBtn = e.target.closest("[data-toggle-coach]");
  if (toggleCoachBtn && !toggleCoachBtn.disabled) {
    const nextStatus = toggleCoachBtn.dataset.coachStatus;
    try {
      await api("PUT", `/api/v1/admin/coaches/${toggleCoachBtn.dataset.toggleCoach}`, { status: nextStatus });
      await loadOverview();
      showToast(`Status coach diubah ke ${nextStatus}`);
    } catch (err) { showToast(err.message); }
    return;
  }

  const editMemBtn = e.target.closest("[data-edit-member]");
  if (editMemBtn) {
    const m = state.overview?.members.find((x) => x.id === editMemBtn.dataset.editMember);
    if (!m) return;
    if ($("#member-detail-dialog").open) $("#member-detail-dialog").close();
    $("#member-dialog-title").textContent = `Edit Member: ${m.name}`;
    $("#member-submit-btn").textContent = "Simpan Perubahan";
    $("#mem-edit-id").value = m.id;
    $("#mem-name").value = m.name;
    $("#mem-email").value = m.email;
    $("#mem-email").readOnly = true;
    $("#mem-phone").value = m.phone;
    $("#mem-club").value = m.home_club_id;
    $("#mem-tier").value = m.membership_tier;
    $("#mem-ec-name").value = m.emergency_contact_name || "";
    $("#mem-ec-phone").value = m.emergency_contact_phone || "";
    $("#mem-waiver").checked = !!m.health_waiver_signed;
    $("#mem-pilatex-wrap").hidden = true;
    $("#mem-pt-wrap").hidden = true;
    $("#member-dialog").showModal();
    return;
  }

  const enrollBtn = e.target.closest("[data-quick-enroll]");
  if (enrollBtn) {
    $("#enroll-class").value = enrollBtn.dataset.quickEnroll;
    $("#enroll-spot").value = "";
    $("#enroll-dialog").showModal();
    return;
  }

  const bookPtCoachBtn = e.target.closest("[data-book-pt-coach]");
  if (bookPtCoachBtn) {
    $("#ptb-trainer").value = bookPtCoachBtn.dataset.bookPtCoach;
    $("#pt-book-dialog").showModal();
    return;
  }

  const bulkCrowdBtn = e.target.closest("[data-bulk-crowd]");
  if (bulkCrowdBtn) {
    try {
      await api("POST", "/api/v1/admin/clubs/crowd/bulk", { preset: bulkCrowdBtn.dataset.bulkCrowd });
      await loadOverview();
      showToast(`Preset keramaian ${bulkCrowdBtn.dataset.bulkCrowd.replace("_", " ")} diterapkan ke jaringan FITX!`);
    } catch (err) { showToast(err.message); }
    return;
  }

  const refundBtn = e.target.closest("[data-refund-order]");
  if (refundBtn) {
    if (!window.confirm(`Proses refund untuk transaksi ${refundBtn.dataset.refundOrder}?`)) return;
    try {
      await api("POST", `/api/v1/admin/payments/${refundBtn.dataset.refundOrder}/refund`);
      await loadOverview();
      showToast("Transaksi direfund & notifikasi terkirim ke member iOS!");
    } catch (err) { showToast(err.message); }
    return;
  }

  const togglePromoBtn = e.target.closest("[data-toggle-promo]");
  if (togglePromoBtn && !togglePromoBtn.disabled) {
    try {
      await api("PUT", `/api/v1/admin/promos/${togglePromoBtn.dataset.togglePromo}/toggle`);
      await loadOverview();
      showToast("Status kode promo diperbarui!");
    } catch (err) { showToast(err.message); }
    return;
  }

  const toggleAutoBtn = e.target.closest("[data-toggle-auto]");
  if (toggleAutoBtn) {
    try {
      await api("PUT", `/api/v1/admin/automations/${toggleAutoBtn.dataset.toggleAuto}/toggle`);
      await loadOverview();
      showToast("Status automasi push iOS diperbarui!");
    } catch (err) { showToast(err.message); }
    return;
  }

  const copyBtn = e.target.closest("[data-copy-text]");
  if (copyBtn) {
    const val = copyBtn.dataset.copyText || "";
    if (val && navigator.clipboard) {
      navigator.clipboard.writeText(val).catch(() => {});
    }
    showToast(`Disalin ke clipboard: ${val}`);
  }
});

// Delegated Change Handler (Service Desk PIC & Priority)
document.body.addEventListener("change", async (e) => {
  const assigneeSel = e.target.closest("[data-sd-assignee]");
  if (assigneeSel) {
    try {
      await api("PUT", `/api/v1/admin/tickets/${assigneeSel.dataset.sdAssignee}`, { assignee: assigneeSel.value });
      await loadOverview();
      showToast(`PIC tiket ditugaskan ke ${assigneeSel.value}`);
    } catch (err) { showToast(err.message); }
    return;
  }

  const prioSel = e.target.closest("[data-sd-priority]");
  if (prioSel) {
    try {
      await api("PUT", `/api/v1/admin/tickets/${prioSel.dataset.sdPriority}`, { priority: prioSel.value });
      await loadOverview();
      showToast(`Prioritas tiket diubah ke ${prioSel.value}`);
    } catch (err) { showToast(err.message); }
  }
});

// Form Submissions
$("#credits-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    await api("POST", `/api/v1/admin/members/${$("#credits-member-id").value}/credits`, {
      pilatex_delta: Number($("#credits-pilatex").value),
      pt_delta: Number($("#credits-pt").value),
      note: $("#credits-note").value.trim(),
    });
    $("#credits-dialog").close();
    await loadOverview();
    showToast("Saldo kredit member diperbarui!");
  } catch (err) { showToast(err.message); }
});

$("#class-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const id = $("#cls-id").value;
  const clubID = $("#cls-club").value;
  const club = state.overview?.clubs.find((c) => c.id === clubID);
  const payload = {
    title: $("#cls-title").value.trim(),
    category: $("#cls-category").value,
    club_id: clubID,
    studio: `X Studio • ${(club?.name || "FITX").replace("FITX ", "")}`,
    instructor: $("#cls-instructor").value.trim(),
    schedule_label: $("#cls-schedule").value.trim(),
    capacity: Number($("#cls-capacity").value),
    minutes: Number($("#cls-minutes").value),
    credit_cost: Number($("#cls-credit").value),
  };
  try {
    if (id) {
      await api("PUT", `/api/v1/admin/classes/${id}`, payload);
      showToast("Jadwal kelas diperbarui!");
    } else {
      await api("POST", "/api/v1/admin/classes", payload);
      showToast("Kelas baru langsung tayang di app iOS!");
    }
    $("#class-dialog").close();
    await loadOverview();
    switchView("classes");
  } catch (err) { showToast(err.message); }
});

$("#coach-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const id = $("#coach-id").value;
  const slots = $("#coach-slots").value.split(";").map((s) => s.trim()).filter(Boolean);
  try {
    if (id) {
      await api("PUT", `/api/v1/admin/coaches/${id}`, {
        name: $("#coach-name").value.trim(),
        specialty: $("#coach-specialty").value.trim(),
        club_id: $("#coach-club").value,
        phone: $("#coach-phone").value.trim(),
        image_name: $("#coach-image").value,
        slots,
      });
      showToast("Data Coach diperbarui & sinkron ke iOS!");
    } else {
      await api("POST", "/api/v1/admin/coaches", {
        name: $("#coach-name").value.trim(),
        email: $("#coach-email").value.trim(),
        password: $("#coach-password").value,
        phone: $("#coach-phone").value.trim(),
        specialty: $("#coach-specialty").value.trim(),
        club_id: $("#coach-club").value,
        image_name: $("#coach-image").value,
        slots,
      });
      showToast("Coach baru dibuat — langsung bisa login iOS Coach Mode!");
    }
    $("#coach-dialog").close();
    await loadOverview();
    switchView("coaches");
  } catch (err) { showToast(err.message); }
});

$("#member-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const editID = $("#mem-edit-id").value;
  try {
    if (editID) {
      await api("PUT", `/api/v1/admin/members/${editID}`, {
        name: $("#mem-name").value.trim(),
        phone: $("#mem-phone").value.trim(),
        home_club_id: $("#mem-club").value,
        membership_tier: $("#mem-tier").value,
        emergency_contact_name: $("#mem-ec-name").value.trim(),
        emergency_contact_phone: $("#mem-ec-phone").value.trim(),
        health_waiver_signed: $("#mem-waiver").checked,
      });
      showToast("Profil & kepatuhan 24/7 member berhasil diperbarui!");
    } else {
      await api("POST", "/api/v1/admin/members", {
        name: $("#mem-name").value.trim(),
        email: $("#mem-email").value.trim(),
        phone: $("#mem-phone").value.trim(),
        home_club_id: $("#mem-club").value,
        membership_tier: $("#mem-tier").value,
        pilatex_credits: Number($("#mem-pilatex").value),
        pt_sessions: Number($("#mem-pt").value),
        emergency_contact_name: $("#mem-ec-name").value.trim(),
        emergency_contact_phone: $("#mem-ec-phone").value.trim(),
        health_waiver_signed: $("#mem-waiver").checked,
      });
      showToast("Member baru aktif & siap login di app iOS!");
    }
    $("#member-dialog").close();
    await loadOverview();
    switchView("members");
  } catch (err) { showToast(err.message); }
});

$("#enroll-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const classID = $("#enroll-class").value;
  const spotVal = Number($("#enroll-spot").value || 0);
  try {
    await api("POST", `/api/v1/admin/classes/${classID}/enroll`, {
      member_id: $("#enroll-member").value,
      spot_number: spotVal > 0 ? spotVal : 0,
    });
    $("#enroll-dialog").close();
    await loadOverview();
    showToast("Member berhasil didaftarkan ke kelas & tiket dikirim ke iOS!");
  } catch (err) { showToast(err.message); }
});

$("#pt-book-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    await api("POST", "/api/v1/admin/pt/book", {
      member_id: $("#ptb-member").value,
      trainer_id: $("#ptb-trainer").value,
      slot_label: $("#ptb-slot").value.trim(),
      focus_goal: $("#ptb-goal").value.trim(),
    });
    $("#pt-book-dialog").close();
    await loadOverview();
    showToast("Sesi PT 1-on-1 terjadwal & sinkron ke iOS Coach Mode!");
  } catch (err) { showToast(err.message); }
});

$("#manual-pay-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    await api("POST", "/api/v1/admin/payments/manual", {
      member_id: $("#mp-member").value,
      plan_id: $("#mp-plan").value,
      payment_method: $("#mp-method").value,
      status: $("#mp-status").value,
    });
    $("#manual-pay-dialog").close();
    await loadOverview();
    showToast("Pembayaran front-desk tercatat & paket langsung aktif!");
  } catch (err) { showToast(err.message); }
});

$("#promo-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    await api("POST", "/api/v1/admin/promos", {
      code: $("#prm-code").value.trim().toUpperCase(),
      discount_label: $("#prm-discount").value.trim(),
      target_plan: $("#prm-plan").value,
      max_redemptions: Number($("#prm-max").value),
    });
    $("#promo-dialog").close();
    await loadOverview();
    showToast("Kode promo baru aktif di engine checkout!");
  } catch (err) { showToast(err.message); }
});

$("#checkin-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    await api("POST", "/api/v1/admin/checkins/manual", {
      member_id: $("#ci-member").value,
      club_id: $("#ci-club").value,
    });
    $("#checkin-dialog").close();
    await loadOverview();
    showToast("Gate 24/7 terbuka & check-in manual tercatat!");
  } catch (err) { showToast(err.message); }
});

$("#ticket-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    const res = await api("POST", "/api/v1/admin/tickets", {
      member_id: $("#tkt-member").value,
      member_name: $("#tkt-guest-name").value.trim(),
      club_id: $("#tkt-club").value,
      category: $("#tkt-category").value,
      priority: $("#tkt-priority").value,
      subject: $("#tkt-subject").value.trim(),
      description: $("#tkt-desc").value.trim(),
    });
    if (res.ticket?.id) state.selectedTicketID = res.ticket.id;
    $("#ticket-dialog").close();
    await loadOverview();
    switchView("services");
    showToast("Tiket layanan tercatat di Service Desk!");
  } catch (err) { showToast(err.message); }
});

$("#plan-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    await api("PUT", `/api/v1/admin/plans/${$("#plan-id").value}`, {
      price_idr: Number($("#plan-price").value),
      duration_days: Number($("#plan-days").value),
      tagline: $("#plan-tagline").value.trim(),
      popular: $("#plan-popular").checked,
    });
    $("#plan-dialog").close();
    await loadOverview();
    showToast("Harga paket diupdate & langsung sinkron ke iOS!");
  } catch (err) { showToast(err.message); }
});

$("#broadcast-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    const res = await api("POST", "/api/v1/admin/broadcast", {
      target_member_id: $("#bc-target").value,
      category: $("#bc-category").value,
      title: $("#bc-title").value.trim(),
      body: $("#bc-body").value.trim(),
    });
    $("#bc-title").value = "";
    $("#bc-body").value = "";
    $("#preview-title").textContent = "Flash Promo Pilatex 10-Pack";
    $("#preview-body").textContent = "Tulis pesan di sebelah kiri untuk melihat preview notifikasi iOS secara langsung.";
    await loadOverview();
    showToast(`Broadcast terkirim ke ${res.sent_count} member!`);
  } catch (err) { showToast(err.message); }
});

(async function init() {
  if (!state.token) {
    setLoggedIn(false);
    return;
  }
  try {
    setLoggedIn(true);
    await loadOverview();
  } catch {
    state.token = "";
    localStorage.removeItem(TOKEN_KEY);
    setLoggedIn(false);
  }
})();
