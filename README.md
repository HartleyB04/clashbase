# Clash Base
### *Discover, Save and Share Winning Bases*

**COMP3130 Mobile Application Development — Macquarie University, S1 2026**
**Author:** Hartley Bergan

---

## What is Clash Base?

Clash of Clans (CoC) is one of the most popular mobile strategy games in the world. Players build and defend a village while attacking others to earn resources. A well-designed base layout is critical — the difference between a successful defence and a total loss often comes down to how cleverly a player has arranged their buildings.

Clash Base is a community-driven platform that lets Clash of Clans players browse, submit, rate, and save base layouts. CoC natively supports sharing base layouts via a link, and Clash Base builds on this feature to create a dedicated sharing platform. Players can find bases that match their current Town Hall level and game mode, copy a layout directly into their game with one tap, and build a personal collection of layouts they want to return to.

Base strategy in CoC is not one-size-fits-all. Different game modes demand entirely different approaches. In **Clan War** — a tournament where groups of players (clans) face off — opponents can scout your base in advance, requiring a design built to confuse and misdirect attackers. In **ranked battles**, there is no scouting phase, so the base must defend blind instead. Clash Base's filtering system (by Town Hall level, village type, and base type) lets players find layouts built specifically for their situation. Bases also include a **Clan Castle** field — a critical defensive building where players can station troops — something most competing platforms omit entirely.

---

## Features

### Browse Screen
- **Real-time feed** — Community bases stream live from Firestore, filterable by Town Hall / Builder Hall level, village type (Home Village / Builder Base), and base type (War / CWL / Ranked / Farming / Fun). Sort by newest, most upvoted, or most saved.
- **TH/BH Carousel** — Horizontal scrolling carousel of hall-level selectors with per-village scroll position memory; the selected level grows with a spring animation (`easeOutBack`). Switching between Home Village and Builder Base independently restores each carousel's last scroll position and selected hall.
- **Fluid village toggle** — A custom segmented control with a liquid sliding-pill animation (leading edge advances first, trailing edge follows) for switching between Home Village and Builder Base.
- **Page transition animations** — Tab switches use a fade transition; pushing to detail or edit screens uses a slide-from-right transition.
- **Styled base cards** — Border colour is derived from the Town Hall tier of each base. Badges display the correct label (`TH{n}` for Home Village, `BH{n}` for Builder Base). Cards show the base type, upvote count, save count, author name, and relative timestamp.
- **Multi-select type filter** — Collapsible chip row (animated height expand/collapse) lets players filter by multiple base types simultaneously. Selected chips are highlighted with a primary-colour border.

### Submit / Edit Screen
- **Link parsing** — Pasting a Clash of Clans share link automatically detects and pre-fills the Town Hall or Builder Hall level and village type. No manual selection needed.
- **Link validation** — The link is checked for authenticity (correct domain, format, and decodable payload) before submission is allowed. An error snackbar identifies the problem if the link is invalid.
- **Image picker** — Tapping the image area opens the device photo library directly. In edit mode, the existing base image is shown with a "tap to replace" affordance.
- **Inline validation feedback** — Attempting to submit with missing or invalid fields shows a floating snackbar ("All required fields must be filled in correctly.") in addition to per-field inline errors.
- **Discard changes confirmation** — A pop-up screen confirms before leaving a submit / edit base screen with unsaved changes.

