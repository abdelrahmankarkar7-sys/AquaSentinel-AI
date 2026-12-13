# AquaSentinel AI — Build Brief for the Antigravity Agent

> **To the agent:** Read this whole file first, then look at every file in `design/` and `assets/`.
> Propose an implementation plan, wait for approval, then build the app step by step.
> The UI language is **Arabic (RTL)**. Code, comments and file names are in English.

---

## 1. What the app is

**AquaSentinel AI** is a mobile app for monitoring fish-farm ponds. An **ESP32** board reads four water sensors and sends the readings to the cloud. A machine-learning model (built by the team, running outside the app) **estimates the dissolved oxygen (DO)** from the other sensors, because there is no physical DO sensor, and it **forecasts DO 30 minutes ahead**. When DO is predicted to drop, the system **switches the aerator on automatically**. The aerator can also be controlled manually from the app.

Tagline: *AI-Powered Smart Aquaculture Monitoring and Control System*

### Sensors (physical, on the ESP32)
| id | Arabic name | English | Unit | Default normal range |
|---|---|---|---|---|
| `temp` | درجة الحرارة | Temperature | °C | 24 – 30 |
| `ph` | درجة الحموضة | pH | – | 6.5 – 8.5 |
| `tds` | الأملاح الذائبة | TDS | ppm | < 400 |
| `turb` | عكارة المياه | Turbidity | NTU | < 50 |

### Computed by the AI model (not a sensor)
| id | Meaning | Unit |
|---|---|---|
| `do_now` | Estimated dissolved oxygen now | mg/L |
| `do_30min` | Forecast of DO in 30 minutes | mg/L |
| `water_quality` | Classification: `good` / `medium` / `bad` | – |

Default DO thresholds: **danger < 4.0 mg/L**, **aerator auto-start when forecast < 4.5**, **auto-stop when DO ≥ 5.5**. All thresholds are editable in Settings.

---

## 2. Tech stack (default — change only if the user asks)

- **Flutter** (Android + iOS), Material 3, full **RTL** (`Directionality` / `locale: ar`).
- **Firebase**: Authentication (email + password), **Realtime Database** for live readings and aerator control, Cloud Messaging for push alerts.
- State management: **Riverpod** (or Provider if simpler).
- Charts: `fl_chart`.
- Font: **Readex Pro** (Google Fonts, supports Arabic + Latin).

Until the ESP32 is connected, the app must run on a **mock data source** that produces realistic, slowly changing readings, so every screen works for the demo. Switching to Firebase must be one setting/flag (`useMockData`).

---

## 3. Data contract (Realtime Database)

```
/ponds/{pondId}/
    name: "حوض رقم 1"
    device: { id: "ESP32-01", online: true, lastSeen: 1733500000 }   // unix seconds
    live/                                   // written by ESP32 every 5 s
        temp: 27.4
        ph: 7.6
        tds: 420
        turb: 18
        ts: 1733500000
    ai/                                     // written by the ML service
        do_now: 6.2
        do_30min: 4.8
        water_quality: "medium"
        ts: 1733500000
    history/{pushId}: { ts, temp, ph, tds, turb, do_now }   // every 5 min
    aerator/
        mode: "auto" | "manual"            // written by the app
        manual_on: true | false             // written by the app (used only in manual mode)
        state: true | false                 // actual relay state, written by the ESP32
        start_below: 4.5                    // written by the app
        stop_at: 5.5                        // written by the app
        log/{pushId}: { ts, on: true|false, reason: "auto"|"manual", do: 4.6 }
    thresholds/
        temp: { min: 24, max: 30 }
        ph:   { min: 6.5, max: 8.5 }
        tds:  { max: 400 }
        turb: { max: 50 }
        do_danger: 4.0
    alerts/{pushId}: { ts, type: "do"|"sensor", severity: "danger"|"warn"|"ok", sensor, value, title, message, read: false }
    water/{pushId}: { ts, liters, source: "flow_meter"|"manual" }   // water added to the pond (flow sensor or manual entry in the app)
    settings/: { aerator_kw: 0.75 }
/users/{uid}: { name, farmName, email, ponds: { pondId: true } }
```

ESP32 logic (for the firmware team, not part of the app): read `aerator/mode`; in `auto`, switch the relay on when `ai/do_30min < start_below` and off when `ai/do_now >= stop_at`; in `manual`, follow `manual_on`; always write back `aerator/state`.

---

## 4. Design system (match `design/*.html` exactly)

The HTML files in `design/` are the approved design (version v7). They are written in a small template format: `<sc-for>` = a repeated list, `<sc-if>` = conditional, `{{name}}` = a value from the `<script>` block at the bottom of each file (sample data lives there). Use them as **pixel reference**: sizes, spacing, colors, radii, shadows and copy.

**Layout concept:** a **dark sea-waves header** (`assets/sea-waves.jpg`) at the top of every screen, ending in a **wave-shaped edge** with a thin light-green line, over a **calm off-white body** with white cards. The splash screen is full sea.

