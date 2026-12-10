# ZERNEWS design system

ZERNEWS shows readers Indonesian and international reporting through one
search-first experience. This document describes the visual direction for the
redesign. The code must match it: tokens live in `lib/theme/`, and widgets
read them from `Theme.of(context)` and the `ZerTokens` extension. Never
hardcode a color, size or radius that has a token.

## 1. Direction: "Editorial iOS"

- **Content first.** Headlines, photos and publisher names carry the page.
  The chrome is quiet: neutral surfaces, one accent, thin hairlines.
- **iOS feel on every platform.** Large titles, grouped backgrounds, sheet
  presentations, Cupertino transitions and icons (`CupertinoIcons`), and a
  floating tab bar.
- **Liquid Glass only where content passes underneath.** This means the
  floating tab bar, the top bar once content has scrolled, the search field
  header, the filter bar, and toolbars over images. Glass is never used on
  article cards or full-page backgrounds.
- **Trust signals are part of the design.** Every article shows its real
  publisher and time. The freshness state (Live / Cache / Saved / RSS
  fallback) is always visible next to a list. Nothing is invented to fill
  space: no fake stats, stock photos or placeholder headlines.

These are not used: purple or blue page gradients, heavy shadows, emoji
icons, a stack of identical big cards, or motion on every section.

## 2. Color tokens

| Token | Light | Dark | Use |
|---|---|---|---|
| `background` | `#F2F2F7` | `#000000` | Page (iOS grouped background) |
| `surface` | `#FFFFFF` | `#1C1C1E` | Cards, rows, sheets |
| `surfaceElevated` | `#FFFFFF` | `#2C2C2E` | Sheet over sheet, pressed rows |
| `fill` | `#7676801F` | `#7676803D` | Search field, idle pills, skeletons |
| `separator` | `#3C3C4349` | `#54545899` | Hairlines (0.5 px) |
| `label` | `#0B0B0F` | `#F5F5F7` | Primary text |
| `secondaryLabel` | `#6E6E73` | `#A1A1A6` | Meta text, excerpts |
| `tertiaryLabel` | `#AEAEB2` | `#636366` | Placeholders, disabled |
| `accent` | `#D7263D` | `#FF4D5E` | Brand color for text and icons: kickers, links, selected tab |
| `accentFill` | `#D7263D` | `#D7263D` | Accent as a fill behind white text (buttons, UTAMA capsule, active filter). White on it is 4.96:1; on the dark `accent` it would be 3.2:1 |
| `onAccent` | `#FFFFFF` | `#FFFFFF` | Text on accent |
| `success` | `#146A2A` | `#30D158` | "Live" badge (light value darkened to 4.9:1 on the badge tint) |
| `warning` | `#B25000` | `#FF9F0A` | "Saved" and "RSS fallback" badges, notices |
| `danger` | `#D70015` | `#FF453A` | Errors |
| `glassTint` | `#FFFFFFB8` | `#1C1C1EB8` | Glass fill over the blur |
| `glassStroke` | `#FFFFFF99` | `#FFFFFF26` | Glass 0.5 px edge highlight |
| `barTint` | `#F9F9F9F5` | `#1C1C1EF5` | Denser glass fill for the floating tab bar (legible over photos) |
| `sheetBackground` | `#F2F2F7` | `#1C1C1E` | Modal sheet body (one tone above the page in dark) |
| `sheetGroup` | `#FFFFFF` | `#2C2C2E` | Grouped rows inside sheets |
| `frameBackdrop` | `#E5E5EA` | `#0A0A0B` | Around the app column on wide windows |

The accent is a single crimson. It is the brand "breaking news" color and
the only saturated color on the page. Category colors are not used: a
category is shown by its label and icon only.

Contrast: `label` and `secondaryLabel` on `surface` and `background` meet
WCAG AA (4.5:1) in both themes. Text drawn over a photo always sits on a
bottom scrim of black from 0% to 70%.

## 3. Typography

The scale follows the iOS text styles. It uses the platform font: SF on
iOS and macOS, Roboto elsewhere. The weights and tracking below keep it
consistent across platforms.

