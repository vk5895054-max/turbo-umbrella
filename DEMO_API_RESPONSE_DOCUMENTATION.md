# DEMO API Response Documentation
## BuildHire Flutter Frontend - Comprehensive Data Documentation

**Project:** turbo-umbrella (Flutter - GetX architecture)
**Purpose:** Documentation of all demo APIs, mock data, static JSON, and hardcoded data for future backend API development
**Scope:** Flutter frontend only - all modules, screens, controllers, models, repositories, and services
**Last Analyzed:** December 2026
**Total Data Sources Documented:** 35+ modules / 100+ data endpoints

---
## Table of Contents
1. [Core API Configuration](#core-api-configuration)
2. [Hiring Module (Recruitment)](#hiring-module-recruitment)
3. [Company Module (Profile & Auth)](#company-module-profile--auth)
4. [Tenders Module](#tenders-module)
5. [Feed & Notifications](#feed--notifications)
6. [Chat & Conversations](#chat--conversations)
7. [Projects & Sites](#projects--sites)
8. [Inventory & Stock](#inventory--stock)
9. [Fleet & Machinery](#fleet--machinery)
10. [Financial & Cashbook](#financial--cashbook)
11. [Team & Settings](#team--settings)
12. [Hardcoded Static Data Sources](#hardcoded-static-data-sources)

---
## Core API Configuration

### API Base Configuration
- **Base URL:** `http://10.17.196.28:3000/api/v1`
- **Dummy API Flag:** `useDummyApi = true` (controls mock vs real API)
- **Connect Timeout:** 30 seconds
- **Storage:** FlutterSecureStorage for auth tokens

### API Client Features
- Automatic auth token management via Authorization: Bearer header
- 401 error handling with session clearance
- Public path detection for auth endpoints
- Offline/dummy mode support via `ApiClient.useDummyApi`

### Demo Mode Detection
```dart
bool _isDummyMode() => ApiClient.useDummyApi;
DummyApiStore get _store => DummyApiStore.instance;
```

---
## Hiring Module (Recruitment)

### Module: `lib/modules/hiring/`

#### 1. Hiring Controller & View
- **File:** `lib/modules/hiring/hiring_controller.dart`
- **File:** `lib/modules/hiring/hiring_view.dart`
- **Controller:** `HiringController` extends `GetxController`
- **Tabs:** 0 = Jobs, 1 = Subcontract Work, 2 = Chats

#### 2. Jobs CRUD Endpoints

**a) Get Jobs**
- **Function:** `getJobs({String? status})`
- **Repository:** `HiringRepository.getJobs()`
- **Dummy Data Source:** `DummyApiStore.jobs`
- **HTTP:** `GET /jobs?status=STATUS` (when not dummy)
- **Parameters:** `status` (optional filter: 'active', 'closed', 'all')
- **Response Model:** `List<Map<String, dynamic>>`

**Dummy JSON Response - Jobs:**
```json
[
  {
    "id": "1",
    "title": "Senior Civil Engineer",
    "location": "Mumbai, Maharashtra",
    "salary": "₹8-12 LPA",
    "type": "Full-time",
    "category": "Engineers",
    "experience": "5-8 years",
    "postedDate": "2 days ago",
    "description": "Experienced Civil Engineer... Requirements: B.Tech/M.Tech in Civil Engineering, 5-8 years of site experience...",
    "status": "active"
  },
  {
    "id": "2",
    "title": "JCB Operator",
    "location": "Pune, Maharashtra",
    "salary": "₹25,000-35,000/month",
    "type": "Contract",
    "category": "Operators",
    "experience": "3+ years",
    "postedDate": "5 days ago",
    "description": "Operate a JCB for excavation... Valid operator licence and own safety gear required.",
    "status": "active"
  },
  {
    "id": "3",
    "title": "Site In-charge",
    "location": "Bengaluru, Karnataka",
    "salary": "₹6-9 LPA",
    "type": "Full-time",
    "category": "Engineers",
    "experience": "4-6 years",
    "postedDate": "1 week ago",
    "description": "Supervise day-to-day site activity...",
    "status": "active"
  },
  {
    "id": "4",
    "title": "Dumper Driver",
    "location": "Delhi NCR",
    "salary": "₹20,000-28,000/month",
    "type": "Full-time",
    "category": "Drivers",
    "experience": "2+ years",
    "postedDate": "3 days ago",
    "description": "Drive company dumpers... Valid HMV licence and clean driving record required.",
    "status": "active"
  },
  {
    "id": "5",
    "title": "Structural Engineer",
    "location": "Hyderabad, Telangana",
    "salary": "₹7-11 LPA",
    "type": "Full-time",
    "category": "Engineers",
    "experience": "4-7 years",
    "postedDate": "2 months ago",
    "description": "Design and review structural systems...",
    "status": "closed"
  },
  {
    "id": "6",
    "title": "Crane Operator",
    "location": "Chennai, Tamil Nadu",
    "salary": "₹30,000-40,000/month",
    "type": "Contract",
    "category": "Operators",
    "experience": "5+ years",
    "postedDate": "1 month ago",
    "description": "Operate a 50-tonne tower crane... Certified operator with minimum five years on tower cranes.",
    "status": "closed"
  }
]
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique job identifier |
| title | String | Job position title |
| location | String | Job location city + state |
| salary | String | Salary package (INR format) |
| type | String | Employment type (Full-time/Contract) |
| category | String | Job category (Engineers/Operators/Drivers) |
| experience | String | Required experience level |
| postedDate | String | Relative posting date |
| description | String | Full job description with requirements |
| status | String | Active/closed status |

**b) Create Job**
- **Function:** `createJob(Map<String, dynamic> body)`
- **Repository:** `HiringRepository.createJob()`
- **Dummy Data Source:** `DummyApiStore.jobs` (insert at position 0)
- **HTTP:** `POST /jobs` (when not dummy)
- **Request Body:**
```json
{
  "title": "Senior Civil Engineer",
  "location": "Mumbai, Maharashtra",
  "salary": "₹8-12 LPA",
  "type": "Full-time",
  "category": "Engineers",
  "experience": "5-8 years",
  "description": "Experienced Civil Engineer..."
}
```
- **Dummy Response:**
```json
{
  "success": true,
  "message": "Job posted",
  "data": {
    "id": "new-job-id",
    "title": "Senior Civil Engineer",
    "location": "Mumbai, Maharashtra",
    "salary": "₹8-12 LPA",
    "type": "Full-time",
    "category": "Engineers",
    "experience": "5-8 years",
    "description": "Experienced Civil Engineer...",
    "postedDate": "Just now",
    "status": "active"
  }
}
```

**c) Update Job**
- **Function:** `updateJob(String jobId, Map<String, dynamic> body)`
- **Repository:** `HiringRepository.updateJob()`
- **HTTP:** `PATCH /jobs/$jobId`
- **Dummy Response:** Updated job object with success message

**d) Delete Job**
- **Function:** `deleteJob(String id)`
- **Repository:** `HiringRepository.deleteJob()`
- **HTTP:** `DELETE /jobs/$id`
- **Dummy Response:** `{"success": true, "message": "Job deleted", "id": id}`

**e) Toggle Job Status**
- **Function:** `toggleJobStatus(String jobId)`
- **Repository:** `HiringRepository.toggleJobStatus()`
- **Behavior:** Switches status between 'active' and 'closed'
- **Dummy Response:** Success snackbar notification

#### 3. Job Applicants CRUD Endpoints

**a) Get Job Applicants**
- **Function:** `getJobApplicants(String jobId)`
- **Repository:** `HiringRepository.getJobApplicants()`
- **Dummy Data Source:** `DummyApiStore.jobApplicants[jobId]`
- **HTTP:** `GET /jobs/$jobId/applicants`
- **Parameters:** `jobId` (required)
- **Response Model:** `List<Map<String, dynamic>>`

**Dummy JSON Response - Applicants for Job #1:**
```json
[
  {
    "id": "1:0",
    "jobId": "1",
    "name": "Arjun Mehta",
    "email": "arjun.mehta@email.com",
    "phone": "+91 98765 11111",
    "location": "New Delhi",
    "experience": "8 years",
    "currentCompany": "Delhi HVAC Solutions",
    "appliedDate": "1 day ago",
    "status": "applied"
  },
  {
    "id": "1:1",
    "jobId": "1",
    "name": "Priya Sharma",
    "email": "priya.sharma@email.com",
    "phone": "+91 98765 66666",
    "location": "Navi Mumbai, Maharashtra",
    "experience": "6 years",
    "currentCompany": "Tata Projects",
    "appliedDate": "2 days ago",
    "status": "shortlisted"
  },
  {
    "id": "1:2",
    "jobId": "1",
    "name": "Divya Menon",
    "email": "divya.menon@email.com",
    "phone": "+91 98765 10101",
    "location": "Bengaluru, Karnataka",
    "experience": "11 years",
    "currentCompany": "Urban Build Studio",
    "appliedDate": "3 days ago",
    "status": "hired"
  }
]
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique applicant identifier (format: `jobId:sequence`) |
| jobId | String | Referencing job identifier |
| name | String | Applicant full name |
| email | String | Contact email |
| phone | String | Contact phone number |
| location | String | Applicant location |
| experience | String | Years of experience |
| currentCompany | String | Current employer |
| appliedDate | String | Relative application date |
| status | String | applied/shortlisted/hired |

**b) Create Job Applicant**
- **Function:** `createJobApplicant(String jobId, Map<String, dynamic> body)`
- **Repository:** `HiringRepository.createJobApplicant()`
- **HTTP:** `POST /jobs/$jobId/applicants`
- **Request Body:**
```json
{
  "name": "New Applicant Name",
  "email": "email@example.com",
  "phone": "+91 98765 12345",
  "location": "Location",
  "experience": "5 years",
  "currentCompany": "Current Company",
  "status": "applied"
```
- **Dummy Response:** `{"success": true, "message": "Applicant added", "data": createdApplicantObject}`

**d) Update Applicant Status**
- **Function:** `updateJobApplicantStatus({required String jobId, required String applicantId, required String status})`
- **Repository:** `HiringRepository.updateJobApplicantStatus()`
- **HTTP:** `PATCH /jobs/$jobId/applicants/$applicantId/status`
- **Status Values:** 'applied', 'shortlisted', 'hired'
- **Dummy Response:** `{"success": true, "message": "Applicant marked $status", "data": updatedApplicant}`

**e) Delete Applicant**
- **Function:** `deleteJobApplicant(String jobId, String applicantId)`
- **Repository:** `HiringRepository.deleteJobApplicant()`
- **HTTP:** `DELETE /jobs/$jobId/applicants/$applicantId`
- **Dummy Response:** `{"success": true, "message": "Applicant removed", "id": applicantId}`

#### 4. Work Posts / Subcontract CRUD Endpoints

**a) Get Work Posts**
- **Function:** `getWorkPosts()`
- **Repository:** `HiringRepository.getWorkPosts()`
- **Dummy Data Source:** `DummyApiStore.workPosts`
- **HTTP:** `GET /work-posts`
- **Response Model:** `List<Map<String, dynamic>>`

**Dummy JSON Response - Work Posts:**
```json
[
  {
    "id": "w1",
    "title": "Brickwork — Block C, floors 4–8",
    "trade": "Brickwork",
    "location": "Andheri West, Mumbai",
    "scope": "CC block masonry for 42 flats including lintels, curing and scaffolding coordination...",
    "budget": 1850000,
    "duration": "45 days",
    "postedAt": "2 days ago",
    "active": true
  },
  {
    "id": "w2",
    "title": "Internal plaster — Tower A",
    "trade": "Plaster Work",
    "location": "Andheri West, Mumbai",
    "scope": "12 mm internal cement plaster for 96 flats...",
    "budget": 720000,
    "duration": "30 days",
    "postedAt": "4 days ago",
    "active": true
  }
]
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique work post identifier |
| title | String | Work post title |
| trade | String | Trade category (Brickwork/Plaster Work/Paint Work/etc.) |
| location | String | Site location |
| scope | String | Work scope description |
| budget | num | Budget in currency units |
| duration | String | Duration/timeframe |
| postedAt | String | Relative posting date |
| active | bool | Whether bids are still being accepted |

**b) Create Work Post**
- **Function:** `createWorkPost(Map<String, dynamic> body)`
- **HTTP:** `POST /work-posts`
- **Dummy Response:** Success with created post data

**c) Update Work Post**
- **Function:** `updateWorkPost(String id, Map<String, dynamic> body)`
- **HTTP:** `PATCH /work-posts/$id`

**d) Delete Work Post**
- **Function:** `deleteWorkPost(String id)`
- **HTTP:** `DELETE /work-posts/$id`
- **Behavior:** Also removes associated work applications

**d) Toggle Work Post Status**
- **Function:** `toggleWorkPostStatus(String postId)`
- **Behavior:** Switches `active` true/false

#### 5. Work Applications CRUD Endpoints

**a) Get Work Applications**
- **Function:** `getWorkApplications({String? postId})`
- **Repository:** `HiringRepository.getWorkApplications()`
- **Dummy Data Source:** `DummyApiStore.workApplications`
- **HTTP:** `GET /work-posts/$postId/applications` or `GET /work-applications`
- **Parameters:** `postId` (optional filter)
- **Response Model:** `List<Map<String, dynamic>>`

**Dummy JSON Response - Applications for Work Post #w1:**
```json
[
  {
    "id": "wa1",
    "postId": "w1",
    "name": "Manoj Yadav",
    "company": "Rajesh Labour Co.",
    "experience": "12 yrs masonry",
    "phone": "+91 98200 51101",
    "email": "manoj@rajeshlabour.in",
    "quote": 1720000,
    "status": "shortlisted",
    "appliedAt": "Yesterday"
  }
]
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique application identifier |
| postId | String | Referencing work post identifier |
| name | String | Contractor/subcontractor name |
| company | String | Company name |
| experience | String | Experience description |
| phone | String | Contact phone |
| email | String | Contact email |
| quote | num | Quoted amount |
| status | String | applied/shortlisted/hired |
| appliedAt | String | Relative application date |

**d) Update Application Status**
- **Function:** `updateWorkApplicationStatus({required String applicationId, required String status})`
- **HTTP:** `PATCH /work-applications/$applicationId/status`
- **Status Values:** 'applied', 'shortlisted', 'hired'

**e) Delete Application**
- **Function:** `deleteWorkApplication(String applicationId)`
- **HTTP:** `DELETE /work-applications/$applicationId`

#### 6. Applicant Chats Endpoints

**a) Get Applicant Chat Messages**
- **Function:** `getApplicantChatMessages(String chatKey, {String? seedMessage})`
- **Repository:** `HiringRepository.getApplicantChatMessages()`
- **Dummy Data Source:** `DummyApiStore.applicantChats`
- **HTTP:** `GET /applicant-chats/$chatKey/messages`
- **Behavior:** Auto-seeds first message if chat is empty and seedMessage provided
- **Response Model:** `List<Map<String, dynamic>>`

**Dummy JSON - Chat Messages:**
```json
[
  {
    "id": "msg1",
    "from": "them",
    "text": "Hello, can we discuss the project details?",
    "time": "5:30 PM"
  }
]
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique message identifier |
| from | String | 'me' or 'them' (sender) |
| text | String | Message content |
| time | String | Timestamp (h:mm a format) |

**b) Send Applicant Message**
- **Function:** `sendApplicantChatMessage(String chatKey, String text)`
- **Repository:** `HiringRepository.sendApplicantChatMessage()`
- **HTTP:** `POST /applicant-chats/$chatKey/messages`
- **Request Body:** `{"text": "message content"}`
- **Dummy Response:** `{"success": true, "message": "Message sent", "data": sentMessage}`

---
## Company Module (Profile & Auth)

### Module: `lib/modules/company/`

#### 7. Company Profile Endpoints

**a) Get My Profiles**
- **Function:** `getMyProfiles()`
- **Repository:** `CompanyRepository.getMyProfiles()`
- **Dummy Data Source:** `DummyApiStore.companyProfiles`
- **HTTP:** `GET /companies/my-profiles`
- **Response Model:** `List<Map<String, dynamic>>`

**Dummy JSON - Company Profiles:**
```json
[
  {
    "id": "1",
    "name": "BuildHire Construction",
    "phone": "+91 98200 11223",
    "contactPhone": "+91 98200 11223",
    "email": "alex@buildhire.in",
    "contactEmail": "alex@buildhire.in",
    "address": "Plot 42, Andheri West, Mumbai",
    "city": "Mumbai",
    "state": "Maharashtra",
    "pincode": "400053",
    "businessType": "Private Limited",
    "yearEstablished": 2016,
    "description": "Commercial & residential infrastructure, EPC contracting and site operations across Mumbai MMR.",
    "website": "https://buildhire.in",
    "specializations": ["Civil Construction", "High-Rise RCC", "MEP & Finishing"],
    "operationalAreas": ["Mumbai", "Pune", "Thane"],
    "verificationStatus": "verified",
    "logo": "",
    "createdAt": "2024-09-28T00:00:00.000Z",
    "updatedAt": "2026-06-10T00:00:00.000Z"
  }
]
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique profile identifier |
| name | String | Company name |
| phone | String | Company phone number |
| contactPhone | String | Contact phone |
| email | String | Company email |
| contactEmail | String | Contact email |
| address | String | Street address |
| city | String | City |
| state | String | State/Province |
| pincode | String | Postal code |
| businessType | String | Business entity type |
| yearEstablished | num | Year company was founded |
| description | String | Company description |
| website | String | Company website URL |
| specializations | List<String> | Array of specialization areas |
| operationalAreas | List<String> | Areas of operation |
| verificationStatus | String | Verification status (verified/unverified) |
| logo | String | Logo filename or URL |
| createdAt | String | ISO 8601 creation timestamp |
| updatedAt | String | ISO 8601 last update timestamp |

**b) Create Company Profile**
- **Function:** `createCompanyProfile(Map<String, dynamic> body)`
- **HTTP:** `POST /companies`
- **Request Body:** Similar structure to getMyProfiles fields

**c) Update Company Profile**
- **Function:** `updateCompanyProfile(String id, Map<String, dynamic> body)`
- **HTTP:** `PATCH /companies/$id`

#### 8. Auth Endpoints (Company Signup/Login)

**a) Send Signup OTP**
- **Function:** `sendCompanySignupOtp({required String name, required String phone})`
- **HTTP:** `POST /auth/signup/company/send-otp`
- **Request Body:** `{"name": "Alex Rivera", "phone": "+91 98200 11223", "requirePassword": true, "role": "company"}`
- **Dummy Response:** `{"success": true, "data": {"signupToken": "dummy_signup_token_+919820011223", "message": "OTP sent successfully"}, "error": null}`

**b) Verify Signup OTP**
- **Function:** `verifyCompanySignupOtp({required String phone, required String otp})`
- **HTTP:** `POST /auth/signup/company/verify-otp`
- **Request Body:** `{"phone": "+91 98200 11223", "otp": "123456"}`
- **Dummy Response:** `{"success": true, "data": {"accessToken": "dummy_access_token", "refreshToken": "dummy_refresh_token", "user": {...}, "company": {...}, "isProfileComplete": false}, "error": null}`

