# SPMS – Student Project Management System

A web application for managing student projects end to end: faculty allocate projects to students, assign and track tasks, record scores and grades, and view dashboards of progress.

The solution has two separate applications:

| Part | Folder | Type | Default URL |
| ---- | ------ | ---- | ----------- |
| **Backend** | `Frontend API/` | ASP.NET Core Web API (JWT secured) | `http://localhost:5172` |
| **Frontend** | `Frontend/Frontend/` | ASP.NET Core MVC (Razor views) | `http://localhost:5062` |

The MVC frontend has no database access of its own. It calls the Web API over HTTP and sends the logged-in user's JWT as a Bearer token on every request.

---

## Features

- **JWT authentication** with role-based authorization (`Admin`, `SuperAdmin`, `Faculty`, `ProjectGuide`, `Student`)
- **User management**: users, user types, roles and user-role mapping
- **Project master**: create and maintain the list of projects
- **Project allocation**: assign a project to a student under a faculty guide, with start/end dates, task counts, progress % and overall grade
- **Task tracking**: status, priority, assigned/earned score, progress %, due date, follow-up date, faculty and student remarks
- **Lookup masters**: task statuses and task priorities (with CSS badge classes for the UI)
- **Dashboard** with 29 summary endpoints: totals, task status/priority summary, faculty workload, top/bottom students, overdue tasks, upcoming follow-ups, grade distribution, monthly completion, role statistics and more
- **File upload service** (15 MB multipart limit) for profile pictures and attachments
- **FluentValidation** on every entity and a uniform `APIResponse<T>` response wrapper
- **Scalar** interactive API documentation (Development mode)

---

## Tech Stack

- .NET 10 / ASP.NET Core (Web API + MVC)
- Entity Framework Core 10 (Code First, SQL Server)
- JWT Bearer authentication
- FluentValidation 12
- OpenAPI + Scalar
- Razor views, Bootstrap, Font Awesome 6
- Newtonsoft.Json (frontend)

---

## Project Structure

```
SPMS/
├── Frontend API/                 # Backend (Web API)
│   ├── Controllers/              # User, Role, Usertype, UserRole, ProjectMaster,
│   │                             # ProjectAllocation, Task, Taskstatus, TaskPriority, Dashboard
│   ├── Model/                    # EF Core entities
│   ├── DTOs/                     # Request/response DTOs
│   ├── Validators/               # FluentValidation validators
│   ├── Services/TokenService.cs  # JWT generation + file upload service
│   ├── Common/                   # APIResponse<T>, CurrentUser helper
│   ├── Data/AppDbContext.cs      # DbSets, unique indexes, relationships
│   ├── Migrations/               # EF Core migrations
│   ├── JWT_Authentication.md     # Notes on how JWT is set up
│   ├── SPM_DB_Design.pdf         # Database design
│   └── appsettings.json          # Connection string + JWT settings
├── Frontend/Frontend/            # Frontend (MVC)
│   ├── Controllers/              # Account, Home and one controller per module
│   ├── Views/                    # Razor views (Index / AddEdit per module)
│   ├── Models/                   # View models
│   ├── Services/AuthHeaderHandler.cs     # Attaches JWT to API calls
│   ├── Filters/LoginRedirectAttribute.cs # Redirects to login when no session
│   └── appsettings.Development.json      # ApiBaseUrl
└── seed_spms_data.sql            # Sample data script
```

---

## Database Design

Tables: `Usertypes`, `Roles`, `Users`, `UserRoles`, `ProjectMasters`, `ProjectAllocations`, `Taskstatuses`, `TaskPriorities`, `Tasks`.

Relationships:

- `Users` → `Usertypes` (many-to-one)
- `UserRoles` links `Users` and `Roles` (many-to-many)
- `ProjectAllocations` links a `ProjectMaster`, a student (`User`) and a faculty (`User`)
- `Tasks` belong to a `ProjectAllocation` and reference a `Taskstatus` and a `TaskPriority`

Unique constraints: user email, role name, usertype name, project title, task status name, task priority name, task title, and the (`RoleId`, `UserId`) pair. All foreign keys use `Restrict` on delete.

See `Frontend API/SPM_DB_Design.pdf` for the diagram.

---

## Prerequisites