| Token | Value | Use |
|---|---|---|
| Body background | `#F2F7FA` | page background under the header |
| Card | `#FFFFFF`, radius 20–22, shadow `0 6px 18px rgba(4,45,75,0.18)` | all cards |
| Header | `#06233A` + `sea-waves.jpg` cover | top of each screen |
| Primary (baby blue) | `#89CFF0`, text on it `#08324A` | main buttons, active segment, gauges |
| Accent (light green) | `#90E4A6` | active tab bar indicator, switches ON, aerator ON, header wave line |
| Text | `#0B2A3C` / muted `#587285` | body text |
| Link / icon blue | `#1B7FB8` | icons, links on white |
| Status OK | text `#23854A` on `#E2F7E9` | "طبيعي" |
| Status warning | text `#A35F00` on `#FFF1DA` | out of range |
| Status danger | text `#C2412F` on `#FDE5E1` | DO danger |
| Header text | `#FFFFFF`, subtitle `#D6ECF7`, text-shadow | on the sea header |

Spacing scale 4/8/12/16/20; screen padding 20; touch targets ≥ 44 px; icons are thin line icons (stroke 2).

**Logos:** `assets/logo-badge.png` (full badge, transparent) is THE logo: large on Splash and Login, 56 px in every screen header, and in every push notification. `assets/logo-icon.png` (round crop of the badge) is only for the launcher app icon.

---

## 5. Screens

**Main app shell = swipeable pages.** After login the user lands in `design/Main.html`: one screen with the sea header, a horizontal **PageView** (swipe left/right with the finger, snapping page by page, RTL order) and the bottom navigation. Swiping and tapping the bottom bar stay in sync (the active tab, the header title/subtitle and the page dots all follow the current page). Pages, in order:

1. **الرئيسية / Dashboard** — DO warning banner, DO card (ring gauge, forecast chip, aerator chip), **four sensor cards in a 2×2 grid** (temp, pH, TDS, turbidity) each with value, status chip, sparkline and normal range; tapping a card opens Sensor detail.
2. **الأكسجين / Oxygen** — ring gauge for `do_now`, `do_30min`, low-DO alert box, chart of the last 2 h + dashed forecast with the aerator-start and danger lines, and the card showing the four sensors used as model inputs.
3. **البدال / Aerator** — segmented "تلقائي / يدوي", big power button (disabled in auto, toggles `manual_on` in manual, shows real `state`), steppers for `start_below` / `stop_at`, today's log.
4. **الإنذارات / Alerts history** — filter chips (الكل / الأكسجين / الحساسات) and the list of past alerts. Alerts are NOT shown as in-app pop-ups: they arrive as real phone notifications (section 6).
5. **التقرير الأسبوعي / Weekly report** (replaces the old raw readings table) — week selector (previous / next week, Saturday → Friday); four summary tiles (aerator electricity kWh, water m³, aerator run hours, alerts count); **pie/donut charts** (`fl_chart` PieChart) that are recalculated for every week:
   - **Electricity** — kWh per day of the week = aerator run time that day × aerator power (`settings/aerator_kw`, default 0.75 kW), legend with kWh and % per day.
   - **Water** — m³ per day used to fill / change pond water (from `water/` records), legend with m³ and %.
   - **One donut per sensor** (temp, pH, TDS, turbidity) and one for DO: % of the week inside the normal range vs above vs below, plus the weekly average.
   - A one-line plain-language weekly summary (e.g. which value was out of range most and on which day the aerator worked most).
   Every page scrolls vertically inside itself when its content is taller than the screen.

Other screens (normal push navigation):
- **Splash** (`design/Splash.html`) — full sea background, large badge, button "ابدأ".
- **Login / Register** (`design/Login.html`) — sea header with badge; login (email/phone, password, forgot password) and register (name, farm name, email/phone, password) with Firebase Auth.
- **Sensor detail** (`design/Sensor.html`) — tabs for the 4 sensors, big value, range bar, 24 h chart with threshold lines, min / average / max, data source (ESP32 + sensor id).
- **Settings** (`design/Settings.html`, opened from the gear in the header) — account; ESP32 status + "ربط جهاز جديد"; normal range per sensor and DO danger level; **aerator power (kW)** used for the electricity report; notification switches; log out.

**Bottom navigation** (floating white bar, light-green indicator): الرئيسية · الأكسجين · البدال · الإنذارات · التقرير.

## 6. Alerts = real phone notifications

`design/Notifications.html` shows how they must look: **system notifications on the phone (lock screen / notification shade)**, delivered even when the app is closed or killed. No in-app pop-up previews.