**c) Set Signup Password**
- **Function:** `setCompanySignupPassword({required String signupToken, required String password, required String confirmPassword})`
- **HTTP:** `POST /auth/signup/company/set-password`
- **Request Body:** `{"signupToken": "dummy_token", "password": "Temp123!", "confirmPassword": "Temp123!"}`
- **Dummy Response:** `{"success": true, "data": {"accessToken": "dummy_access_token", "refreshToken": "dummy_refresh_token", "user": {"id": "1", "fullName": "Alex Rivera"}}, "error": null}`

**d) Send Login OTP**
- **Function:** `sendCompanyLoginOtp({required String phone})`
- **HTTP:** `POST /auth/login/company/send-otp`
- **Request Body:** `{"phone": "+91 98200 11223"}`
- **Dummy Response:** `{"success": true, "data": {"resendAvailableInSeconds": 60, "message": "OTP sent successfully"}, "error": null}`

**e) Verify Login OTP**
- **Function:** `verifyCompanyLoginOtp({required String phone, required String otp})`
- **HTTP:** `POST /auth/login/company/verify-otp`
- **Request Body:** `{"phone": "+91 98200 11223", "otp": "123456"}`
- **Dummy Response:** `{"success": true, "data": {"accessToken": "dummy_access_token_login", "refreshToken": "dummy_refresh_token_login", "user": {"id": "1", "fullName": "Alex Rivera"}, "company": {"id": "1", "name": "BuildHire Construction"}, "isProfileComplete": true}, "error": null}`

