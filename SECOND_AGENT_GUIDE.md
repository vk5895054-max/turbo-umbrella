# Second Agent Targeting Guide — Infyle Company Portal (`D:\companyconstructionandsitemanagement`)

Use this file to target a second agent cleanly without re-discovering the project structure, navigation shell, API contracts, or feed/projects split.

---

## 1. Tech Stack & Core Paths

- **Flutter App Root**: `D:\companyconstructionandsitemanagement`
- **State Management**: GetX (`get`)
- **HTTP Client**: `lib/core/api/api_client.dart` (`Dio`, `Authorization: Bearer <accessToken>`)
- **API Base URL**: `lib/core/constants/api_config.dart` -> `http://192.168.1.7:3000/api/v1` (`useDummyApi = false`)
- **Backend Source (NestJS)**: `C:\Users\USER\Desktop\infyle-7-26\19-9-26-Construction_backend\constructor-backend\src\modules`

---

## 2. App Shell & 5 Bottom Tabs (`lib/modules/tenders/company_home_view.dart`)

| Tab Index | Tab Label | Screen Class | Primary Controller |
| :--- | :--- | :--- | :--- |
| `0` | **Home** | `CompanyHomeFeedView` (`lib/modules/feed/company_home_feed_view.dart`) | `FeedController`, `TenderController`, `ProjectsController` |
| `1` | **Hiring** | `HiringView` (`lib/modules/hiring/hiring_view.dart`) | `HiringController`, `ChatController` |
| `2` | **Projects** | `ProjectsView` (`lib/modules/projects/projects_view.dart`) | `ProjectsController`, `TenderController` |
| `3` | **Accounts** | `AccountsView` (`lib/modules/accounts/accounts_view.dart`) | `AccountsController`, `ProjectsController` |
| `4` | **Settings** | `SettingsView` (`lib/modules/settings/settings_view.dart`) | `SettingsController` |

- **Notifications**: Bell icon in the persistent `AppBar` navigates to `NotificationsView` (`lib/modules/notifications/notifications_view.dart`) backed by `NotificationsController` + `FcmService`.
- **Supervisor Hub**: `SupervisorManagementView` (`lib/modules/manager/supervisor_management_view.dart`), reachable from `Settings` and `CompanyManagerTabView`.

---

## 3. Home Feed Specification (`CompanyHomeFeedView`)

- **File**: `lib/modules/feed/company_home_feed_view.dart`
- **Controller**: `lib/modules/feed/feed_controller.dart`
- **Repository**: `lib/data/repositories/company_repository.dart`
- **Behavior (Subcontractor-style Feed)**:
  - **Shows feed posts only** (no tender/work-package cards cluttering the feed stream).
  - **2 Filter Tabs**:
    - `0` -> **All Posts**: Shows posts from all companies (`FeedController.posts`). Other companies' posts support view, like (`POST /posts/:id/like`), and comments (`GET/POST /posts/:id/comments`) only.
    - `1` -> **My Posts**: Filters to posts owned by the logged-in company (`FeedController.isMyPost(post)` checks `isMyPost`, `isMine`, or `authorId == userId`).
  - **Edit / Delete Ownership**: Only shown (`Your Post` badge + `PopupMenuButton` with `Edit Post` -> `CreateFeedPostSheet.show(initialPost: post)` and `Delete Post` -> confirmation dialog + `DELETE /posts/:id`) when `feedCtrl.isMyPost(post)` is `true`.
  - **Floating Action Button** (`heroTag: 'home_post_fab'` -> `_openPostMenu`):
    - Option 1: **Post Work Package / Tender** -> `CreateEditTenderSheet.show()` (`POST /tenders`)
    - Option 2: **Create Feed Post** -> `CreateFeedPostSheet.show()` (`POST /posts`)

---

## 4. Projects Screen Specification (`ProjectsView`)

