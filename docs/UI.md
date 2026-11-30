# Helio — UI / UX spec (Flutter, one codebase → web + Android)

App name: **Helio**. Look: **Light & airy** (Apple‑ish), dark theme shipped as optional.
Icons: `phosphor_flutter`. Fonts: **Inter** (UI) + **Space Grotesk** (metrics, tabular).

## Design tokens (light theme)
| Role | Token | Hex |
|---|---|---|
| Page / card bg | `bg` / `surface` | `#FBFBFD` / `#FFFFFF` |
| Muted surface (chips, zebra) | `surfaceMuted` | `#F5F5F7` |
| Card hairline | `border` | `#ECECEF` |
| Text | `text` / `secondary` / `tertiary` | `#1C1C1E` / `#6E6E73` / `#A0A0A8` |
| **Identity accent (solar)** | `accent` | `#FF9F0A` → gradient `#FF7A00` |
| Positive / eco / online | `positive` | `#34C759` |
| Secondary series / info | `info` | `#0A84FF` |
| Stale / offline‑error | `warn` / `danger` | `#FFB020` / `#FF3B30` |
| Chart baseline / night shade | `grid` / `night` | `#E5E5EA` / `#FFF6E6` |

Dark theme (optional): same hues on `#0E1116` surfaces. Radius: card 20, chips/buttons full;
space 8‑pt; padding 20–24; elevation soft `0 8 24 rgba(0,0,0,.06)`; motion 220ms `easeOut`.
Type scale: Hero 48 · Section 22 · Card 16 · Body 15 · Caption 13.

## Navigation (responsive shell — `go_router`)
Desktop/web → left `NavigationRail`; phone → frosted bottom `NavBar`. Same routes both.
```
/login                 (guard: no JWT → here)
Shell (StatefulShellRoute, 4 tabs)
  /today   (tab0)      Today hero
  /insights(tab1)      Day | Month | Year | All  (SegmentedTab inside)
  /history(tab2)       chronological day list (sparkline per row)
  /settings(tab3)
pushed:  /day-detail?date=YYYY-MM-DD   /about      error: /404
```
"Helio ☀" wordmark top‑left. Auth: JWT bearer → web in memory/localStorage, Android in `flutter_secure_storage`.

## Screens
**Login** — airy centered white card on a soft amber radial bloom; password field; loading button; 401 → shake + inline error.

**Today** (showpiece)
- Top bar: wordmark + `LivePill` (● Live/Stale/Night/Offline) from `/status`; auto‑refresh ~20s + pull‑to‑refresh.
- **GaugeCard**: radial arc 0→`capacity_w`, amber gradient, `power_w` centered (animated counter) + "% of capacity"; amber bloom behind.
- **MetricHero**: `energy_today_kwh` big + green ▲/▼ vs `yesterday_kwh`.
- **AreaSeriesChart**: 24h `hourly` power, amber pastel gradient fill, glowing peak marker.
- Stat row: Peak (W @ time) · Uptime % · impact chips (🌱 ≈CO₂, ≈EV‑km).
- States: first‑load shimmer; empty → "Inverter asleep / no sunlight yet" illustration.

**Insights** — `SegmentedTimePicker` Day|Month|Year|All:
- Day: intraday power area curve, dawn/dusk shading, peak dot; header energy/peak/uptime; tap → `/day-detail`.
- Month: `BarSeriesChart` daily kWh (rounded tops, amber), **best‑day highlighted**, total+avg, `info`‑colored prev‑month ghost; tap bar → day.
- Year: 12 monthly bars + YoY delta chip.
- All: lifetime totals, yearly bars, **streak** + best‑day cards, impact summary (≈ disclaimer).

**History** — day rows (`date · kWh · inline sparkline · online dot`), infinite scroll, range filter chips, tap → `/day-detail`.

**Settings** — server URL + connection test, logout, theme (System/Light/Dark), refresh interval, grid CO₂ factor, Helio about/version, export CSV.

## Components
`LivePill · GaugeCard · MetricHero · StatTile · AreaSeriesChart · BarSeriesChart · DateStrip · SegmentedTimePicker · ShimmerCard · EmptyState · AppShell · SectionTitle`.

## Charts (fl_chart)
Curved lines, `LinearGradient` area (accent @12%→transparent), no vertical grid, faint baselines,
white rounded tooltips w/ shadow, animated draw‑in, glowing peak marker; bars top‑radius 8, selected deepens.

## Feel
Skeleton→data cross‑fade, `AnimatedSwitcher` on tab, press‑scale cards, pull‑to‑refresh,
mobile haptics on tab change. Accessible: contrast AA, dynamic type, semantic labels on charts.