- [.NET 10 SDK](https://dotnet.microsoft.com/download)
- SQL Server or SQL Server Express
- Visual Studio 2022+ or VS Code
- EF Core CLI: `dotnet tool install --global dotnet-ef`

---

## Getting Started

### 1. Configure the database connection

Edit `Frontend API/appsettings.json` and point the connection string at your own SQL Server instance:

```json
"ConnectionStrings": {
  "DefaultConnection": "Server=YOUR_SERVER\\SQLEXPRESS;Database=SPMS;Trusted_Connection=true;TrustServerCertificate=true"
}
```

### 2. Create the database

```bash
cd "Frontend API"
dotnet ef database update
```

This applies the migrations and creates the `SPMS` database with all tables.

### 3. Load sample data (optional)

Run `seed_spms_data.sql` in SSMS, or:

```bash
sqlcmd -S YOUR_SERVER\SQLEXPRESS -d SPMS -E -i seed_spms_data.sql
```

It inserts 5 user types, 5 roles, 6 users, 5 projects, 5 allocations, task statuses, task priorities and sample tasks.

The seed data has **no Admin user**, and the User, Role and Usertype screens need one. Create one with:

```sql
INSERT INTO Users (FullName, Usercode, Email, Password, UsertypeId, MobileNumber, ProfilePicture, IsActive, IsDeleted)
SELECT 'System Admin', 'ADM001', 'admin@example.com', 'Admin@123', UsertypeId, '9999999999', '', 1, 0
FROM Usertypes WHERE UsertypeName = 'Admin';
```

Seeded sample logins (password `Passw0rd!`): `neha.verma@example.com` (Faculty), `aarav.sharma@example.com` (Student).

### 4. Run the API

```bash
cd "Frontend API"
dotnet run
```

- API: `http://localhost:5172`
- Interactive docs (Scalar): `http://localhost:5172/scalar/v1` (the root URL redirects there in Development)

### 5. Run the frontend

Check that `Frontend/Frontend/appsettings.Development.json` points to the API:

```json
"ApiBaseUrl": "http://localhost:5172/api/"
```

Then:

```bash
cd Frontend/Frontend
dotnet run
```

Open `http://localhost:5062` and log in. Start the **API first**, then the frontend.

---

## Authentication and Roles

1. `POST /api/User/login` with `{ "email": "...", "password": "..." }` returns a JWT (valid for 480 minutes by default).
2. The token carries the user's id, name, email, their **Usertype** (`Admin` / `Faculty` / `Student`) and any roles from the `UserRoles` table as role claims.
3. Send it on every request: `Authorization: Bearer <token>`. In Scalar, paste the token once in the Authentication block.

Access summary:

| Module | Read | Create / Update / Delete |
| ------ | ---- | ------------------------ |
| User, Role, Usertype, UserRole | Admin, SuperAdmin | Admin, SuperAdmin |
| TaskStatus, TaskPriority | Any logged-in user | Admin, SuperAdmin |
| ProjectMaster, ProjectAllocation | Any logged-in user | Admin, SuperAdmin, Faculty, ProjectGuide |
| Task | Any logged-in user | Create and Delete: Admin, SuperAdmin, Faculty, ProjectGuide. Update: the same roles plus Student |
| Dashboard | Any logged-in user | n/a |

---

## API Overview

Every controller follows the same REST pattern under `/api/{Controller}`:

| Method | Route | Purpose |
| ------ | ----- | ------- |
| GET | `/api/{Controller}` | List all |
| GET | `/api/{Controller}/{id}` | Get one |
| POST | `/api/{Controller}` | Create |
| PUT | `/api/{Controller}/{id}` | Update |
| DELETE | `/api/{Controller}/{id}` | Delete |

Controllers: `User`, `Role`, `Usertype`, `UserRole`, `ProjectMaster`, `ProjectAllocation`, `Task`, `Taskstatus`, `TaskPriority`.

Extra endpoints:

- `POST /api/User/login` (anonymous)
- `GET /api/Dashboard/...` with these routes: `Counts`, `Summary`, `TotalStudents`, `TotalFaculty`, `TotalProjects`, `TaskStatusSummary`, `PrioritySummary`, `FacultyWorkload`, `StudentTasks`, `TopStudents`, `BottomStudents`, `OverdueTasks`, `UpcomingFollowUps`, `GradeDistribution`, `MonthlyCompletion`, `RoleWiseActiveUserCount`, `UsersByRole`, `RolesWithMoreThanTenUsers`, `RoleStatistics`, `UpcomingDueTasks`, `ProjectTaskSummary`, `ProjectScoreSummary`, `TopProjectsByScore`, `FacultyStatistics`, `StudentTaskStatistics`, `OverdueProjects`, `MonthlyCompletedTaskCount`, `FacultyRankingsByProgress`, `ProjectTaskStatistics`

All responses use this shape:

```json
{
  "success": true,
  "message": "Login successful.",
  "data": {},
  "errors": null
}
```

---

## Known Limitations and Security Notes

This is an academic project, so before any real deployment:

- **Passwords are stored and compared in plain text.** Switch to hashing (e.g. ASP.NET Core `PasswordHasher` or BCrypt).
- **The JWT signing key is committed in `appsettings.json`.** Move it to user secrets or environment variables and generate a new key.
- The frontend enables an **allow-all CORS policy**; restrict it to known origins.
- The Register and Forgot Password pages exist as views only and have no backend flow yet.
- The connection string is machine-specific and must be changed per environment.

---

## Author

Bhaumik – B.Tech CSE, Darshan Institute of Engineering & Technology