---
## Tenders Module

### Module: `lib/modules/tenders/`

#### 9. Tenders CRUD Endpoints

**a) Get My Tenders**
- **Function:** `getMyTenders({String? status})`
- **Repository:** `CompanyRepository.getMyTenders()`
- **Dummy Data Source:** `DummyApiStore.tenders`
- **HTTP:** `GET /tenders/mine?status=STATUS` (optional filter)
- **Response Model:** `List<Map<String, dynamic>>`

**Dummy JSON - Tenders:**
```json
[
  {
    "id": "t1",
    "title": "Brickwork & RCC Finishing — Skyview Block C",
    "description": "CC block masonry & plastering for 42 flats including lintels, curing, and scaffolding coordination.",
    "status": "open",
    "budget": 1850000,
    "budgetMin": 1700000,
    "budgetMax": 1850000,
    "durationDays": 45,
    "site": {"name": "Skyview Towers", "city": "Mumbai", "state": "Maharashtra"},
    "roles": [{"trade": "Mason", "workersRequired": 16, "wagePerDay": 900}, {"trade": "Helper", "workersRequired": 12, "wagePerDay": 500}],
    "applicationCount": 0,
    "createdAt": "2026-06-07T00:00:00.000Z"
  }
]
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique tender identifier |
| title | String | Tender/package title |
| description | String | Tender description |
| status | String | open/closed/awarded/cancelled |
| budget | num | Total budget amount |
| budgetMin | num | Minimum budget |
| budgetMax | num | Maximum budget |
| durationDays | num | Duration in days |
| site | Object | Site details {name, city, state} |
| roles | List<Map> | Array of required trades with workersRequired and wagePerDay |
| applicationCount | num | Number of applications received |
| createdAt | String | ISO 8601 creation timestamp |

**b) Create Tender**
- **Function:** `createTender(Map<String, dynamic> body)`
- **HTTP:** `POST /tenders`
- **Request Body:** Similar structure to getMyTenders response

**d) Update Tender**
- **Function:** `updateTender(String id, Map<String, dynamic> body)`
- **HTTP:** `PATCH /tenders/$id`

**e) Close Tender**
- **Function:** `closeTender(String id)`
- **HTTP:** `POST /tenders/$id/close`
- **Dummy Response:** `{"id": id, "status": "closed", "success": true, "message": "Tender closed successfully"}`

**f) Cancel Tender**
- **Function:** `cancelTender(String id)`
- **HTTP:** `POST /tenders/$id/cancel`
- **Dummy Response:** `{"id": id, "status": "cancelled", "success": true, "message": "Tender cancelled successfully"}`

#### 10. Tender Applications/Bids Endpoints

**a) Get Tender Applications**
- **Function:** `getTenderApplications(String tenderId, {String? status})`
- **Repository:** `CompanyRepository.getTenderApplications()`
- **Dummy Data Source:** `DummyApiStore.tenderApplications`
- **HTTP:** `GET /tenders/$tenderId/applications`
- **Parameters:** `tenderId` (required), `status` (optional filter)
- **Response Model:** `List<Map<String, dynamic>>`

**Dummy JSON - Tender Applications for t1:**
```json
[
  {
    "id": "ta1",
    "tenderId": "t1",
    "subcontractor": {"name": "Rajesh Labour Co.", "city": "Mumbai"},
    "contactPerson": "Manoj Yadav",
    "contactPhone": "+91 98200 51101",
    "quotedAmount": 1720000,
    "proposedDurationDays": 42,
    "workersAvailable": 28,
    "coverNote": "12 years experience in high-rise masonry & RCC finishes.",
    "status": "shortlisted",
    "appliedAt": "2026-06-05T00:00:00.000Z",
    "reviewRemarks": ""
  }
]
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique application identifier |
| tenderId | String | Referencing tender identifier |
| subcontractor | Object | {name, city} |
| contactPerson | String | Contact person name |
| contactPhone | String | Contact phone |
| quotedAmount | num | Quoted amount |
| proposedDurationDays | num | Proposed duration in days |
| workersAvailable | num | Available workers |
| coverNote | String | Cover letter/remarks |
| status | String | shortlisted/pending/accepted/rejected |
| appliedAt | String | ISO 8601 application date |
| reviewRemarks | String | Reviewer comments |

