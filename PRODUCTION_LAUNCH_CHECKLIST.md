# Production Launch Checklist

Status legend:
- `READY`: verified in repo or by local build/test
- `PENDING`: needs real production credentials, infrastructure, or store setup
- `BLOCKER`: still missing required implementation

## 1. Code Health

| Item | Status | Verification |
| --- | --- | --- |
| Flutter static analysis | `READY` | `flutter analyze` returns no issues |
| Flutter automated tests | `READY` | `flutter test` passes |
| Backend automated tests | `READY` | `pytest` passes |
| Web production build | `READY` | `flutter build web` completed successfully |
| Android release build compilation | `READY` | `flutter build apk --release` produced `build/app/outputs/flutter-apk/app-release.apk` |

## 2. Mobile Release Packaging

| Item | Status | Verification / Action |
| --- | --- | --- |
| Android release signing pipeline scaffold | `READY` | `android/app/build.gradle.kts` supports `key.properties` |
| Android package id / namespace finalized | `READY` | Current package is `com.offerbooking.app` |
| Cleartext traffic disabled in release builds | `READY` | Release manifest placeholder sets `usesCleartextTraffic=false` |
| Real release keystore present | `PENDING` | Add `android/key.properties` and your real keystore file |

## 3. Backend Runtime Safety

| Item | Status | Verification / Action |
| --- | --- | --- |
| Production config validation | `READY` | Backend rejects placeholder `SECRET_KEY` and wildcard hosts in production |
| Production DB fail-fast | `READY` | Backend aborts startup on DB failure when `APP_ENV=production` |
| JSON-style env list parsing | `READY` | `ALLOWED_ORIGINS` and `ALLOWED_HOSTS` parsing hardened |
| Real production `.env` values | `PENDING` | Replace local/dev values in `backend/.env.production.example` with real infrastructure secrets |

## 4. API / Network

| Item | Status | Verification / Action |
| --- | --- | --- |
| App API override support | `READY` | `API_BASE_URL` dart define is supported |
| Production HTTPS API URL configured | `PENDING` | Build release with `--dart-define=API_BASE_URL=https://api.your-domain.com/api/v1` |
| Backend CORS production origins configured | `PENDING` | Set real production origins in backend env |
| Backend host allowlist restricted | `PENDING` | Set concrete production hosts instead of wildcards |

## 5. Payments

| Item | Status | Verification / Action |
| --- | --- | --- |
| Booking payment flow wiring | `READY` | App and backend order, verify, and payment update flow are connected |
| Razorpay order creation integration | `READY` | Backend creates live Razorpay orders when keys are configured |
| Payment signature verification | `READY` | Backend verifies checkout signatures before marking paid |
| Razorpay webhook endpoint and signature validation | `READY` | Backend now accepts signed Razorpay webhooks and reconciles payment status |
| Live Razorpay credentials and webhook secret | `PENDING` | Fill `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, and `RAZORPAY_WEBHOOK_SECRET` |
| Web live checkout UX | `BLOCKER` | Current live checkout implementation is mobile-only; web uses unsupported fallback |

## 6. Notifications / Firebase

| Item | Status | Verification / Action |
| --- | --- | --- |
| In-app notification center | `READY` | Fetch/read/delete/settings flows are implemented and tested |
| Push token sync logic | `READY` | App initializes messaging and syncs tokens when Firebase is configured |
| Google Services Gradle plugin wiring | `READY` | Android applies Google Services plugin automatically when config file exists |
| Firebase runtime config support | `READY` | Web/runtime Firebase values can be injected through dart defines |
| Firebase Android config files | `PENDING` | Add real `android/app/google-services.json` from Firebase console |
| Real device push notification validation | `PENDING` | Validate token generation and push delivery on physical device |

## 7. Observability / Operations

| Item | Status | Verification / Action |
| --- | --- | --- |
| Health endpoint | `READY` | Backend exposes `/health` |
| Crash reporting scaffold | `READY` | Flutter and FastAPI can initialize Sentry when DSN is provided |
| Real Sentry DSN and dashboard wiring | `PENDING` | Fill `SENTRY_DSN` values in app and backend release envs |
| Structured production logging | `PENDING` | Repo still uses basic prints in some backend paths |
| Backup / restore / DB ops plan | `PENDING` | Add actual ops runbook for production environment |

## 8. Platform Scope

| Item | Status | Verification / Action |
| --- | --- | --- |
| Android app target | `READY` | Android project exists and release build passes |
| Web target | `READY` | Web build passes |
| iOS target | `PENDING` | No `ios/` project exists today; add only if iOS release is required |

## Final Go/No-Go

Current decision: `NOT YET GO` for a real public launch, but repo-side implementation blockers are mostly closed.

Remaining launch blockers are now mostly environment and rollout items:
1. Add real Android signing key.
2. Add live Razorpay credentials and publish the webhook URL.
3. Decide whether web users need live checkout; if yes, implement web payment UX.
4. Add Firebase project files and validate push on a real device.
5. Add real Sentry DSNs and production infrastructure values.

Rerun before release:

```bash
flutter analyze
flutter test
flutter build apk --release --dart-define=API_BASE_URL=https://api.your-domain.com/api/v1
flutter build web --dart-define=API_BASE_URL=https://api.your-domain.com/api/v1
cd backend && pytest
```
