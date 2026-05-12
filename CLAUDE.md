# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Run the app
flutter run

# Build
flutter build apk
flutter build ios

# Code generation (run after modifying @JsonSerializable models)
flutter pub run build_runner build
flutter pub run build_runner watch   # watch mode

# Lint & analyze
flutter analyze

# Tests
flutter test
```

## Architecture

**SmartScreens Kids** — An educational Flutter app for children with parental controls via a paired parent app.

**State management:** Provider + ChangeNotifier. `AuthService` (in `lib/core/services/`) is the central state provider, initialized at startup in `main.dart` and consumed via `Consumer<AuthService>` in `app.dart`.

**Authentication flow:**
1. App starts → `AuthService` checks stored tokens
2. No token → `ChildPairingScreen` (6-digit OTP entry)
3. Successful pairing → tokens stored via `StorageService` → route to `HomePage` or `OnboardingPage`
4. Token refresh happens automatically before API calls (5-minute expiry threshold)

**Storage split:** Sensitive data (JWT tokens, device ID) goes through `flutter_secure_storage` via `StorageService`. Preferences (onboarding state, etc.) use `shared_preferences`.

**API layer:** Dio-based `DioClient` with interceptors for auth headers and logging. Endpoints defined in `api_endpoints.dart`. API base URL defaults to `http://192.168.1.18:3000` and is overridable via the `API_BASE_URL` environment variable.

**JSON models:** Use `@JsonSerializable` with `build_runner`. Run `flutter pub run build_runner build` after changing models in `lib/core/models/`.

## Key Features & Files

| Feature | Location |
|---|---|
| Auth logic | `lib/core/services/auth_service.dart` |
| API client | `lib/core/api/dio_client.dart` |
| Child pairing (OTP UI) | `lib/features/pairing/child_pairing_screen.dart` |
| Home screen (Rive mascot) | `lib/features/home/home_screen.dart` |
| Magic draw screen | `lib/features/draw/presentation/screens/magic_draw_screen.dart` |
| Story/reading screen | `lib/features/story/story_screen.dart` |
| Daily adventure hub | `lib/features/adventure_hub/daily_adventure_hub_screen.dart` |

## UI Conventions

- **Theme:** Material 3, purple gradient primary (`#6366F1` → `#8B5CF6`), defined in `lib/core/theme/app_theme.dart`
- **Fonts:** Nunito (headings), Inter (body) via Google Fonts
- **Animations:** Rive state machine (`assets/mascots.riv`) drives the home screen mascot; trigger names map to child interaction events
- **Touch targets:** Minimum 48px for child-friendly UX
- **Layouts:** Use `MediaQuery` for responsive sizing