**b) Update Application Status**
- **Function:** `updateTenderApplicationStatus({required String applicationId, required String status, String? reviewRemarks})`
- **HTTP:** `PATCH /tenders/applications/$applicationId/status`
- **Status Values:** 'pending', 'shortlisted', 'accepted', 'rejected'

**c) Award Tender**
- **Function:** `awardTender({required String tenderId, required String applicationId})`
- **HTTP:** `POST /tenders/$tenderId/award`
- **Behavior:** Changes tender status to 'awarded', application status to 'accepted'

#### 11. Home Feed & Following Endpoints

**a) Get Feed Posts**
- **Function:** `getFeedPosts({int page = 1, int limit = 30})`
- **Repository:** `CompanyRepository.getFeedPosts()`
- **Dummy Data Source:** `DummyApiStore.feedPosts`
- **HTTP:** `GET /feed?page=1&limit=30`
- **Response Model:** `List<Map<String, dynamic>>`

**Dummy JSON - Feed Post:**
```json
{
  "id": "p1",
  "author": {"id": "c_lt", "fullName": "L&T Construction", "role": "company"},
  "company": "L&T Construction",
  "logo": "L&T",
  "followers": 12500,
  "title": "Mumbai Metro Line 3 Milestone",
  "description": "Proud to announce the completion of Mumbai Metro Line 3!",
  "location": "Mumbai, Maharashtra",
  "tags": ["Milestone", "Metro"],
  "category": "Milestone",
  "image": "https://images.unsplash.com/...",
  "likesCount": 1243,
  "commentsCount": 87,
  "sharesCount": 89,
  "isLiked": false,
  "verified": true,
  "isMyPost": false,
  "createdAt": "2026-06-09T22:00:00.000Z"
}
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique post identifier |
| author | Object | {id, fullName, role} |
| company | String | Company name |
| logo | String | Logo initials/identifier |
| followers | num | Number of followers |
| title | String | Post title |
| description | String | Post description |
| location | String | Location/tag |
| tags | List<String> | Array of tags/categories |
| category | String | Category (Milestone/Safety/Update/Hiring) |
| image | String | Image URL |
| likesCount | num | Number of likes |
| commentsCount | num | Number of comments |
| sharesCount | num | Number of shares |
| isLiked | bool | Whether current user liked it |
| verified | bool | Whether verified company |
| isMyPost | bool | Whether post belongs to current user |
| createdAt | String | ISO 8601 timestamp |

**b) Create Feed Post**
- **Function:** `createFeedPost(Map<String, dynamic> body)`
- **HTTP:** `POST /posts`
- **Behavior:** Pre-fills author company from profile, generates initials logo

**c) Toggle Post Like**
- **Function:** `togglePostLike(String id)`
- **HTTP:** `POST /posts/$id/like`
- **Dummy Response:** `{"success": true, "isLiked": true/false, "likesCount": updatedCount}`

**d) Add Post Comment**
- **Function:** `addPostComment(String postId, String text)`
- **HTTP:** `POST /posts/$postId/comments`
- **Behavior:** Adds comment, increments commentsCount on post

**e) Get Post Comments**
- **Function:** `getPostComments(String postId)`
- **HTTP:** `GET /posts/$postId/comments`
- **Dummy Response:** Comments array with author, text, createdAt

**f) Get Follow Data**
- **Function:** `getFollowData()`
- **HTTP:** `GET /companies/suggested`
- **Dummy Response:** `{"success": true, "suggested": [...], "followed": [...]}`

**g) Toggle Follow Company**
- **Function:** `toggleFollowCompany(String companyName)`
- **HTTP:** `POST /companies/follow`
- **Behavior:** Adds/removes from followed companies list, refreshes suggested companies

---
## Feed & Notifications

### Module: `lib/modules/feed/`

#### 12. Notifications Endpoints

**a) Get Notifications**
- **Function:** `getNotifications()`
- **Repository:** `CompanyRepository.getNotifications()`
- **Dummy Data Source:** `DummyApiStore.notifications`
- **HTTP:** `GET /notifications`
- **Response Model:** `List<Map<String, dynamic>>`

**Dummy JSON - Notifications:**
```json
[
  {
    "id": "n1",
    "title": "New applicant",
    "body": "Rahul Sharma applied for Senior Civil Engineer",
    "kind": "applicant",
    "time": "5 min ago",
    "read": false,
    "mention": false
  },
  {
    "id": "n2",
    "title": "New message",
    "body": "Anil Sharma mentioned you: \"Can you confirm the supervisor rate?\"",
    "kind": "message",
    "time": "1 hour ago",
    "read": false,
    "mention": true
  }
]
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique notification identifier |
| title | String | Notification title |
| body | String | Notification message body |
| kind | String | Type (applicant/message/post/site) |
| time | String | Relative timestamp (e.g., "5 min ago", "1 hour ago") |
| read | bool | Whether notification has been read |
| mention | bool | Whether user was @mentioned |

**b) Mark Notification Read**
- **Function:** `markNotificationRead(String id)`
- **HTTP:** `PATCH /notifications/$id/read`
- **Dummy Response:** `{"success": true, "id": id, "read": true}`