- Use **Firebase Cloud Messaging** sent from a **Cloud Function** that watches `/ponds/{pondId}/live` and `/ai` and applies the rules below (so it works with the app closed). Handle foreground, background and terminated states (`firebase_messaging` + `flutter_local_notifications`).
- Android: notification channel `do_alerts` with **high importance + sound** for DO danger, channel `sensor_alerts` (default importance) for sensor warnings, channel `reports` for the weekly report. Request notification permission on Android 13+ and iOS.
- Small icon / large icon = the badge logo; title + body in Arabic; DO notifications have two actions: "افتح التطبيق" and "شوف البدال" (deep link to the Aerator page).
- Rules: any sensor outside its `thresholds` → warning "‹sensor› أعلى/أقل من الطبيعي"; `do_30min < start_below` → danger "الأكسجين هيقل في ‹pond›" (+ "البدال اشتغل تلقائياً" in auto mode); `do_now < do_danger` → danger with sound; everything back to normal → info; every Saturday 9:00 → "التقرير الأسبوعي جاهز". Do not repeat the same alert more than once every 15 minutes. Every alert is also saved in `alerts/` for the history page.

## 7. Quality bar

- Real, working app: no placeholder screens, no dead buttons; empty, loading and offline states for every screen ("الجهاز غير متصل").
- Arabic copy exactly as in the design files; numbers and units stay left-to-right.
- Accessible: contrast ≥ 4.5:1, semantic labels on icon buttons.
- Clean structure: `lib/core` (theme, constants), `lib/data` (models, mock + Firebase repositories), `lib/features/<screen>`, `lib/widgets` (shared cards, chips, gauges, wave header).
- Include a `README.md` with setup steps (Firebase project, `flutterfire configure`, run on Android) and how to switch from mock data to live data.

---

## 8. Website (desktop dashboard, 8 pages)

Reference designs in `design/web/` (1440 px wide, must also work on tablet/phone widths). Same Firebase Auth account and same Realtime Database (`/ponds/{pondId}/...`) as the mobile app. Default stack: **Next.js + Tailwind** (fast landing page + dashboard); Flutter Web is acceptable if the user prefers one codebase.

**Shell (all app pages):** fixed **right-hand sidebar** (RTL) with the sea-waves background: badge logo, pond selector, links (لوحة التحكم، الأحواض، التحليلات، البدّال والأتمتة، التقرير الأسبوعي، الإنذارات والإعدادات with unread badge), ESP32 connection card at the bottom. **Top bar:** page title + subtitle, search, **Live data / Demo mode** toggle (demo = mock data source), **dark sea mode** toggle (all colors are CSS variables; light: bg #F2F7FA / card #FFFFFF / ink #0B2A3C; dark: bg #04192A / card #0A2A40 / ink #EAF6FB, see the `LIGHT` and `DARK` objects at the bottom of each file), alerts bell with a dropdown of the last 3 alerts, account. Under the top bar a **Live Pipeline Bar**: ESP32 connected → last reading N s ago → AI model active → aerator mode/state, all live.

Pages:
1. **Landing** (`Landing.html`, public): sea hero with badge, headline, description, buttons "دخول للوحة التحكم" and "تجربة العرض الحي" (opens the dashboard in demo mode); "How it works" 4 steps (ESP32 sensors → Firebase → ML DO forecast → automatic aeration + mobile/web); 6 feature cards; 3 phone mockups; team section (names are placeholders to fill); footer.
2. **Login** (`Login.html`): split screen — sea side with badge and feature points, form side with login / register.
3. **Overview** (`Overview.html`): DO warning banner; 4 sensor cards in one row; DO section (≈70%: ring gauge do_now, do_30min, 2 h chart + dashed forecast with aerator-start and danger lines) next to a 30% column (aerator quick control + last 3 alerts).
4. **Ponds** (`Ponds.html`): KPIs (ponds, connected devices, warnings, danger), one card per pond (status ممتاز/تحذير/خطر, ESP32 state, DO now and in 30 min, 4 sensor values, aerator state, "تفاصيل الحوض"), add-pond button, comparison table.
5. **Analytics** (`Analytics.html`): range chips + custom date range; one large multi-series chart (DO, temp, turbidity, TDS, pH; each series toggleable, each normalised to its own range); correlation of each sensor with DO (Pearson r computed from the selected period); min/avg/max table; full readings table with CSV / Excel export.
6. **Aerator** (`Aerator.html`): real relay state with a large power control (manual mode only), auto/manual, steppers for start_below, stop_at and aerator power (kW); hours-per-day bar chart for the week; full on/off log (time, event, reason, DO, duration) with export.
7. **Weekly report** (`Report.html`, print-ready, Saturday → Friday): week picker; 4 KPIs (aerator kWh, water m³, run hours, alerts); electricity pie (kWh per day = run hours × kW) and water pie (m³ per day) side by side; daily details table with totals; manual water entry form (date, m³, source: manual / YF-S201 flow sensor) writing to `water/`; 5 donuts (temp, pH, TDS, turbidity, DO: % of time normal / above / below + weekly average); plain-language weekly summary; "طباعة التقرير / PDF" (print stylesheet) and "تصدير CSV".
8. **Alerts & Settings** (`Alerts.html`, two tabs): alerts table with search, sensor filter, severity filter, date filter, new/read status; browser notifications (Web Push via FCM) + in-page toast; settings: ESP32 devices table + link new device, normal range per sensor + DO danger level, aerator power kW, notification switches (browser, DO sound, weekly report email), save.