- **File**: `lib/modules/projects/projects_view.dart`
- **Controller**: `lib/modules/projects/projects_controller.dart`
- **Repository**: `lib/data/repositories/site_operations_repository.dart`
- **Displays All Projects & Work**:
  1. **Company Projects** (`ProjectsController.filteredProjects` from `GET /projects/my-projects`) with nested project sites.
  2. **Standalone Sites** (any site from `GET /sites/my-sites` whose `projectId` is null or unassigned to a project card) -> tapping any site opens `SiteDetailView` (6 tabs: Overview, Attendance, Inventory, Fleet, Cashbook, Documents).
  3. **Work Packages & Tenders** (`TenderController.tenders` from `GET /tenders/mine`) rendered via `CompanyWorkCard` with Edit, View Bids (`TenderApplicationsView`), Close, and Cancel actions.

---

## 5. Verified NestJS Backend Endpoints Used

| Feature | Endpoints |
| :--- | :--- |
| **Auth & Company Profile** | `POST /auth/login/company/*`, `POST /auth/signup/company/*`, `GET /companies/my-profiles`, `POST /companies`, `PATCH /companies/:id` |
| **Feed & Posts** | `GET /posts`, `POST /posts`, `PATCH /posts/:id`, `DELETE /posts/:id`, `POST /posts/:id/like`, `GET /posts/:id/comments`, `POST /posts/:id/comments` |
| **Tenders / Work Packages** | `GET /tenders/mine`, `POST /tenders`, `PATCH /tenders/:id`, `POST /tenders/:id/close`, `POST /tenders/:id/cancel`, `GET /tenders/:id/applications`, `PATCH /tenders/applications/:id/status`, `POST /tenders/:id/award` |
| **Hiring & Chats** | `GET/POST /jobs`, `PATCH/DELETE /jobs/:id`, `GET/POST /jobs/:id/applicants`, `PATCH /jobs/:id/applicants/:appId/status`, `GET/POST /work-posts`, `GET /work-applications`, `GET/POST /applicant-chats/:chatKey/messages`, `GET /conversations`, `GET/POST /conversations/:id/messages` |
| **Projects, Sites & Attendance** | `GET /projects/my-projects`, `POST /projects`, `PATCH /projects/:id`, `GET /sites/my-sites`, `GET /projects/:projectId/sites`, `POST /sites`, `PATCH /sites/:id`, `GET /workers/hired`, `POST /workers/hire`, `GET/POST /sites/:siteId/labour`, `GET /sites/:siteId/attendance`, `POST /sites/:siteId/attendance/check-in`, `POST /sites/:siteId/attendance/check-out` |
| **Materials, Fleet & Cashbook** | `GET /materials`, `GET /sites/:siteId/materials`, `GET /sites/:siteId/materials/stock`, `POST /sites/:siteId/materials`, `GET /accounts/inventory/requests`, `PATCH /materials/transactions/:id/status`, `PATCH /accounts/bills/:id/pay`, `GET/POST /sites/:siteId/fleet`, `GET /accounts/fleet`, `PATCH /fleet/:id`, `GET/POST /fleet/:id/logs`, `GET/POST /sites/:siteId/cashbook`, `PATCH/DELETE /cashbook/:id` |
| **Documents, Reports & Settings** | `GET /documents?entityType=project_doc&entityId=:siteId`, `POST /documents/presign`, `DELETE /documents/:id`, `GET /sites/:siteId/daily-reports`, `PATCH /reports/:id/status`, `GET /company/team`, `GET/PATCH /settings`, `GET/PATCH /users/profile`, `GET /notifications`, `PATCH /notifications/:id/read`, `PATCH /notifications/read-all`, `DELETE /notifications/:id`, `POST /notifications/register-device` |

---

## 6. Build & Verification Commands (Windows)

```powershell
Set-Location D:\companyconstructionandsitemanagement
C:\Users\USER\flutter\bin\flutter.bat analyze lib
C:\Users\USER\flutter\bin\flutter.bat build apk --debug
adb install -r build\app\outputs\flutter-apk\app-debug.apk
```

> **Note**: Keep `kotlin.incremental=false` in `android/gradle.properties` and `id("com.google.gms.google-services")` in `android/app/build.gradle.kts` (`Firebase.initializeApp()` in `lib/main.dart`). If an Android build is interrupted mid-DEX, run `cd android; .\gradlew.bat :app:clean` before `flutter build apk --debug` so `MainActivity.dex` is freshly packaged.