| Style | Size / line height | Weight | Tracking | Use |
|---|---|---|---|---|
| `largeTitle` | 34 / 41 | 700 | -0.4 | Tab page titles |
| `title1` | 28 / 34 | 700 | -0.3 | Detail and hero headline |
| `title2` | 22 / 28 | 700 | -0.2 | Sheet titles |
| `title3` | 20 / 25 | 600 | -0.2 | Section headers |
| `headline` | 17 / 22 | 600 | -0.2 | Row headline |
| `body` | 17 / 24 | 400 | -0.2 | Excerpts on detail |
| `callout` | 16 / 21 | 400 | -0.1 | Buttons, sheet rows |
| `subhead` | 15 / 20 | 400 | -0.1 | Row excerpt |
| `footnote` | 13 / 18 | 500 | 0 | Publisher, meta, badges |
| `caption` | 12 / 16 | 500 | 0 | Copyright, helper text |
| `kicker` | 12 / 16 | 700 | 0.6 | Publisher above a headline, uppercase |

Publisher names above headlines use `kicker` (uppercase, `secondaryLabel`;
white on the hero photo) and `label` on detail. The accent is not repeated
on every row: it is spent on the hero's "UTAMA" capsule, the selected tab,
and primary buttons. The app must keep working with text scaling up to 1.3×.
Long headlines are capped at 3 lines in rows and in the hero (2 in the hero
above 1.15× text scale).

## 4. Spacing, radius, elevation

- On windows wider than 600 px (desktop, web) the whole app, including sheets and toasts, is a centered 600 px column (`AppFrame`), with `frameBackdrop` on each side and a hairline edge.
- Spacing is a 4-point grid: `xs 4`, `sm 8`, `md 12`, `lg 16`, `xl 20`,
  `xxl 24`, `xxxl 32`. The page horizontal inset is 20. The gap between
  sections is 28.
- Radius: `image 14`, `card 20`, `sheet 28`, `field 14`, `pill 999`,
  `tabBar 28`.
- Elevation:
  - Light theme: cards use shadow `0 6 24` at 6% black. Nothing else casts
    a shadow, except the floating tab bar (`0 10 30` at 12%).
  - Dark theme: no shadows. Surfaces separate by tone only.
- Hairlines are 0.5 logical px, in `separator`.

## 5. Glass recipe (`GlassSurface` widget)

```
ClipRRect(radius)
  BackdropFilter(blur sigma 24)
    DecoratedBox(
      color: glassTint,
      border: 0.5 px glassStroke,
      gradient overlay: top 8% white to transparent (specular sheen),
    )
```

- Glass is used only for: the floating tab bar, the collapsing top bar, the
  search header, the filter bar, the detail toolbar, and the filter sheet
  grabber area.
- When `MediaQuery.highContrast` or reduce transparency is on, replace the
  blur with solid `surface`.

## 6. Navigation and screens

The root is a shell with a floating glass tab bar. It is a capsule 20 px
above the bottom safe area and 20 px from each side. It has four tabs, each
with an icon and a label: **Beranda**, **Cari**, **Nusantara**,
**Disimpan**. Tabs keep their state, using `IndexedStack`. The old Trending
and Latest pages become sections of Beranda.

| Screen | Structure |
|---|---|
| Splash | Wordmark on `background`. Shown for at most the time needed to init storage; no fake delay. |
| Onboarding | 3 pages with real value statements, honest about coverage (see §9). Uses `CupertinoIcons` in an accent circle, a progress capsule, and Lanjut / Mulai buttons plus Lewati. |
| Beranda | Large title (date line above it) → search pill (opens Cari) → category pills (they filter everything below) → freshness line → hero story → "Terkini" rows → "Jelajah Nusantara" section tiles → more rows with infinite scroll. Pull to refresh. |
| Cari | Glass search header with a large field and a filter button → active scope chips and "Hapus filter" → states (§7) → results with pagination. |
| Nusantara | Large title → scrolling section pills (Indonesia, Nusantara, ASEAN, Dunia, Internasional; five do not fit a segmented control at phone width) → freshness line → rows. Each tab loads only when first opened. |
| Disimpan | Large title → saved rows (swipe to remove, no confirmation alert) → toast "Dihapus dari Disimpan" with "Urungkan" → empty state with a way back to Beranda. "Hapus semua" asks once in an action sheet and can also be undone. |
| Detail | Full-bleed image with scrim (or no image block when there is none) → glass toolbar (back, save, share; white status bar over the photo) → photo melts into the page background → publisher kicker in `accent` → relative time plus exact moment ("5 mnt lalu · 10 Des 2026, 12.08") → headline (`title1`) → excerpt labeled "Ringkasan dari penerbit" → author and copyright → primary button "Baca selengkapnya di <publisher>" that opens the original URL. |
| Filter sheet | A sheet with radius 28 and a grabber, grouped iOS-style sections: Lokasi, Bahasa, Kategori, Tanggal, Urutkan, Sumber. Each option row has a check mark. Unavailable options are dimmed and say why. Sticky "Terapkan" button. |

