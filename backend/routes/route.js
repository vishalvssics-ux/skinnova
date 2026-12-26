const express = require("express");
const router = express.Router();

const { protect, optionalAuth } = require("../middleware/authMiddleware");
const { uploadScanImage } = require("../middleware/uploadMiddleware");

const authController = require("../controllers/authController");
const homeController = require("../controllers/homeController");
const scanController = require("../controllers/scanController");
const doctorController = require("../controllers/doctorController");
const appointmentController = require("../controllers/appointmentController");
const educationController = require("../controllers/educationController");
const profileController = require("../controllers/profileController");
const notificationController = require("../controllers/notificationController");
const feedbackController = require("../controllers/feedbackController");

// ============================================================================
// HEALTH CHECK
// ============================================================================
router.get("/health", (_req, res) => {
  res.status(200).json({
    success: true,
    service: "Skinova Backend API",
    status: "ok",
    timestamp: new Date().toISOString(),
  });
});

// ============================================================================
// 1. AUTHENTICATION & PASSWORD RECOVERY (Login, Register, ResetPassword)
// ============================================================================
router.post("/auth/register", authController.register);
router.post("/auth/login", authController.login);
router.post("/auth/forgot-password", authController.forgotPassword);
router.post("/auth/reset-password", authController.resetPassword);
router.put("/auth/change-password", protect, authController.changePassword);
router.post("/auth/logout", protect, authController.logout);

// ============================================================================
// 2. HOME DASHBOARD (HomePage — supports Explore app guest & authenticated)
// ============================================================================
router.get("/home/dashboard", optionalAuth, homeController.getHomeDashboard);

// ============================================================================
// 3. SKIN SCAN, AI RESULTS, HISTORY & COMPARE SCANS
//    (Scan, Results, History, CompareScans)
// ============================================================================
router.post(
  "/scans/quality-check",
  protect,
  uploadScanImage.single("image"),
  scanController.checkImageQuality
);
router.post(
  "/scans/analyze",
  protect,
  uploadScanImage.single("image"),
  scanController.analyzeScan
);
router.get("/scans/compare", protect, scanController.compareScans);
router.post("/scans/compare", protect, scanController.compareScans);

router.get("/assessments", protect, scanController.getAssessments);
router.get("/assessments/recent", protect, scanController.getRecentAssessment);
router.get("/assessments/:id", protect, scanController.getAssessmentById);
router.patch("/assessments/:id", protect, scanController.updateAssessment);
router.patch(
  "/assessments/:id/bookmark",
  protect,
  scanController.toggleBookmark
);
router.delete("/assessments/:id", protect, scanController.deleteAssessment);

// ============================================================================
// 4. DOCTORS & CLINICS DIRECTORY (Doctors)
// ============================================================================
router.get("/doctors", doctorController.getDoctors);
router.get("/doctors/:id", doctorController.getDoctorById);
router.get("/doctors/:id/slots", doctorController.getDoctorAvailableSlots);
router.post("/doctors", protect, doctorController.createDoctor);
router.put("/doctors/:id", protect, doctorController.updateDoctor);
router.delete("/doctors/:id", protect, doctorController.deleteDoctor);

// ============================================================================
// 5. APPOINTMENTS BOOKING (Appointment)
// ============================================================================
router.post("/appointments", protect, appointmentController.createAppointment);
router.get("/appointments", protect, appointmentController.getUserAppointments);
router.get(
  "/appointments/:id",
  protect,
  appointmentController.getAppointmentById
);
router.patch(
  "/appointments/:id",
  protect,
  appointmentController.updateAppointment
);
router.patch(
  "/appointments/:id/cancel",
  protect,
  appointmentController.cancelAppointment
);

// ============================================================================
// 6. SKIN EDUCATION & DAILY TIPS (Learn, HomePage tip)
// ============================================================================
router.get("/education", educationController.getEducationContent);
router.get("/education/daily-tip", educationController.getDailySkinTip);
router.post("/education", protect, educationController.createEducationItem);

// ============================================================================
// 7. USER PROFILE, NOTIFICATIONS PREFS, PRIVACY & ACCOUNT MANAGEMENT (Profile)
// ============================================================================
router.get("/profile", protect, profileController.getProfile);
router.put("/profile", protect, profileController.updateProfile);
router.patch(
  "/profile/notifications",
  protect,
  profileController.updateNotificationPreferences
);
router.patch(
  "/profile/privacy",
  protect,
  profileController.updatePrivacySettings
);
router.get("/profile/export", protect, profileController.exportUserData);
router.delete("/profile", protect, profileController.deleteAccount);

// ============================================================================
// 8. NOTIFICATIONS (HomePage bell icon)
// ============================================================================
router.get("/notifications", protect, notificationController.getNotifications);
router.patch(
  "/notifications/read-all",
  protect,
  notificationController.markAllNotificationsAsRead
);
router.patch(
  "/notifications/:id/read",
  protect,
  notificationController.markNotificationAsRead
);
router.delete(
  "/notifications/:id",
  protect,
  notificationController.deleteNotification
);

// ============================================================================
// 9. FEEDBACK, RATING & SUPPORT (Profile -> Account & Support)
// ============================================================================
router.post("/feedback", protect, feedbackController.submitFeedback);
router.get("/feedback", protect, feedbackController.getMyFeedback);

module.exports = router;
