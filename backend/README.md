# Skinova Backend API (Node.js + Express + MongoDB)

Complete REST API backend engineered for every screen and workflow in the `Skinova-master` Flutter application.

## Folder Structure

```text
backend/
├── server.js                  # Main entry point (Express app, MongoDB connection, port creation)
├── config/
│   └── db.js                  # Mongoose MongoDB connection helper
├── routes/
│   └── route.js               # All API routes organized by Flutter app section
├── controllers/
│   ├── authController.js      # Register, Login, Forgot/Reset/Change Password, Logout
│   ├── homeController.js      # Home Dashboard (greeting, recent scan, daily tip, counts)
│   ├── scanController.js      # Image Quality Check, AI Scan Analysis, History CRUD, Compare Scans
│   ├── doctorController.js    # Doctors directory, search, details, time slots
│   ├── appointmentController.js # Book, list, reschedule, cancel appointments
│   ├── educationController.js # ABCDE guide, Sun Protection, Conditions, FAQs, Daily Tip
│   ├── profileController.js   # Profile edit, notification prefs, privacy settings, export, delete account
│   ├── notificationController.js # Notifications list, read, delete
│   └── feedbackController.js  # Feedback, rating & support requests
├── models/
│   ├── User.js
│   ├── Assessment.js
│   ├── Doctor.js
│   ├── Appointment.js
│   ├── Education.js
│   ├── Notification.js
│   └── Feedback.js
├── middleware/
│   ├── authMiddleware.js      # JWT protect & optionalAuth (guest Explore mode)
│   ├── uploadMiddleware.js    # Multer image upload handler (/uploads)
│   └── errorMiddleware.js     # 404 & global error handler
├── utils/
│   └── aiScreeningService.js  # Quality validation, AI triage engine (pluggable EfficientNet/Grad-CAM)
└── seed/
    └── seedData.js            # Default Doctors & Skin Education content
```

## Quick Start

1. Install dependencies:
   ```bash
   cd backend
   npm install
   ```
2. Configure `.env` (already created from `.env.example`):
   ```env
   PORT=5000
   MONGO_URI=mongodb://127.0.0.1:27017/skinova
   JWT_SECRET=your_secret_key
   JWT_EXPIRES_IN=7d
   AI_SERVICE_URL=
   ```
3. Make sure MongoDB is running locally (or point `MONGO_URI` to MongoDB Atlas).
4. Start the server using `node server.js`:
   ```bash
   cd backend
   node server.js
   ```
   On startup, default dermatologists and skin education items are automatically seeded if those collections are empty. You can also run `node seed/seedData.js` manually.

## Flutter Base URL Notes

- Android Emulator: `http://10.0.2.2:5000/api`
- iOS Simulator / Desktop / Web: `http://localhost:5000/api`
- Physical Device on same Wi-Fi: `http://<YOUR_PC_LAN_IP>:5000/api`
- Send `Authorization: Bearer <token>` header for authenticated routes.

## API Endpoints by Flutter Screen

### Auth (`Login`, `Register`, `ResetPassword`)
| Method | Endpoint | Auth | Description |
| --- | --- | --- | --- |
| POST | `/api/auth/register` | Public | Register (`fullName`, `email`, `password`, `confirmPassword`, `agreedToDisclaimer: true`) |
| POST | `/api/auth/login` | Public | Sign in (`email`, `password`) -> returns JWT `token` & `user` |
| POST | `/api/auth/forgot-password` | Public | Request 15-minute reset token (`email`) |
| POST | `/api/auth/reset-password` | Public | Reset password (`token`, `newPassword`, `confirmPassword`) |
| PUT | `/api/auth/change-password` | Bearer | Change password (`currentPassword`, `newPassword`, `confirmPassword`) |
| POST | `/api/auth/logout` | Bearer | Sign out |