Settings (theme: Sistem / Terang / Gelap, and the search history toggle) are
reached from the avatar button on Beranda, as a sheet.

## 7. Components

- **HeroCard** (the signature element): 4:3 image, radius `card`, bottom
  scrim to 85% black. Shows a crimson "UTAMA" capsule (fixed `#D7263D` in
  both themes, white text 4.96:1), the publisher kicker, a `title1` headline
  and the time over the image. Without an image it uses a `surface` card
  with the same text. The whole
  card is tappable.
- **ArticleRow** (the default list item): text column on the left with the
  publisher (`kicker`, uppercase, `secondaryLabel`), headline (`headline`, 3 lines), optional
  excerpt (`subhead`, 2 lines, in search results only) and meta (`footnote`:
  time · country · language; Indonesia, the default edition, is not named). On the right is an 84×84 thumbnail with radius
  `image`, shown only when an image exists. A trailing more button opens a
  context menu (Simpan, Bagikan, Buka sumber). Rows sit inside inset
  grouped sections with hairline separators.
- **SectionHeader**: `title3` plus an optional trailing "Lihat semua" text
  button.
- **FreshnessBadge**: a small pill with a dot.
  - Live: green "Live".
  - Cache: gray "Cache".
  - Saved: orange "Tersimpan · 5 mnt lalu".
  - RSS fallback: orange "RSS".
  - It sits next to "Diperbarui 2 mnt lalu". A tap shows the backend notice
    in a sheet.
- **Pill / Chip**: height 34, `fill` background, label in `callout`.
  - Selected: inverted `label` background with `background` text, weight
    600 (17.6:1 light, 19.3:1 dark). White on the dark accent would be only
    3.2:1, so the accent is not used for chips.
  - Disabled: 40% opacity.
- **SegmentedControl**: iOS style, `fill` track with a sliding `surface`
  thumb.
- **SearchField**: height 44 (52 in the Cari header), `fill` background,
  radius `field`, leading magnifier icon, trailing clear button.
- **States**: one `StateView` widget (icon in a 64 px circle, title,
  message, optional button) for empty, no results, offline, rate limited,
  quota exhausted and provider unavailable. The text names the next step.
- **Skeleton**: shimmer blocks that have the exact geometry of
  ArticleRow and HeroCard.
- **Toast**: a glass capsule above the tab bar, not a Material snackbar. It may carry one action ("Urungkan", accent text); a toast with an action stays 5 s instead of 3 s and takes taps.

## 8. Motion

- Durations: 150 ms for presses, 250 ms for state switches, 350 ms for sheets
  and page pushes. Curve `easeOutCubic`. Pages use Cupertino transitions.
- Pressed rows and cards scale to 0.98 with a 150 ms animation.
- New result rows fade and slide 8 px up. Only the first 6 are staggered,
  40 ms apart.
- If `MediaQuery.disableAnimations` is set, durations are 0.

## 9. Copy

- The UI language is Indonesian, in a plain and confident tone. Brand:
  **ZerNews**.
- Onboarding pages (they must stay truthful):
  1. "Kabar Indonesia dan dunia" / "Berita terbaru dari penerbit
     tepercaya, dalam satu tempat."
  2. "Cari lintas sumber" / "Saring menurut lokasi, bahasa, kategori, dan
     tanggal."
  3. "Selalu tahu sumbernya" / "Setiap berita menampilkan penerbit asli dan
     tautan ke artikel lengkapnya."
- Numbers: "5 mnt lalu", "2 jam lalu", "Kemarin", then "9 Des".
