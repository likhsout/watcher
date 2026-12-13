# Changelog

All notable changes to the Watcher application are documented in this file.

## [4.4.2] - 2026-12-13

### Added
- **In-app updates**: Updates now download and install inside Watcher, with live progress and a cancel button; Android asks you to confirm. No more trip to the GitHub release page.
- **Verified installs**: Before installing, Watcher checks the download is the same app, a newer build, signed with the same key, and matches the SHA-256 checksum GitHub publishes.

### Improved
- **Formatted release notes**: The update dialogs lay out release notes with section labels, bullets, bold highlights, and `code` chips instead of raw Markdown.

---

## [4.4.1] - 2026-12-13

### Improved
- **Refined Expressive Look**: Every screen now uses white cards with soft depth on a tinted page, with consistent shapes, type, and motion drawn from shared design tokens.
- **Shared Empty & Error States**: Home, Discover, Release Calendar, and Person pages use one consistent empty/error layout.
- **Reminder Time Zones**: Reminders keep the right local time even when the device time zone cannot be read by name (offset-matching fallback before UTC).

### Changed
- New installs start with the `Plain` backdrop.

### Fixed
- Watcher asks for notification permission again at start-up when reminders are scheduled but the permission was turned off.
- Scheduled reminders are protected from being removed by release code shrinking (R8 keep rules).

---

## [4.4.0] - 2026-12-07

### Added
- **Material 3 Expressive Redesign**: Replaced glassmorphic overlays with tonal Material 3 surfaces, interactive press-scale and corner-radius morphing, and reduced-motion-safe subtle animations.
- **Selectable Gradient Backdrops**: Added `Plain`, `Mist`, `Sky Mist`, `Lavender`, and `Ocean Dusk` backdrops (with dark-mode variants) painted per-route to eliminate transition bleed.
- **Floating Pill Dock & Scalloped Badges**: Added `FloatingNavDock` with spring pill highlight and haptics, 8-lobe `ScallopBadge` icons, `SectionHeader` pills, and 3 Settings gradient shortcut tiles (`Release Calendar`, `Data & Backup`, `GitHub Info`).
- **Unified Personalize Sheet**: Accessible directly from the Home header palette button and `Settings → Appearance` with Theme Mode pills, Dynamic Color toggle, 13 circular accent palettes, and Backdrop previews.
- **Live Category Count Badges**: Home category filter chips now morph on selection and show live title counts with tabular numerals.

### Fixed
- Fixed Discover search screen rendering a black background when opened from the Discover search button.
- Eliminated double press-scale and scroll-recycle progress bar jitter on Home show cards.

---

## [4.3.4] - 2026-11-30

### Changed / Fixed
- **Updated Repository & Profile Links**: Pointed in-app update checker, raw GitHub fallback endpoints, and GitHub & Developer Info screen to `likhsout/watcher`.

---

## [4.3.3] - 2026-11-30

### Added
- **TMDB Search Fallback**: Home search now automatically falls back to TMDB when OMDb returns no results or fails (e.g., short queries or regional/upcoming titles).
- **In-Panel Manual Add Shortcut**: Search suggestions stay accessible with a one-tap `"Add '<query>' manually"` option that pre-fills the title in `AddEditShowScreen`.

### Fixed
- Guarded online search requests with a monotonic request ID to prevent stale responses from clearing the loading state prematurely.

---

## [4.3.2] - 2026-09-11

### Added
- **Accurate Direct APK Downloads**: Direct APK download button now includes exact build tag and asset URLs matching GitHub releases.

### Fixed
- Fixed 404 error during direct APK download caused by build number omission in generated download links.

---

## [4.3.1] - 2026-09-11

### Added
- **Optimized Startup Update Verification**: Enhanced live GitHub release detection and seamless update popup on the Home screen.
- **Improved Update Dialog Performance**: Faster rendering and fluid dismissal transitions.

### Changed / Improved
- Polished version comparison and fallback caching for instantaneous update alerts.

---

## [4.3.0] - 2026-09-11

### Added
- **Home Screen Auto Update Popup**: Automatic background GitHub update check on app startup with an interactive glassmorphic update popup directly on the Home Screen.
- **Direct Download & Release Details**: Version comparison (`Installed` ➔ `New Version`), APK file size badge, formatted release date, and instant APK download action.

### Changed / Improved
- **Non-Intrusive Background Checking**: Smooth, delayed startup check that fails silently if offline or up to date without impacting app launch speed or UI animations.

---

## [4.2.9] - 2026-09-11

### Added
- **In-App GitHub Update Checker**: Interactive modal with GitHub Releases integration, dual-tier fallback to bypass API rate limits, version comparison, and direct APK download.
- **Dedicated GitHub & Developer Info Screen**: Developer profile (@likhsout), live repository stats (stars, forks, open issues), quick links (releases, issues, changelog), and complete tech stack details.
- **Settings Integration**: Quick-action navigation pills in Watcher Info card for **Release Notes**, **Check Update**, and **GitHub Info**.

### Changed / Improved
- **Multi-Tier Update Architecture**: Robust update checking mechanism connecting to GitHub REST API with automatic fallback to raw GitHub version and changelog metadata.
- **Polished Glassmorphic UI**: High-fidelity frosted glass cards, pulsing radar animations during update checks, and responsive layout.

### Fixed
- **GitHub API Rate-Limit Handling**: Resolved 403 rate limit errors on unauthenticated network connections using smart raw repository fallback.

---

## [4.2.7] - 2026-09-03

### Added
- **Trailers & Official Videos**: Interactive YouTube videos and trailers carousel in Show Details with direct playback support.
- **Season & Episode Guide**: Comprehensive bottom sheet with episode still images, air dates, overviews, guest stars, and direct watch marking.
- **Release Calendar**: Track upcoming movie premieres and TV episode air dates for titles in your watchlist.
- **Advanced Statistics & Analytics**: Watch time analysis (total days/hours/minutes), genre breakdown charts, release year distribution, and movie vs series completion rates.
- **Custom Tags**: Categorize and filter library shows and movies with customized tags.
- **Movie & Episode Reminders**: Configurable notifications for upcoming movie releases and TV episode broadcasts.
- **Home Widget Support**: Widget integration for a quick glance at upcoming episodes.

### Changed / Improved
- Overhauled Show Details UI with expandable synopsis, cast & crew chips, and integrated media sections.
- Upgraded Notification Service with scheduled notification permissions and exact alarms on Android.
- Enhanced TMDB Service with episode detail and video fetching with smart caching.
- Optimized library provider with fast tag filtering, watch-time calculation, and calendar querying.
- Updated build automation and release artifact packaging in `build.bat`.

### Fixed
- Fixed notification scheduling issues on newer Android versions.
- Fixed episode progress state synchronization across detail views and stats.
- Fixed memory overhead during image caching of episode stills and backdrops.

---

## [4.1.6] - 2026-08-13

### Added
- Similar & Recommended titles in Details screen using TMDB recommendations.
- Quick library actions for recommended movies and series with status selection.
- Library status badges on recommended titles already saved in Watcher.
- Person Details for cast, directors, and writers with filmography and biographies.

### Changed / Improved
- Recommended titles open saved Details screen when in library.
- Added caching for recommendation and person metadata.
- Improved recommendation cards with rating, year, type, and library status.

---

## [4.0.0] - 2026-08-12

### Added
- TMDB-powered search inside Discover Details.
- Support for searching upcoming and unreleased movies and series directly by name.
- Multi-device Google Drive Auto Sync with deletion tracking tombstones.
- Broader Discover industry and genre coverage.