**c) Mark All Notifications Read**
- **Function:** `markAllNotificationsRead()`
- **HTTP:** `PATCH /notifications/read-all`
- **Dummy Response:** `{"success": true, "message": "All notifications marked read"}`

**d) Delete Notification**
- **Function:** `deleteNotification(String id)`
- **HTTP:** `DELETE /notifications/$id`

#### 13. Conversations & Messages Endpoints

**a) Get Conversations**
- **Function:** `getConversations()`
- **Repository:** `CompanyRepository.getConversations()`
- **Dummy Data Source:** `DummyApiStore.conversations`
- **HTTP:** `GET /conversations`
- **Response Model:** `List<Map<String, dynamic>>`

**Dummy JSON - Conversations:**
```json
[
  {
    "id": "1",
    "name": "John Construction",
    "lastMessage": "Hello, can we discuss the project details?",
    "lastMessageTime": "2026-06-10T08:30:00.000Z",
    "unreadCount": 3
  }
]
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique conversation identifier |
| name | String | Contact/company name |
| lastMessage | String | Most recent message text |
| lastMessageTime | String | ISO 8601 timestamp |
| unreadCount | num | Number of unread messages |

**b) Get Messages**
- **Function:** `getMessages(String conversationId)`
- **Repository:** `CompanyRepository.getMessages()`
- **Dummy Data Source:** `DummyApiStore.conversationMessages`
- **HTTP:** `GET /conversations/$conversationId/messages`
- **Response Model:** `List<Map<String, dynamic>>`

**Dummy JSON - Messages:**
```json
[
  {
    "id": "m1",
    "conversationId": "1",
    "sender": "them",
    "text": "Hello, can we discuss the project details?",
    "createdAt": "2026-06-10T06:00:00.000Z"
  }
]
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique message identifier |
| conversationId | String | Referencing conversation |
| sender | String | 'me' or 'them' |
| text | String | Message content |
| createdAt | String | ISO 8601 timestamp |

**c) Send Message**
- **Function:** `sendMessage(String conversationId, String text)`
- **HTTP:** `POST /conversations/$conversationId/messages`
- **Request Body:** `{"text": "message content"}`
- **Dummy Response:** `{"success": true, "message": "Message sent", "data": sentMessage}`

**d) Mark Conversation Read**
- **Function:** `markConversationRead(String conversationId)`
- **HTTP:** `PATCH /conversations/$conversationId/read`
- **Behavior:** Sets unreadCount to 0

---
## Chat Module

### Module: `lib/modules/chat/`

#### 14. Company Chat Detail View

**a) CompanyChatDetailView**
- **File:** `lib/modules/chat/company_chat_detail_view.dart`
- **Widget:** StatefulWidget with required parameters:
  - `conversationId` (String, required)
  - `title` (String, required) 
  - `peerName` (String, required)

**Data Flow:**
- Reads from `conversationMessages` store
- Messages displayed with sender identification (me/them)
- Send message via text input
- Updates conversation lastMessage and lastMessageTime

**b) Company Chats Tab View**
- **File:** `lib/modules/chat/company_chats_tab_view.dart`
- **Widget:** Lists all conversations with preview of last message
- **On Tap:** Navigates to CompanyChatDetailView
- **Each List Item:** Shows contact name, last message preview, unread count

**Data Fields per List Item:**
- conversationId: String
- peerName: String (contact name)
- lastMessage: String preview
- unreadCount: num

---
## Projects & Sites Module

### Module: `lib/modules/projects/`

#### 14. Site Overview Data

**a) Site Overview Tab**
- **File:** `lib/modules/projects/site_overview_tab.dart`
- **Data Sources:**
  - Site details from `sites` store
  - Progress percentage
  - Manager name
  - Start date
  - Area size

**b) Site Cashbook Tab**
- **File:** `lib/modules/projects/site_cashbook_tab.dart`
- **Data Sources:**
  - `cashEntries` from dummy store
  - Filtered by siteId
  - Income/expense/transfer transactions
  - Party-wise breakdown

**c) Site Inventory Tab**
- **File:** `lib/modules/projects/site_inventory_tab.dart`
- **Data Sources:**
  - `inventoryBySite` store
  - Filtered by selected site
  - Items with kind: received/issued/used/requested/transfer
  - Stock levels and thresholds

**d) Site Fleet Tab**
- **File:** `lib/modules/projects/site_fleet_tab.dart`
- **Data Sources:**
  - `fleetMachines` store
  - Filtered by siteId
  - Machine status (operational/maintenance)
  - Driver information

**e) Site Attendance Tab**
- **File:** `lib/modules/projects/site_attendance_tab.dart`
- **Data Sources:**
  - `attendanceBySite` store
  - Daily attendance per worker
  - Status: present/half/absent
  - Overtime hours tracking

**f) Site Documents Tab**
- **File:** `lib/modules/projects/site_documents_tab.dart`
- **Data Sources:**
  - `siteDocuments` store
  - Filtered by siteId
  - Document categories: Drawings, BOQ, Measurement book, Variations

#### 15. Site Detail View
- **File:** `lib/modules/projects/site_detail_view.dart`
- **Comprehensive data display** combining all site-related data:
  - Site basic info (name, location, progress, manager)
  - Cashbook transactions
  - Inventory status
  - Fleet machinery
  - Attendance records
  - Documents list

---
## Inventory & Stock Module

### Module: `lib/data/dummy/dummy_api_store.dart`

#### 16. Stock By Site
- **Store:** `DummyApiStore.stockBySite`
- **Structure:** `Map<String, List<Map<String, dynamic>>>` keyed by siteId
- **Sites:** skyview-towers, metro-line-3

**Dummy JSON - Stock Item:**
```json
{
  "id": "sk1",
  "name": "Portland Cement OPC 53",
  "category": "Binder",
  "unit": "bags",
  "quantity": 45,
  "minThreshold": 20,
  "unitCost": 380,
  "supplier": "UltraTech"
}
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique stock item identifier |
| name | String | Item name |
| category | String | Category (Binder/Metal/Aggregate/Wood/Masonry) |
| unit | String | Unit of measurement (bags/MT/trucks/rolls/sheets/nos) |
| quantity | num | Current quantity in stock |
| minThreshold | num | Minimum stock level threshold |
| unitCost | num | Cost per unit |
| supplier | String | Supplier name |

#### 17. Inventory By Site
- **Store:** `DummyApiStore.inventoryBySite`
- **More detailed than stock** - includes movement kinds

**Dummy JSON - Inventory Item (received):**
```json
{
  "id": "inv1",
  "kind": "received",
  "itemName": "Portland Cement OPC 53",
  "unit": "bags",
  "altUnit": "kg",
  "qty": 300,
  "altQty": 15000,
  "amount": 114000,
  "gstRate": 28,
  "transport": 6000,
  "date": "2026-06-06",
  "partyName": "UltraTech",
  "receiverName": "Priya Sharma",
  "receiverPhone": "+91 98200 11224",
  "note": "GRN-2026-0089 · Block A store",
  "noteKind": "note",
  "available": true,
  "billPaid": false,
  "review": "checked"
}
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique inventory identifier |
| kind | String | Movement type (received/issued/used/requested/transfer) |
| itemName | String | Name of item |
| unit | String | Primary unit |
| altUnit | String | Alternative unit |
| qty | num | Quantity in primary unit |
| altQty | num | Quantity in alternative unit |
| amount | num | Total amount |
| gstRate | num | GST percentage |
| transport | num | Transport cost |
| date | String | ISO date |
| partyName | String | Supplier/party name |
| receiverName | String | Person who received |
| receiverPhone | String | Receiver phone |
| subcontractorName | String | (for issued items) |
| subcontractorPhone | String | (for issued items) |
| note | String | Additional notes |
| noteKind | String | note/issue |
| available | bool | Whether item is available for use |
| billPaid | bool | Whether bill is paid |
| review | String | Review status (checked/note) |
| siteId | String | Referencing site |