### Base Detail Screen
- **Full metadata view** — Expandable header image, TH/BH badge, base type pill, village pill, description, tags, and Clan Castle troops (Home Village only).
- **Open in Clash** — A prominent orange button opens the share link directly in the device browser, which forwards into the game. No clipboard step required. On a simulator without the game, the browser page will load but the in-game redirect won't fire — this is expected behaviour.
- **Upvote & Save** — Optimistic updates respond instantly; counts revert silently if the network request fails.
- **Author attribution** — Tapping the author row navigates to their public profile.
- **Edit & Delete (authors only)** — A bottom-sheet menu (matching the app's modal style) gives authors access to edit all fields or delete the listing. Deletion requires confirmation. Changes reflect immediately across all screens.

### Saved Screen
- **Personal collection** — All bases you have saved, displayed in the same card format as the browse feed.
- **Swipe to unsave** — Swipe left on any card to remove it from your saved list.
- **Pull to refresh** — Pulls the latest saved state from Firestore.

### Profile Screen
- **Own profile** — Displays your display name, join date, submitted bases, and total upvotes received across all your bases (computed live). A "My Bases" section lists all your submissions.
- **Public profiles** — Accessible by tapping any author name on a base detail screen. Shows the same stats and base list for that user.
- **Sign-out confirmation** — Tapping the sign-out icon presents a confirmation dialog before signing out.

### Authentication
- Email and password sign-up, sign-in, and sign-out via Firebase Authentication. Handles duplicate accounts, weak passwords, wrong credentials, and network errors with descriptive feedback.
- **Email verification** — A verification email is sent on sign-up. New accounts are held at a dedicated screen until the email is confirmed. Includes a resend button with a 60-second cooldown and the option to sign out and use a different address.

---

## Users

### Who is Clash Base for?

**The Competitive Clan War Player**
Experienced players (typically Town Hall 12+) who play Clan War regularly and need reliable, tested War bases. They browse by TH level and base type, check upvote counts as a quality signal, and copy layouts directly into their game. They value the Clan Castle field — no other base site surfaces this information consistently.

**The Base Builder**
Players who enjoy designing and sharing layouts. They want profile visibility so their work is attributed to them, and they track upvotes to understand which of their designs perform best. Clash Base gives them a portfolio they can point others to.

**The Base Manager**
Clash of Clans limits how many base layouts you can save in-game. Players who have run out of save slots use Clash Base as an external manager — saving layouts they want to return to without losing them when they switch designs.

### Why Clash Base over alternatives?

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

### Submitting a Test Base

Use any of the links and the example photo below to submit a base end-to-end.

**Example photo** (save to device camera roll first):

![Example base screenshot](example_photo/exampleBase.jpg)

**Example share links** (paste into the link field — TH level and village type are detected automatically):

| Base | Link |
|------|------|
| TH18 Home Village | `https://link.clashofclans.com/en/?action=OpenLayout&id=TH18%3AHV%3AAAAAVwAAAAHd9BhmQsaC9K3BBlopySCq` |
| TH12 Home Village | `https://link.clashofclans.com/en/?action=OpenLayout&id=TH12%3AHV%3AAAAAMQAAAAJKXDhc_SrCDCzqWdG0651D` |
| BH9 Builder Base  | `https://link.clashofclans.com/en/?action=OpenLayout&id=TH9%3ABB2%3AAAAAMQAAAAJ1Vfo6ZSqND13IZwPWPr-T` |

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
- **Android** — SUPPORTED | tested with: andriod studio, API level 37, Pixel 10 Andriod 17.0 ("CinnamonBun") | arm64
- **iOS** — SUPPORTED | tested with: simulator (X Code), iOS 26.2, iPhone 13, iPhone 17 Pro, iPhone 17 Pro Max
- **chrome** - UNSUPPORTED | Cards aren't designed for large windows & No upload image support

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

Clash Base is built with growth in mind. Features planned for future versions:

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
Clash of Clans has many more systems to support. Future expansions could include upgrade trackers, ore and resource planners, and clan notice boards to help players find and join communities — making Clash Base a broader companion app for the game. Of course with such significant changes a name change would be in order.


---

## AI Acknowledgement

Claude (Anthropic, Sonnet 4.6) was used as a coding assistant throughout the development of this project. This included help writing and refactoring Flutter/Dart code, debugging, writing unit and widget tests, and discussing architectural decisions. All code was reviewed, understood, and integrated by the author.
