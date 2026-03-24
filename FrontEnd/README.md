# FrontEnd

Flutter client for the nutrition planner, meal suggestion, weekly schedule, grocery list, family budget, and profile flows.

## Features

- Login/register with refresh-token based session flow
- Guided setup and guarded navigation with `go_router`
- Meal suggestion, schedule, meal history, and food detail flows
- Family budget planning and saved family plans
- Weekly grocery list built from structured ingredients
- Meal management and ingredient management screens
- Admin CMS with guarded management routes
- Dashboard insights, favorites, and meal feedback
- Local meal, workout, and hydration reminders
- Widget tests + integration tests + CI

## Requirements

- Flutter stable
- Android emulator, Windows desktop, or Chrome for development
- Backend API running locally or on a reachable server

## Setup

Install dependencies:

```bash
flutter pub get
```

Run on Android emulator:

```bash
flutter run
```

Run with a custom backend base URL:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

For a physical device or another machine, replace the URL with your backend IP.

## Quality Commands

```bash
flutter analyze
flutter test
flutter test integration_test -d windows
```

## Build Outputs

Android debug APK:

```bash
flutter build apk --debug
```

Web release bundle:

```bash
flutter build web --release
```

## CI / Release Pipeline

GitHub Actions workflows:

- `.github/workflows/frontend-checks.yml` -> analyze + widget tests + integration tests
- `.github/workflows/release-builds.yml` -> APK/web build artifacts for release readiness

## Project Flow

- Auth -> login/register
- Setup -> complete profile if required
- Home tabs -> fitness, meal suggestion, schedule, family budget, profile
- Management -> meals and ingredients
- Grocery -> weekly shopping list from meal history
- Admin -> guarded CMS route for meals, ingredients, and operational shortcuts

## Notes

- The app expects the backend to expose the documented API routes.
- Session refresh is handled automatically by the client when protected requests receive `401`.
- Shopping list completion state is cached locally per user.
- For local full-stack development with Docker, use `docker compose up --build` from the repository root.
- Admin UI is only visible when the logged-in account has role `admin`.