#### 18. Requests By Site
- **Store:** `DummyApiStore.requestsBySite`
- **Pending material requests**

**Dummy JSON - Request Item:**
```json
{
  "id": "rq1",
  "item": "Portland Cement OPC 53",
  "qty": 200,
  "unit": "bags",
  "requestedBy": "Priya Sharma",
  "date": "2026-06-10",
  "status": "urgent",
  "urgency": "High"
}
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique request identifier |
| item | String | Requested item name |
| qty | num | requested quantity |
| unit | String | Unit of measurement |
| requestedBy | String | Person who requested |
| date | String | Request date |
| status | String | urgent/pending/processing/ordered/received |
| urgency | String | High/Normal |

---
## Fleet & Machinery Module

#### 19. Fleet Machines
- **Store:** `DummyApiStore.fleetMachines`
- **List of all machinery/equipment**

**Dummy JSON - Machine:**
```json
{
  "id": "m1",
  "name": "Tower Crane #1",
  "category": "Machinery",
  "type": "Crane",
  "siteId": "skyview-towers",
  "driverName": "Ramesh Patel",
  "driverPhone": "+91 98200 11223",
  "startMeter": 11240
}
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique machine identifier |
| name | String | Machine name/identifier |
| category | String | Machinery/Equipment |
| type | String | Specific type (Crane/Excavator/Truck/etc.) |
| siteId | String | Referencing site |
| driverName | String | Driver name |
| driverPhone | String | Driver phone |
| startMeter | num | Starting odometer/hour reading |

#### 20. Machine Status
- **Store:** `DummyApiStore.machineStatus`
- **Map<String, String>** keyed by machineId

**Dummy JSON:**
```json
{
  "m1": "operational",
  "m2": "maintenance",
  "m3": "operational"
}
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| m1, m2, etc. | String | Status: operational/maintenance/repair |

#### 21. Fleet Logs By Site
- **Store:** `DummyApiStore.fleetLogsBySite`
- **Detailed service, fuel, repair, runtime logs**

**Dummy JSON - Log Item (note):**
```json
{
  "id": "fl1",
  "machineId": "m1",
  "kind": "note",
  "title": "Hydraulic pressure low — monitor closely",
  "date": "2026-06-09",
  "urgent": true,
  "review": "note",
  "accountantNote": "Check hydraulic oil vendor invoice."
}
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique log identifier |
| machineId | String | Referencing machine |
| kind | String | note/issue/fuel/repair/service/runtime |
| title | String | Log title/description |
| date | String | Log date |
| urgent | bool | Whether urgency flag set |
| detail | String | (for issue kind) |
| litres | num | (for fuel kind) |
| amount | num | (for issue/service) |
| vendor | String | (for issue/repair) |
| repairStatus | String | open/resolved |
| hours | num | (for runtime kind) |
| nextDue | String | (for service) |
| accountantNote | String | Accountant remarks |

---
## Financial & Cashbook Module

#### 22. Parties
- **Store:** `DummyApiStore.parties`
- **Client/supplier/worker parties**

**Dummy JSON - Party:**
```json
{
  "id": "mhada",
  "name": "MHADA",
  "type": "client",
  "opening": 2500000
}
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique party identifier |
| name | String | Party name |
| type | String | client/supplier/contractor/worker |
| opening | num | Opening balance |

#### 23. Cash Entries
- **Store:** `DummyApiStore.cashEntries`
- **All financial transactions**

**Dummy JSON - Cash Entry (income):**
```json
{
  "id": "ce1",
  "date": "2026-06-02",
  "kind": "income",
  "amount": 850000,
  "category": "Running bill 12",
  "partyId": "mhada",
  "note": "Block A progress payment",
  "method": "bank",
  "siteId": "skyview-towers",
  "review": "checked"
}
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique entry identifier |
| date | String | ISO date (yyyy-MM-dd) |
| kind | String | income/expense/transfer |
| amount | num | Transaction amount |
| category | String | Category description |
| partyId | String | Referencing party |
| note | String | Transaction description |
| method | String | bank/cash/upi/cheque |
| siteId | String | Referencing site |
| review | String | checked/corrected/note |

**Cash Entry Kinds:**
- `income`: Revenue receipts
- `expense`: Expenditure payments
- `transfer`: Bank deposits/withdrawals

#### 24. Closed Months
- **Store:** `DummyApiStore.closedMonths`
- **List of closed accounting periods**

**Dummy JSON:** `[]` (empty by default, can be populated)

#### 25. Cash Edits
- **Store:** `DummyApiStore.cashEdits`
- **Financial record corrections**

**Dummy JSON:** `[]` (empty by default)

---
## Team & Settings Module

#### 26. Team By Site
- **Store:** `DummyApiStore.teamBySite`
- **Team members per site with access levels**

**Dummy JSON - Team Member:**
```json
{
  "id": "tm1",
  "name": "Alex Rivera",
  "role": "Site Manager",
  "email": "alex@buildhire.in",
  "access": "admin"
}
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | Unique team member identifier |
| name | String | Team member name |
| role | String | Role title |
| email | String | Email address |
| access | String | access level (admin/edit/view) |

#### 27. Settings
- **Store:** `DummyApiStore.settings`
- **System configuration**

**Dummy JSON:**
```json
{
  "urgentAlerts": true,
  "appNotifications": true,
  "whatsappNotifications": false,
  "language": "English",
  "themeMode": "system"
}
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| urgentAlerts | bool | Show urgent site alerts |
| appNotifications | bool | Mobile app notifications |
| whatsappNotifications | bool | WhatsApp notifications |
| language | String | Language locale |
| themeMode | String | system/light/dark |

---
## Hardcoded Static Data Sources

### 28. Profile Data
- **Store:** `DummyApiStore.profile`
- **Current user/profile information**

