# Login Screen Design

**Status:** Initial SwiftUI implementation committed; local build and physical-device acceptance pending  
**Confirmed on:** 2026-12-04  
**Scope:** iOS native login screen (SwiftUI)

## 1. Purpose

Define the first version of the Daily Weekly Planner iOS login experience. This document records the confirmed UI and interaction requirements separately from the authentication implementation.

The original Web project, `daily_weekly_planner`, is the product reference. The iOS client uses a single unified login screen rather than reproducing the Web entry-mode chooser.

## Current development mode — 2026-12-04

**Current default: local development login bypass.** The login screen remains in place, but pressing Sign In enters the Planner without checking the username or password and without contacting Supabase. Empty fields are also accepted in this temporary mode. This is intentional so local UI and Planner feature development can continue before cloud services are configured.

The integration boundary is retained:
- `PlannerAuthenticating` is the interface used by `LoginViewModel`.
- `DevelopmentAuthenticationService` is the current default and accepts all input without network access.
- `PlannerAuthenticationService` remains implemented for the existing `planner_login` RPC, but is not the active default.
- When cloud authentication is ready, switch the injected implementation to `PlannerAuthenticationService`, then configure and verify the Supabase URL/key and backend contract.

This bypass is for development only. It does not authenticate a real user, establish a server session, prove identity, or provide production data authorization. Do not release this bypass as a production authentication mechanism. Cloud database access and data synchronization are deferred; no Supabase configuration is required for the current local development flow.

## 2. Confirmed decisions

| Item | Confirmed decision |
|---|---|
| Entry method | One unified login screen |
| Login fields | `username` and `password` |
| Supported UI languages | Simplified Chinese, Japanese, English |
| Language preference | Remember the user's last selected language across app launches |
| First-version login methods | Username and password form only |
| Personal/admin entry chooser | Not included in the iOS login screen |

These are confirmed design decisions, not evidence that authentication has already been implemented.

## 3. Screen structure

The screen is a clean, native SwiftUI layout. The login form is the primary focus; avoid unnecessary decoration and secondary actions.

1. **App identity**
   - App icon or simple brand mark.
   - Product name: 慢慢计划.
   - Optional English subtitle: Daily Weekly Planner.
2. **Welcome area**
   - Localized welcome title.
   - Short explanation that signing in opens the user's personal planning workspace.
3. **Username field**
   - Plain-text input.
   - No hard-coded or prefilled account.
   - Appropriate username-oriented keyboard configuration.
4. **Password field**
   - Secure input by default.
   - A show/hide control.
5. **Primary action**
   - Localized Sign In button.
   - Loading feedback while authentication is in progress.
6. **Language selector**
   - Chinese / 日本語 / English.
   - Available on the login screen so the user can change language before signing in.
7. **Footer**
   - Optional app name or version information; exact presentation can be decided during implementation.

## 4. Localization

All user-visible login-screen text must be localized. Avoid embedding language-specific strings directly in view logic.

| Meaning | 简体中文 | 日本語 | English |
|---|---|---|---|
| Welcome | 欢迎回来 | おかえりなさい | Welcome Back |
| Username | 用户名 | ユーザー名 | Username |
| Username placeholder | 请输入用户名 | ユーザー名を入力してください | Enter username |
| Password | 密码 | パスワード | Password |
| Password placeholder | 请输入密码 | パスワードを入力してください | Enter password |
| Sign in | 登录 | ログイン | Sign In |
| Language | 语言 | 言語 | Language |

### Language preference behavior

- The initial language-selection policy is to use the app's supported/system language when no saved user choice exists.
- When the user explicitly selects a language, persist that choice locally.
- On subsequent launches, restore the last explicitly selected language.
- The selected language must be applied consistently across the app, not only on the login screen.
- The exact persistence mechanism and localization resource organization are implementation decisions; do not couple the UI to a specific storage technology prematurely.

## 5. Input and interaction behavior

### Username

- Accept user-entered text; do not prefill a sample or default account.
- **Future cloud-authentication behavior:** treat an empty or whitespace-only value as missing. This validation is currently bypassed by DevelopmentAuthenticationService.
- Do not silently change the user's account identifier beyond any normalization rule confirmed by the authentication contract.

### Password

- Mask the value by default.
- Provide a control to reveal or hide the password while editing.
- Never store the password in plaintext in UserDefaults, SwiftData, logs, analytics, or other general-purpose local storage.
- Do not log the password or include it in diagnostic messages.

### Sign-in action

- **Future cloud-authentication behavior:** validate required fields before starting an authentication request. Current development mode intentionally skips credential and required-field validation.
- Display a loading state while the request is in progress.
- Prevent duplicate submissions during the loading state.
- On success, transition to the authenticated app area.
- On failure, show a clear localized message without exposing sensitive backend details.
- Keep authentication failures distinct from connectivity/service failures.
- Whether to preserve the username and clear the password after a failed attempt can be finalized during implementation.

## 6. Screen states

| State | Expected presentation |
|---|---|
| Initial | Empty username and password fields |
| Missing username | Localized required-field feedback |
| Missing password | Localized required-field feedback |
| Authenticating | Loading indicator; submit action disabled |
| Authentication rejected | General localized sign-in failure message |
| Network/service unavailable | Localized connection/service error |
| Authenticated | Navigate to the personal Planner area |

The exact error wording and whether validation appears inline or in a shared message area may be refined during implementation, while preserving the behavior above.

