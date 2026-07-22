# TowerGuard

**Privacy-first, completely free and open-source iOS cell tower locator app.**

Find nearby cell towers, view detailed info (carrier, technology, CID, LAC, signal metrics), optimize reception, and more — all without subscriptions, ads, or tracking.

Companion to [PrivacyGuard](https://github.com/ar-fullsend/PrivacyGuard).

## Features (Planned)
- Interactive MapKit view of nearby towers
- Current serving cell + neighbor info via Core Telephony
- OpenCellID integration for global tower database
- Filters by carrier, network type (5G/4G/LTE/etc.)
- Distance, bearing, compass for antenna pointing
- Basic signal strength and speed test
- Offline caching and export
- Privacy-focused: local processing, no analytics

## Project Status
✅ Initial implementation in place:
- SwiftUI app shell with Map / Towers / Settings tabs
- `CellTower`, `TowerFilter`, `ServingCellInfo` models
- `LocationService` (Core Location + heading), `CoreTelephonyService` (radio tech), `OpenCellIDService` (area queries), `TowerStore` (filtering + offline JSON cache + export)
- MapKit view with per-technology colored markers, filter sheet, tower detail with distance/bearing and a live compass pointer
- Unit tests for geo math, OpenCellID decoding, and filters
- XcodeGen `project.yml` — run `xcodegen generate` to produce the Xcode project

Note: raw CID/LAC/signal metrics for the *serving* cell aren't exposed by public iOS APIs. TowerGuard works around this two ways:
- **Automatic estimate** — `ServingCellEstimator` ranks nearby towers by radio technology, home carrier (MCC-MNC set in Settings), distance vs estimated cell range, and sample count, and shows a "likely serving cell" with a confidence level.
- **Exact identification** — a guided Field Test flow (dial `*3001#12345#*`) lets you enter the MCC/MNC/TAC/Cell ID you see there; TowerGuard resolves the exact tower from cache or OpenCellID's `cell/get` and pins it as your serving cell.

## Architecture
- SwiftUI + MapKit (target iOS 17+)
- Feature-based or MVVM structure
- Dedicated services for Core Telephony and location queries
- Models for CellTower, SignalInfo, etc.

## Getting Started
1. Clone: `git clone https://github.com/ar-fullsend/TowerGuard.git`
2. Open/create Xcode project (SwiftUI App template recommended)
3. Add "Cellular Network" capability / Core Telephony framework
4. Request location and telephony usage descriptions in Info.plist
5. Build iteratively

## Scaffolded Directory Structure
```
TowerGuard/
├── Sources/
│   ├── App/                 # App entry point, main view
│   ├── Features/
│   │   ├── Map/             # Map view, tower pins, filters
│   │   ├── TowerList/       # List of nearby towers + details
│   │   └── Settings/        # Preferences, data sources
│   ├── Models/              # CellTower, Carrier, SignalStrength models
│   ├── Services/            # CoreTelephonyService, OpenCellIDService, LocationService
│   └── Utilities/           # Helpers, extensions, constants
├── Resources/               # Assets, colors, strings
├── Tests/                   # Unit/UI tests
└── docs/                    # Architecture docs, roadmaps, whitepapers
```

## Roadmap & Next Steps
- Create GitHub issues for core features
- Implement basic Core Telephony current cell info
- Integrate OpenCellID API or local DB
- Build MapKit view
- Add filters and details sheet

See [issues](https://github.com/ar-fullsend/TowerGuard/issues) for detailed tasks.

## Contributing
PRs welcome! Keep it privacy-focused and subscription-free.

## License
MIT (or similar — TBD)

Built with ❤️ for transparency and user control.