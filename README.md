# ClashBase
### *Discover, Save and Share Winning Bases*

**COMP3130 Mobile Application Development — Macquarie University, S1 2026**
**Author:** Hartley Bergan

---

## What is ClashBase?

Clash of Clans (CoC) is one of the most popular mobile strategy games in the world. Players build and defend a village while attacking others to earn resources. A well-designed base layout is critical — the difference between a successful defence and a total loss often comes down to how cleverly a player has arranged their buildings.

ClashBase is a community-driven platform that lets Clash of Clans players browse, submit, rate, and save base layouts. CoC natively supports sharing base layouts via a link, and ClashBase builds on this feature to create a dedicated sharing platform. Players can find bases that match their current Town Hall level and game mode, copy a layout directly into their game with one tap, and build a personal collection of layouts they want to return to.

Base strategy in CoC is not one-size-fits-all. Different game modes demand entirely different approaches. In **Clan War** — a tournament where groups of players (clans) face off — opponents can scout your base in advance, requiring a design built to confuse and misdirect attackers. In **ranked battles**, there is no scouting phase, so the base must defend blind instead. ClashBase's filtering system (by Town Hall level, village type, and base type) lets players find layouts built specifically for their situation. Bases also include a **Clan Castle** field — a critical defensive building where players can station troops — something most competing platforms omit entirely.

---

## Features

- **Browse** — Real-time feed of community bases, filterable by Town Hall level, village type (Home Village / Builder Base), and base type (War / Trophy / Farming). Sort by newest, most upvoted, or most saved.
- **Submit a Base** — Upload a screenshot from your camera roll, paste your CoC share link, add a title, description, tags, and specify your Clan Castle troops. The share link is validated and the Town Hall level is detected automatically.
- **Base Detail View** — Full-screen image, all base metadata, one-tap copy of the share link to clipboard, upvote and save actions.
- **Edit & Delete** — Authors can edit any field of their submitted base or delete it entirely. A confirmation dialog prevents accidental deletion. Changes reflect immediately across all screens.
- **Saved Bases** — A personal collection of bases you have saved. Swipe left on any entry to unsave. Pull to refresh.
- **User Profiles** — Your own profile shows your submitted bases, total upvotes received, and base count, computed live from your submissions. Public profiles are accessible by tapping an author's name on any base — useful for following builders whose work you trust.
- **Authentication** — Email and password sign up, sign in, and sign out via Firebase Authentication. Handles edge cases including duplicate accounts, weak passwords, and network errors with clear user feedback.

---

## Users

### Who is ClashBase for?

**The Competitive Clan War Player**
Experienced players (typically Town Hall 12+) who play Clan War regularly and need reliable, tested War bases. They browse by TH level and base type, check upvote counts as a quality signal, and copy layouts directly into their game. They value the Clan Castle field — no other base site surfaces this information consistently.

**The Base Builder**
Players who enjoy designing and sharing layouts. They want profile visibility so their work is attributed to them, and they track upvotes to understand which of their designs perform best. ClashBase gives them a portfolio they can point others to.

**The Base Manager**
Clash of Clans limits how many base layouts you can save in-game. Players who have run out of save slots use ClashBase as an external manager — saving layouts they want to return to without losing them when they switch designs.

### Why ClashBase over alternatives?

Most competing platforms (Reddit threads, YouTube videos, third-party websites) are not purpose-built for base sharing. They lack:
- In-app copy link — users must manually navigate to a separate site
- Clan Castle information alongside the base
- Personalised filtering by TH level and game mode
- A save system for building a personal collection
- User profiles that attribute bases to builders and build credibility over time

---

## Technical Details

### Test Account
| Field | Value |
|-------|-------|
| Email | `testuser@clashbase.app` |
| Password | `TestUser123` |

*This account has pre-seeded base submissions across multiple Town Hall levels so the browse feed and profile are populated for evaluation.*

### Project Structure