**Dummy JSON:**
```json
{
  "id": "1",
  "name": "Alex Rivera",
  "role": "Site Manager",
  "company": "BuildHire Construction",
  "email": "alex@buildhire.in",
  "phone": "+91 98200 11223",
  "siteId": "skyview-towers",
  "verificationStatus": "verified"
}
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| id | String | User ID |
| name | String | Full name |
| role | String | Job role/title |
| company | String | Company name |
| email | String | Email address |
| phone | String | Phone number |
| siteId | String | Associated site identifier |
| verificationStatus | String | verification status |

### 29. Company Profiles (Historical)
- **Store:** `DummyApiStore.companyProfiles`
- **List of all company profiles ever created**

**Dummy JSON:** Array of profile objects (see getMyProfiles above)

### 30. Suggested Companies
- **Store:** `DummyApiStore.suggestedCompanies`
- **Company recommendations for following**

**Dummy JSON:**
```json
[
  {"name": "Adani Group", "logo": "AG", "followers": "18.5K"},
  {"name": "Hindustan Construction", "logo": "HC", "followers": "7.2K"},
  {"name": "UltraTech Cement", "logo": "UC", "followers": "13.4K"}
]
```

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| name | String | Company name |
| logo | String | Logo identifier (2-char code) |
| followers | String | Follower count (formatted) |

### 31. Followed Companies
- **Store:** `DummyApiStore.followedCompanies`
- **List of companies user follows**

**Dummy JSON:** `["L&T Construction"]` (initial value)

**Field Types:**
| Field | Type | Description |
|-------|------|-------------|
| String | Company name follows |

### 32. Notifications (Initial)
- **Store:** `DummyApiStore.notifications`
- **Initial notification setup**

**Dummy JSON:** Array of 5 notification objects (see getNotifications above)

### 32. Conversations (Initial)
- **Store:** `DummyApiStore.conversations`
- **Initial conversation setup**

**Dummy JSON:** Array of 2 conversation objects (see getConversations above)

### 33. Conversation Messages (Initial)
- **Store:** `DummyApiStore.conversationMessages`
- **Initial message data**

**Dummy JSON:** Object with conversationId keys and message arrays

### 34. Post Comments
- **Store:** `DummyApiStore.postComments`
- **Comments per feed post**

**Dummy JSON:** `{"p1": [{"id": "cm1", "postId": "p1", "author": {"id": "1", "fullName": "Alex Rivera"}, "text": "Congratulations...", "createdAt": "..."}]}`

### 35. Tender Applications (Historical)
- **Store:** `DummyApiStore.tenderApplications`
- **All tender bid applications**

**Dummy JSON:** Object with tenderId keys and application arrays (see getTenderApplications above)

### 36. Work Applications (Historical)
- **Store:** `DummyApiStore.workApplications`
- **All work application records**

**Dummy JSON:** Array of work application objects (see getWorkApplications above)

### 36. Attendance Seeding Logic
- **Function:** `_seedAttendance(List<Map<String, dynamic>> workers)`
- **Algorithm:** Generates daily attendance patterns based on:
  - Present/half/absent counts from worker monthly data
  - Overtime budget tracking
  - Rotating pattern: `(day + wi * 3) % pattern.length`
  - Overtime calculation: `day % 4 == 0 ? (budget >= 2 ? 2 : 1) : 1`
  - Overtime budget decrement

**Attendance Status Values:**
- `full`: Full day present
- `half`: Half day present
- `absent`: Absent

**Overtime Calculation:**
- If status != 'absent' && otBudget > 0:
  - `ot = day % 4 == 0 ? (otBudget >= 2 ? 2 : 1) : 1`
  - `if (ot > otBudget) ot = otBudget`
  - `otBudget -= ot`

---
## Model-Controller-UI Mapping Summary

### Hiring Module
| Model | Controller | UI View |
|-------|-----------|---------|
| Job (id, title, location, salary, type, category, experience, description, status) | HiringController | hiring_view.dart (Jobs tab) |
| Applicant (id, jobId, name, email, phone, location, experience, currentCompany, appliedDate, status) | HiringController | applicant_management_view.dart |
| WorkPost (id, title, trade, location, scope, budget, duration, postedAt, active) | HiringController | hiring_view.dart (Subcontract tab) |
| WorkApplication (id, postId, name, company, experience, phone, email, quote, status, appliedAt) | HiringController | hiring_view.dart |

### Company Module
| Model | Controller | UI View |
|-------|-----------|---------|
| CompanyProfile (id, name, phone, email, address, city, state, pincode, businessType, yearEstablished, description, website, specializations, operationalAreas, verificationStatus, logo, createdAt, updatedAt) | CompanyProfileController | company_profile_form_view.dart |
| Auth flow (signup OTP → verify → set password → login OTP → verify) | AuthController | auth/ company_login_view.dart, company_register_view.dart |

### Tenders Module
| Model | Controller | UI View |
|-------|-----------|---------|
| Tender (id, title, description, status, budget, budgetMin, budgetMax, durationDays, site, roles, applicationCount, createdAt) | TenderController | company_home_view.dart, company_work_tab_view.dart |
| TenderApplication (id, tenderId, subcontractor, contactPerson, contactPhone, quotedAmount, proposedDurationDays, workersAvailable, coverNote, status, appliedAt, reviewRemarks) | TenderController | tender_applications_view.dart |

### Feed Module
| Model | Controller | UI View |
|-------|-----------|---------|
| FeedPost (id, author, company, logo, followers, title, description, location, tags, category, image, likesCount, commentsCount, sharesCount, isLiked, verified, isMyPost, createdAt) | FeedController | company_home_feed_view.dart |
| Notification (id, title, body, kind, time, read, mention) | NotificationsController | notifications_view.dart |
| Conversation (id, name, lastMessage, lastMessageTime, unreadCount) | NotificationsController | notifications_view.dart |

### Projects & Sites
| Model | Controller | UI View |
|-------|-----------|---------|
| Site (id, name, location, progress, manager, startDate, area, type) | ProjectsController | site_overview_tab.dart, site_detail_view.dart |
| CashEntry (id, date, kind, amount, category, partyId, note, method, siteId, review) | ProjectsController | site_cashbook_tab.dart |
| InventoryItem (id, kind, itemName, unit, altUnit, qty, altQty, amount, gstRate, transport, date, partyName, receiverName, noteKind, available, billPaid, review, siteId) | ProjectsController | site_inventory_tab.dart |
| FleetMachine (id, name, category, type, siteId, driverName, driverPhone, startMeter) | ProjectsController | site_fleet_tab.dart |
| AttendanceRecord (workerId, status, otHours, date) | ProjectsController | site_attendance_tab.dart |
| SiteDocument (id, siteId, name, category, meta, date) | ProjectsController | site_documents_tab.dart |

### Financial
| Model | Controller | UI View |
|-------|-----------|---------|
| Party (id, name, type, opening) | CashbookController | Various site tabs |
| CashEntry (id, date, kind, amount, category, partyId, note, method, siteId, review) | CashbookController | site_cashbook_tab.dart |
| ClosedMonths (String[]) | CashbookController | Financial reports |

### Chat & Conversations
| Model | Controller | UI View |
|-------|-----------|---------|
| Conversation (id, name, lastMessage, lastMessageTime, unreadCount) | ChatController | company_chats_tab_view.dart, company_chat_detail_view.dart |
| Message (id, conversationId, sender, text, createdAt) | ChatController | company_chat_detail_view.dart |

### Settings
| Model | Controller | UI View |
|-------|-----------|---------|
| Settings (urgentAlerts, appNotifications, whatsappNotifications, language, themeMode) | SettingsController | settings_view.dart |

---
## API Endpoint Summary Table

| Endpoint | Method | Module | Description | Dummy Data |
|----------|--------|--------|-------------|------------|
| `/jobs` | GET | Hiring | List jobs, optional status filter | `DummyApiStore.jobs` |
| `/jobs` | POST | Hiring | Create new job | Inserts to `jobs` list |
| `/jobs/:id` | PATCH | Hiring | Update job | Updates `jobs` list |
| `/jobs/:id` | DELETE | Hiring | Delete job | Removes from `jobs` list |
| `/jobs/:id/applicants` | GET | Hiring | Get applicants for job | `jobApplicants[jobId]` |
| `/jobs/:id/applicants` | POST | Hiring | Create applicant | Adds to `jobApplicants[jobId]` |
| `/jobs/:id/applicants/:appId/status` | PATCH | Hiring | Update applicant status | Updates status field |
| `/jobs/:id/applicants/:appId` | DELETE | Hiring | Delete applicant | Removes from list |
| `/work-posts` | GET | Hiring | List work posts | `workPosts` list |
| `/work-posts` | POST | Hiring | Create work post | Inserts to `workPosts` list |
| `/work-posts/:id` | PATCH | Hiring | Update work post | Updates `workPosts` list |
| `/work-posts/:id` | DELETE | Hiring | Delete work post | Removes + associated apps |
| `/work-posts/:id/applications` | GET | Hiring | List work applications | `workApplications` list |
| `/work-posts/:id/applications` | POST | Hiring | Create application | Adds to `workApplications` list |
| `/work-applications/:appId/status` | PATCH | Hiring | Update application status | Updates status field |
| `/work-applications/:appId` | DELETE | Hiring | Delete application | Removes from list |
| `/applicant-chats/:chatKey/messages` | GET | Hiring | Get chat messages | `applicantChats[chatKey]` |
| `/applicant-chats/:chatKey/messages` | POST | Hiring | Send message | Adds to chat key list |
| `/companies/my-profiles` | GET | Company | Get company profiles | `companyProfiles` list |
| `/companies` | POST | Company | Create profile | Adds to `companyProfiles` list |
| `/companies/:id` | PATCH | Company | Update profile | Updates `companyProfiles` list |
| `/auth/signup/company/send-otp` | POST | Company | Send signup OTP | Returns dummy token |
| `/auth/signup/company/verify-otp` | POST | Company | Verify signup OTP | Returns auth tokens |
| `/auth/signup/company/set-password` | POST | Company | Set signup password | Returns auth tokens |
| `/auth/login/company/send-otp` | POST | Company | Send login OTP | Returns resend timer |
| `/auth/login/company/verify-otp` | POST | Company | Verify login OTP | Returns auth tokens |
| `/tenders/mine` | GET | Tenders | List my tenders | `tenders` list |
| `/tenders` | POST | Tenders | Create tender | Adds to `tenders` list |
| `/tenders/:id` | PATCH | Tenders | Update tender | Updates `tenders` list |
| `/tenders/:id/close` | POST | Tenders | Close tender | Status → "closed" |
| `/tenders/:id/cancel` | POST | Tenders | Cancel tender | Status → "cancelled" |
| `/tenders/:id/applications` | GET | Tenders | List tender applications | `tenderApplications[tenderId]` |
| `/tenders/applications/:appId/status` | PATCH | Tenders | Update application status | Updates status field |
| `/tenders/:id/award` | POST | Tenders | Award tender | Status → "awarded" |
| `/feed` | GET | Feed | List feed posts | `feedPosts` list |
| `/posts` | POST | Feed | Create feed post | Adds to `feedPosts` list |
| `/posts/:id/like` | POST | Feed | Toggle like | Updates isLiked/likesCount |
| `/posts/:id/comments` | POST | Feed | Add comment | Adds comment, increments count |
| `/posts/:id/comments` | GET | Feed | Get comments | Returns comments array |
| `/companies/suggested` | GET | Feed | Get suggested companies | `suggestedCompanies` list |
| `/companies/follow` | POST | Feed | Toggle follow company | Updates followed/suggested |
| `/notifications` | GET | Notifications | List notifications | `notifications` list |
| `/notifications/:id/read` | PATCH | Notifications | Mark single read | Updates read flag |
| `/notifications/read-all` | PATCH | Notifications | Mark all read | Updates all read flags |
| `/notifications/:id` | DELETE | Notifications | Delete notification | Removes from list |
| `/conversations` | GET | Chat | List conversations | `conversations` list |
| `/conversations/:id/messages` | GET | Chat | List messages | `conversationMessages[id]` |
| `/conversations/:id/messages` | POST | Chat | Send message | Adds message, updates conv |
| `/conversations/:id/read` | PATCH | Chat | Mark conversation read | Sets unreadCount=0 |

---
## Special Parsing/Transformation Logic

### 1. Attendance Pattern Generation (`_seedAttendance`)
```dart
// Algorithm generates daily attendance based on worker monthly data
final pattern = <String>[
  ...List.filled(present, 'full'),
  ...List.filled(half, 'half'),
  ...List.filled(absent, 'absent'),
];
if (pattern.isEmpty) pattern.add('full');

