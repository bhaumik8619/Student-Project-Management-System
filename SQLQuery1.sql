Create Database SPMS

SELECT * from Roles
SELECT * from Users
SELECT * from Usertypes
SELECT * from UserRoles
SELECT * from TaskPriorities
SELECT * from Taskstatuses
SELECT * from Tasks
SELECT * from ProjectAllocations
SELECT * from ProjectMasters


USE SPMS;
GO

-- 1. Usertypes
INSERT INTO Usertypes (UsertypeName, Description)
SELECT v.UsertypeName, v.Description
FROM (VALUES
    ('Admin', 'System administrator'),
    ('Faculty', 'Project guide/mentor'),
    ('Student', 'Enrolled student'),
    ('Coordinator', 'Program coordinator'),
    ('Guest', 'Read-only guest access')
) AS v(UsertypeName, Description)
WHERE NOT EXISTS (SELECT 1 FROM Usertypes u WHERE u.UsertypeName = v.UsertypeName);
GO

-- 2. Roles
INSERT INTO Roles (RoleName, Description)
SELECT v.RoleName, v.Description
FROM (VALUES
    ('SuperAdmin', 'Full system access'),
    ('ProjectGuide', 'Manages allocated projects'),
    ('Student', 'Views and updates own tasks'),
    ('Reviewer', 'Reviews task submissions'),
    ('Viewer', 'Read-only role')
) AS v(RoleName, Description)
WHERE NOT EXISTS (SELECT 1 FROM Roles r WHERE r.RoleName = v.RoleName);
GO

-- 3. Users (looks up UsertypeId by name, skips existing emails)
INSERT INTO Users (FullName, Usercode, Email, Password, UsertypeId, MobileNumber, ProfilePicture, isActive, IsDeleted)
SELECT v.FullName, v.Usercode, v.Email, v.Password,
       (SELECT UsertypeId FROM Usertypes WHERE UsertypeName = v.TypeName),
       v.MobileNumber, '', 1, 0
FROM (VALUES
    ('Aarav Sharma', 'STU001', 'aarav.sharma@example.com', 'Passw0rd!', 'Student', '9998887771'),
    ('Diya Patel', 'STU002', 'diya.patel@example.com', 'Passw0rd!', 'Student', '9998887772'),
    ('Kabir Mehta', 'STU003', 'kabir.mehta@example.com', 'Passw0rd!', 'Student', '9998887773'),
    ('Dr. Neha Verma', 'FAC001', 'neha.verma@example.com', 'Passw0rd!', 'Faculty', '9998887774'),
    ('Prof. Rohan Iyer', 'FAC002', 'rohan.iyer@example.com', 'Passw0rd!', 'Faculty', '9998887775'),
    ('Ishita Rao', 'STU004', 'ishita.rao@example.com', 'Passw0rd!', 'Student', '9998887776')
) AS v(FullName, Usercode, Email, Password, TypeName, MobileNumber)
WHERE NOT EXISTS (SELECT 1 FROM Users u WHERE u.Email = v.Email);
GO

-- 4. UserRoles (looks up UserId/RoleId by their unique names)
INSERT INTO UserRoles (UserId, RoleId)
SELECT u.UserId, r.RoleId
FROM (VALUES
    ('aarav.sharma@example.com', 'Student'),
    ('diya.patel@example.com', 'Student'),
    ('kabir.mehta@example.com', 'Student'),
    ('ishita.rao@example.com', 'Student'),
    ('neha.verma@example.com', 'ProjectGuide'),
    ('rohan.iyer@example.com', 'ProjectGuide')
) AS v(Email, RoleName)
JOIN Users u ON u.Email = v.Email
JOIN Roles r ON r.RoleName = v.RoleName
WHERE NOT EXISTS (SELECT 1 FROM UserRoles ur WHERE ur.UserId = u.UserId AND ur.RoleId = r.RoleId);
GO

-- 5. ProjectMasters
INSERT INTO ProjectMasters (ProjectTitle, Description)
SELECT v.ProjectTitle, v.Description
FROM (VALUES
    ('Smart Attendance System', 'Face-recognition based attendance tracker'),
    ('E-Learning Portal', 'Web portal for online course delivery'),
    ('Inventory Management System', 'Tracks stock levels across warehouses'),
    ('Hospital Appointment App', 'Mobile app for booking doctor appointments'),
    ('Campus Placement Tracker', 'Tracks student placement drives and offers')
) AS v(ProjectTitle, Description)
WHERE NOT EXISTS (SELECT 1 FROM ProjectMasters p WHERE p.ProjectTitle = v.ProjectTitle);
GO