### Home (`HomePage`)
| Method | Endpoint | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/home/dashboard` | Optional | Greeting, user info, unread notifications count, latest assessment, daily SPF tip |
| GET | `/api/notifications` | Bearer | List user notifications |
| PATCH | `/api/notifications/:id/read` | Bearer | Mark notification read |
| PATCH | `/api/notifications/read-all` | Bearer | Mark all notifications read |
| DELETE | `/api/notifications/:id` | Bearer | Delete a notification |

### Scan, AI Results, History & Compare (`Scan`, `Results`, `History`, `CompareScans`)
| Method | Endpoint | Auth | Description |
| --- | --- | --- | --- |
| POST | `/api/scans/quality-check` | Bearer | Multipart `image` quality check (Lighting, Clarity, Framing) |
| POST | `/api/scans/analyze` | Bearer | Multipart `image` + optional `location`, `notes` -> saves AI Assessment + Grad-CAM |
| GET | `/api/assessments` | Bearer | List saved assessments (`?riskLevel=&location=&bookmarked=true`) |
| GET | `/api/assessments/recent` | Bearer | Get latest assessment |
| GET | `/api/assessments/:id` | Bearer | Get full assessment details |
| PATCH | `/api/assessments/:id` | Bearer | Update `location`, `notes`, or `title` |
| PATCH | `/api/assessments/:id/bookmark` | Bearer | Toggle bookmark on Results screen |
| DELETE | `/api/assessments/:id` | Bearer | Delete assessment & uploaded scan image |
| POST / GET | `/api/scans/compare` | Bearer | Compare two assessments (`previousAssessmentId`, `currentAssessmentId`) or auto-pick latest two |

### Doctors & Appointments (`Doctors`, `Appointment`)
| Method | Endpoint | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/doctors` | Public | List dermatologists & clinics (`?q=&category=&city=&visitType=`) |
| GET | `/api/doctors/:id` | Public | Get doctor details |
| GET | `/api/doctors/:id/slots` | Public | Get available time slots (`?date=YYYY-MM-DD`) |
| POST | `/api/doctors` | Bearer | Create doctor/clinic record |
| PUT | `/api/doctors/:id` | Bearer | Update doctor/clinic record |
| DELETE | `/api/doctors/:id` | Bearer | Remove doctor/clinic record |
| POST | `/api/appointments` | Bearer | Book appointment (`doctorId`, `visitType`, `appointmentDate`, `timeSlot`, `shareAiReport`, `assessmentId`) |
| GET | `/api/appointments` | Bearer | List user appointments (`?status=`) |
| GET | `/api/appointments/:id` | Bearer | Get single appointment |
| PATCH | `/api/appointments/:id` | Bearer | Reschedule or update appointment |
| PATCH | `/api/appointments/:id/cancel` | Bearer | Cancel appointment |

### Skin Education (`Learn`)
| Method | Endpoint | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/education` | Public | Returns `abcdeGuide`, `sunProtection`, `conditions`, `faqs` (`?section=`) |
| GET | `/api/education/daily-tip` | Public | Returns featured daily skin health tip |
| POST | `/api/education` | Bearer | Add education entry |

### Profile, Settings & Feedback (`Profile`)
| Method | Endpoint | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/profile` | Bearer | Get user profile, notification prefs, privacy settings, and stats |
| PUT | `/api/profile` | Bearer | Update `fullName`, `email`, `phone`, `avatarUrl` |
| PATCH | `/api/profile/notifications` | Bearer | Toggle `assessmentNotification`, `followupReminder` |
| PATCH | `/api/profile/privacy` | Bearer | Update privacy & data settings |
| GET | `/api/profile/export` | Bearer | Export user profile, assessments, appointments, and feedback |
| DELETE | `/api/profile` | Bearer | Permanently delete account & cascade all associated data |
| POST | `/api/feedback` | Bearer | Submit feedback, rating (`1-5`), or support message |
| GET | `/api/feedback` | Bearer | List user's submitted feedback/support messages |