## 7. App launch, session, and sign-out flow

- If a valid persisted authentication session exists, restore it and enter the authenticated area.
- If no valid session exists, show the unified login screen.
- If the user signs out, clear the authentication session through the authentication service and return to the login screen.
- Session persistence, refresh, expiry, and secure storage must follow the selected authentication SDK/backend contract. These details are not defined by the screen design alone.

## 8. Architecture and security boundaries

- The SwiftUI login view is responsible for rendering fields and forwarding user actions.
- A ViewModel (or equivalent presentation layer) manages form state and invokes an authentication abstraction.
- An Authentication Service owns sign-in, sign-out, session restoration, and authentication errors.
- The View must not issue Supabase or direct database requests.
- Do not place backend credentials, service-role keys, or authentication secrets in the client UI.
- After sign-in, data access must be scoped to the authenticated user and enforced by the backend/database authorization policy. Hiding another user's data in the UI is not a security boundary.
- Keep authentication implementation replaceable behind an interface until the backend contract is confirmed.

## 9. Explicitly out of scope for the first login-screen iteration

- Account registration.
- Forgot-password / password-reset flow.
- Sign in with Apple or Google.
- Multi-factor authentication UI.
- Device/session management UI.
- Admin entry mode or admin dashboard.
- User and role administration screens.

These can be considered as separate future requirements.

## 10. Open questions — do not assume

| Topic | Status / next action |
|---|---|
| Username authentication support | **Verified in the current Web repository:** username is passed directly to planner_credentials.username; no email conversion is used. |
| Authentication provider and SDK | Initial iOS implementation uses URLSession with the existing Supabase REST RPC; it does not use Supabase Auth or add an SDK dependency. |
| Backend sign-in API and request/response | Verified current Web contract: POST /rest/v1/rpc/planner_login, JSON fields p_username and p_password, Boolean response. |
| Session storage, refresh, and expiry | The RPC returns only Boolean and no token. Initial iOS implementation keeps the authenticated flag in memory only; app restart requires login again. Persistent session is not implemented. |
| First-launch language fallback | Proposed: use the supported system/app language if there is no saved explicit choice; confirm during implementation. |
| Username normalization/case sensitivity | To Confirm against the backend account rules. |
| Login throttling / lockout | To Confirm from backend policy; do not copy a Web-only threshold into iOS without verification. |
| Exact footer/version presentation | Can be decided during UI implementation. |
| Post-login landing screen | Initially the personal Planner area; exact initial tab can be confirmed when navigation is designed. |

## 11. Implementation readiness

The screen-level decisions in Sections 2–8 are the approved design baseline. Before authentication is connected, verify the username-versus-email contract and session behavior with the Web/backend implementation.

Implementation should follow the repository workflow: explain affected files and risks before substantial code changes, then implement incrementally, build at an appropriate milestone, and perform manual acceptance on the user's physical iPad when the login flow is ready.

**Current status:** SwiftUI login screen is implemented. Local development bypass is active; the real Web RPC integration is retained but inactive. Supabase configuration, cloud database access, secure session, and physical iPad acceptance of this updated flow remain pending.


## 12. Verified Web authentication contract and initial iOS implementation

### Existing Web contract

- The Web client calls POST /rest/v1/rpc/planner_login.
- Request body fields are p_username and p_password.
- The database function is public.planner_login(p_username text, p_password text) returns boolean.
- The username is checked directly against public.planner_credentials.username; it is not converted to an email address.
- The password is checked against the stored bcrypt hash in the database.
- The current SQL in the Web repository contains an explicit restriction to username oooo. This confirms the checked-in SQL logic, not the current live database state.
- The function returns only true or false; it does not issue a JWT or application session token.

### Initial iOS behavior

- LoginView renders the unified login form and language selector.
- LoginViewModel handles required-field validation, loading state, duplicate-submit prevention, localized messages, and remembered language preference.
- PlannerAuthenticationService sends the request to the existing RPC using the configured Supabase URL and anon/publishable key.
- On success, the app enters the existing Planner screen. Authentication state is in memory only; the app asks the user to sign in again after a full restart.
- The password is not persisted in UserDefaults or SwiftData and is cleared after the request completes.
- No Web backend or database changes are part of this implementation.

### Acceptance still pending

- Configure local Config/Config.xcconfig with the correct project URL and anon/publishable key.
- Build on the user's Mac mini.
- Test a successful sign-in with the existing Web account oooo and a rejected credential.
- Test network/service error presentation.
- Deploy to the physical iPad for manual acceptance.
- Decide on a secure persistent-session design only after the backend provides or agrees on a suitable session/token contract.


## 13. Deferred cloud connection and reactivation checklist

Cloud connection is intentionally deferred while the local Planner features are developed. When resuming it:

1. Confirm the live Supabase project URL, public anon/publishable key, RPC availability, and current database function behavior.
2. Confirm the username/password contract and decide whether the existing Boolean-only RPC is sufficient or a secure session/token API is needed.
3. Configure the ignored local `Config/Config.xcconfig`; never place a Service Role Key in the iOS app.
4. Change the default injected service from `DevelopmentAuthenticationService` to `PlannerAuthenticationService`.
5. Restore required-field validation and test success, rejection, network failure, and session behavior.
6. Design cloud data access, user scoping/RLS, and sync separately before enabling remote personal data.

Until these steps are completed, use local SwiftData and local development behavior only.