-- 6. ProjectAllocations (looks up ProjectID/StudentID/FacultyID by name/email)
INSERT INTO ProjectAllocations (ProjectID, StudentID, FacultyID, AssignedDate, ProjectStartDate, ProjectEndDate, TotalTasksGiven, TotalCompletedTasks, ProgressPercentage, OverAllGrade)
SELECT pm.ProjectID, s.UserId, f.UserId, GETDATE(), v.StartDate, v.EndDate, v.TasksGiven, v.TasksDone, v.Progress, v.Grade
FROM (VALUES
    ('Smart Attendance System', 'aarav.sharma@example.com', 'neha.verma@example.com', '2026-01-10', '2026-04-10', 8, 3, 37.5, 'B'),
    ('E-Learning Portal', 'diya.patel@example.com', 'neha.verma@example.com', '2026-01-15', '2026-04-15', 10, 6, 60.0, 'A'),
    ('Inventory Management System', 'kabir.mehta@example.com', 'rohan.iyer@example.com', '2026-02-01', '2026-05-01', 6, 2, 33.3, 'C'),
    ('Hospital Appointment App', 'ishita.rao@example.com', 'rohan.iyer@example.com', '2026-02-10', '2026-05-10', 7, 7, 100.0, 'A'),
    ('Campus Placement Tracker', 'aarav.sharma@example.com', 'neha.verma@example.com', '2026-03-01', '2026-06-01', 5, 1, 20.0, NULL)
) AS v(ProjectTitle, StudentEmail, FacultyEmail, StartDate, EndDate, TasksGiven, TasksDone, Progress, Grade)
JOIN ProjectMasters pm ON pm.ProjectTitle = v.ProjectTitle
JOIN Users s ON s.Email = v.StudentEmail
JOIN Users f ON f.Email = v.FacultyEmail
WHERE NOT EXISTS (SELECT 1 FROM ProjectAllocations pa WHERE pa.ProjectID = pm.ProjectID AND pa.StudentID = s.UserId);
GO

-- 7. Taskstatuses
INSERT INTO Taskstatuses (TaskStatusName, TaskStatusCssClass)
SELECT v.Name, v.Css
FROM (VALUES
    ('Pending', 'badge-secondary'),
    ('InProgress', 'badge-warning'),
    ('Completed', 'badge-success')
) AS v(Name, Css)
WHERE NOT EXISTS (SELECT 1 FROM Taskstatuses t WHERE t.TaskStatusName = v.Name);
GO

-- 8. TaskPriorities
INSERT INTO TaskPriorities (TaskPriorityName, TaskPriorityCssClass)
SELECT v.Name, v.Css
FROM (VALUES
    ('Low', 'badge-info'),
    ('High', 'badge-danger')
) AS v(Name, Css)
WHERE NOT EXISTS (SELECT 1 FROM TaskPriorities t WHERE t.TaskPriorityName = v.Name);
GO

-- 9. Tasks (looks up ProjectAllocationID via project+student, status/priority by name)
INSERT INTO Tasks (ProjectAllocationID, TaskTitle, TaskDescription, TaskStatusID, TaskPriorityID, AssignedScore, EarnedScore, ProgressPercentage, TaskAssignedDate, TaskStartDate, TaskDueDate, TaskCompletedDate, FacultyRemarks, StudentRemarks)
SELECT pa.ProjectAllocationID, v.TaskTitle, v.TaskDescription, ts.TaskStatusID, tp.TaskPriorityID,
       v.AssignedScore, v.EarnedScore, v.Progress, GETDATE(), v.StartDate, v.DueDate, v.CompletedDate, v.FacultyRemarks, v.StudentRemarks
FROM (VALUES
    ('Smart Attendance System', 'aarav.sharma@example.com', 'Design DB schema', 'Create ER diagram and tables', 'Completed', 'High', 10, 9, 100, '2026-01-12', '2026-01-20', '2026-01-19', 'Well structured', 'Done'),
    ('E-Learning Portal', 'diya.patel@example.com', 'Build login module', 'Implement authentication flow', 'InProgress', 'High', 10, NULL, 50, '2026-01-18', '2026-01-28', NULL, NULL, NULL),
    ('Inventory Management System', 'kabir.mehta@example.com', 'Setup CI pipeline', 'Configure GitHub Actions build', 'Pending', 'Low', 5, NULL, 0, NULL, '2026-02-15', NULL, NULL, NULL),
    ('Hospital Appointment App', 'ishita.rao@example.com', 'Write unit tests', 'Cover controller and service layers', 'Completed', 'High', 10, 10, 100, NULL, NULL, '2026-02-25', NULL, NULL),
    ('Campus Placement Tracker', 'aarav.sharma@example.com', 'Prepare demo presentation', 'Slides for final review', 'Pending', 'Low', 5, NULL, 0, NULL, '2026-03-20', NULL, NULL, NULL),
    ('Smart Attendance System', 'aarav.sharma@example.com', 'Deploy to staging', 'Push build to staging server', 'InProgress', 'High', 8, NULL, 40, '2026-01-25', '2026-02-01', NULL, NULL, NULL)
) AS v(ProjectTitle, StudentEmail, TaskTitle, TaskDescription, StatusName, PriorityName, AssignedScore, EarnedScore, Progress, StartDate, DueDate, CompletedDate, FacultyRemarks, StudentRemarks)
JOIN ProjectMasters pm ON pm.ProjectTitle = v.ProjectTitle
JOIN Users s ON s.Email = v.StudentEmail
JOIN ProjectAllocations pa ON pa.ProjectID = pm.ProjectID AND pa.StudentID = s.UserId
JOIN Taskstatuses ts ON ts.TaskStatusName = v.StatusName
JOIN TaskPriorities tp ON tp.TaskPriorityName = v.PriorityName
WHERE NOT EXISTS (SELECT 1 FROM Tasks t WHERE t.TaskTitle = v.TaskTitle);
GO