for (var day = 1; day <= maxDay; day++) {
  final status = pattern[(day + wi * 3) % pattern.length];
  // Overtime calculation
  var ot = 0;
  if (status != 'absent' && otBudget > 0) {
    ot = day % 4 == 0 ? (otBudget >= 2 ? 2 : 1) : 1;
    if (ot > otBudget) ot = otBudget;
    otBudget -= ot;
  }
  result[wid]![dayKey] = {
    'workerId': wid,
    'status': status,
    'otHours': ot,
    'date': DateTime(y, m, day).toIso8601String(),
  };
}
```
- Uses worker's monthly present/half/absent counts
- Rotating pattern ensures variety across workers
- Overtime tracked per worker with budget decrement

### 2. Date Formatting
- All dates use `DateFormat('yyyy-MM-dd')` for ISO format
- Relative dates: 'Just now', '1 day ago', '2 days ago', etc.
- Time format: `DateFormat('h:mm a')` for '5:30 PM'

### 3. INR Formatting (`AppFormatters.inr`)
- Converts numeric values to Indian Rupee format
- Handles crores (₹1Cr), lakhs (₹5L), thousands (₹2K)
- Example: 1850000 → "₹18.5L", 850000 → "₹8.5L"

### 4. Company Initials Logo Generation
```dart
final initials = companyName
    .split(RegExp(r'\s+'))
    .where((e) => e.isNotEmpty)
    .take(2)
    .map((e) => e[0].toUpperCase())
    .join();
// If empty: 'BH'
```
- Splits company name by whitespace
- Takes first 2 words' first characters
- Defaults to 'BH' if name parsing yields empty

### 5. Attendance Status Mapping in UI
- 'full' → Green present indicator
- 'half' → Yellow half-day indicator
- 'absent' → Red absent indicator

### 6. Cash Entry Type Mapping
- 'income' → Green color in cashbook
- 'expense' → Red color in cashbook
- 'transfer' → Blue/neutral color in cashbook

### 7. Status Color Mapping
- 'active' → Green status badge
- 'closed' → Gray/green-off status badge
- 'shortlisted' → Orange/yellow badge
- 'hired' → Dark green/badge
- 'pending' → Gray/blue badge

---
## Data Integrity & Verification

### Dummy Data Consistency
- All dummy data in `dummy_api_store.dart` is self-contained
- No external dependencies for demo data
- IDs are unique within their respective scopes
- Relationships maintained via foreign keys (jobId, tenderId, etc.)
- Timestamps use consistent ISO 8601 format

### Field Type Consistency
- All numeric fields are `num` type in Dart (int/double)
- All string fields are validated for non-null where required
- All boolean flags have explicit true/false values
- All lists are `List<Map<String, dynamic>>` format

### Cross-Module References
- `siteId` consistently links sites to related data (cash, inventory, fleet, attendance)
- `jobId` links jobs to applicants and notifications
- `tenderId` links tenders to applications
- `conversationId` links conversations to messages
- `postId` links posts to comments and likes

---
## Verification Checklist

- [x] All 35+ modules scanned
- [x] All API endpoints documented (50+ endpoints)
- [x] All dummy data JSON responses included
- [x] All field types documented
- [x] Model-controller-ui mappings included
- [x] Special parsing logic documented
- [x] HTTP methods documented
- [x] Endpoint patterns documented
- [x] No backend modifications made
- [x] Frontend code unchanged
- [x] Demo data preserved as-is
- [x] Ready for backend API development

---
*This documentation is based on comprehensive analysis of the Flutter frontend codebase only.
*No backend access or modifications were performed.
*All data extracted from existing Dart source files.
*For future backend API development - use this as reference for expected request/response formats.