```
clash_app/
├── lib/
│   ├── models/              # Data classes — AppUser, Base, BaseType, VillageType
│   ├── services/            # External integrations — AuthService (Firebase Auth),
│   │                        #   BaseService (Firestore), StorageService (Cloudinary)
│   ├── state/               # ChangeNotifier providers — AuthState, BaseState
│   ├── screens/             # One subfolder per screen — auth, browse, submit,
│   │                        #   base_detail, saved, profile
│   ├── widgets/             # Shared UI — BaseCard, BaseActionButtons, ThBadge, etc.
│   ├── utils/               # Constants, form validators
│   ├── router.dart          # GoRouter config — all named routes and route guards
│   ├── main.dart            # App entry point — Firebase init, Provider setup,
│   │                        #   auth stream listener
│   └── firebase_options.dart  # Auto-generated Firebase configuration (FlutterFire CLI)
├── test/
│   ├── models/              # Unit tests for model serialisation / deserialisation
│   ├── state/               # Unit tests for AuthState and BaseState logic
│   ├── utils/               # Unit tests for form validators
│   └── widgets/             # Widget tests for all major screens
```

### State Management
Provider (`ChangeNotifier`). `AuthState` manages authentication and the current user. `BaseState` manages base data, filtering, sorting, upvote/save interactions, and CRUD operations. Both are provided at the app root via `MultiProvider`.

### Navigation
GoRouter with a `ShellRoute` for the persistent bottom navigation bar (Browse, Submit, Saved, Profile). Deep-link routes for base detail (`/base/:id`), edit (`/base/:id/edit`), and public profiles (`/user/:uid`) sit outside the shell.

### Database
Firebase Firestore. The browse feed uses a real-time stream (`basesStream()`) so new bases appear without a manual refresh. Base detail, profile, and saved screens use one-off fetches. Upvote and save counts use optimistic updates — the UI responds immediately and reverts silently on failure.

### Authentication
Firebase Authentication (email/password). Auth state changes are observed via a stream in `main.dart` to load the user profile and interaction sets (upvoted/saved base IDs) on sign-in, and clear them on sign-out.

### Device Service
`image_picker` — camera roll access for uploading a base screenshot when submitting. The image area in the submit screen opens the photo picker. Permissions are requested at the point of use with a graceful fallback if denied.

### Tested On
- **Android** — andriod studio, API level 37, Pixel 10 Andriod 17.0 ("CinnamonBun") | arm64
- **iOS** — simulator (X Code), iOS 26.2, iPhone 13

No known device incompatibilities.

---

## Marker Notes

### Running Tests
```bash
cd clash_app
flutter test
```
All tests pass. No additional setup required.

### CRUD Operations
| Operation | Where to find it |
|-----------|-----------------|
| **Create** | Submit screen (bottom nav → Submit tab) — fill in fields, pick an image, paste a CoC share link |
| **Read** | Browse screen (home feed, filters), Base Detail screen, Profile screen |
| **Update** | Base Detail screen → tap ⋮ (author only) → Edit — all fields editable, image replaceable |
| **Delete** | Base Detail screen → tap ⋮ (author only) → Delete — confirmation dialog required |

*Upvoting and saving are also persisted to Firestore and count as additional update operations.*

### Device Service
Open the Submit screen → tap the image placeholder at the top → photo picker opens from camera roll. Permission is requested at this point.

### Test Coverage
- **Widget tests** — `base_card_test`, `base_detail_screen_test`, `submit_base_screen_test`, `profile_screen_test` — cover render, interaction (taps, navigation, author-only controls), and edge cases (empty states, error states, loading states).
- **Unit tests** — `auth_state_test`, `base_state_test`, `app_user_test`, `base_test`, `base_type_test`, `validators_test` — cover state logic, model serialisation/deserialisation, and input validation.

---

## Future Direction

ClashBase is built with growth in mind. Features planned for future versions:

**Community & Social**
- Comments and discussion threads on individual bases
- Notifications when your base receives an upvote
- Base performance analytics - allow users to track and set a base they are using, and the app will track their performance against attackers (requires API key)
- Verified builder badges for consistently high-rated contributors

**Clan Features**
- Private clan base vaults — share bases only within your clan
- War performance tracking tied to base usage

**Base Management**
- View history of bases you have previously saved or visited, protecting against accidental deletion
- Recover access to a saved base even if the author deletes the original listing

**Monetisation**
- A private marketplace where skilled builders can sell exclusive, unlisted layouts to individual buyers

**Beyond Bases**
Clash of Clans has many more systems to support. Future expansions could include upgrade trackers, ore and resource planners, and clan notice boards to help players find and join communities — making ClashBase a broader companion app for the game. Of course with such significant changes a name change would be in order.
