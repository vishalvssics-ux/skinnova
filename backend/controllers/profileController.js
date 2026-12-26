const fs = require("fs");
const path = require("path");
const User = require("../models/User");
const Assessment = require("../models/Assessment");
const Appointment = require("../models/Appointment");
const Notification = require("../models/Notification");
const Feedback = require("../models/Feedback");
const { uploadDir } = require("../middleware/uploadMiddleware");

// GET /api/profile (My Profile screen)
const getProfile = async (req, res, next) => {
  try {
    const [assessmentsCount, bookmarkedCount, appointmentsCount] =
      await Promise.all([
        Assessment.countDocuments({ user: req.user._id }),
        Assessment.countDocuments({ user: req.user._id, isBookmarked: true }),
        Appointment.countDocuments({
          user: req.user._id,
          status: { $in: ["pending", "confirmed"] },
        }),
      ]);

    return res.status(200).json({
      success: true,
      user: req.user.toSafeObject(),
      stats: {
        totalAssessments: assessmentsCount,
        bookmarkedAssessments: bookmarkedCount,
        upcomingAppointments: appointmentsCount,
      },
    });
  } catch (error) {
    next(error);
  }
};

// PUT /api/profile (Edit Profile dialog: Full name, Email, Phone, Avatar)
const updateProfile = async (req, res, next) => {
  try {
    const { fullName, email, phone, avatarUrl } = req.body;
    const updates = {};

    if (fullName !== undefined) {
      if (!String(fullName).trim()) {
        return res.status(400).json({
          success: false,
          message: "Full name cannot be empty",
        });
      }
      updates.fullName = String(fullName).trim();
    }

    if (email !== undefined) {
      const normalizedEmail = String(email).toLowerCase().trim();
      if (!/^[^@]+@[^@]+\.[^@]+$/.test(normalizedEmail)) {
        return res.status(400).json({
          success: false,
          message: "Enter a valid email address",
        });
      }
      const existing = await User.findOne({
        email: normalizedEmail,
        _id: { $ne: req.user._id },
      });
      if (existing) {
        return res.status(409).json({
          success: false,
          message: "This email address is already registered to another account",
        });
      }
      updates.email = normalizedEmail;
    }

    if (phone !== undefined) updates.phone = String(phone).trim();
    if (avatarUrl !== undefined) updates.avatarUrl = String(avatarUrl).trim();

    const updatedUser = await User.findByIdAndUpdate(
      req.user._id,
      { $set: updates },
      { new: true, runValidators: true }
    );

    return res.status(200).json({
      success: true,
      message: "Profile updated successfully",
      user: updatedUser.toSafeObject(),
    });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/profile/notifications (Notifications & Reminders toggles)
const updateNotificationPreferences = async (req, res, next) => {
  try {
    const { assessmentNotification, followupReminder } = req.body;
    const updates = {};

    if (typeof assessmentNotification === "boolean") {
      updates["notificationPreferences.assessmentNotification"] =
        assessmentNotification;
    }

    if (typeof followupReminder === "boolean") {
      updates["notificationPreferences.followupReminder"] = followupReminder;
    }

    if (Object.keys(updates).length === 0) {
      return res.status(400).json({
        success: false,
        message:
          "Provide assessmentNotification and/or followupReminder boolean values",
      });
    }

    const updatedUser = await User.findByIdAndUpdate(
      req.user._id,
      { $set: updates },
      { new: true }
    );

    return res.status(200).json({
      success: true,
      message: "Notification preferences updated",
      notificationPreferences: updatedUser.notificationPreferences,
    });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/profile/privacy (Privacy & data settings)
const updatePrivacySettings = async (req, res, next) => {
  try {
    const {
      shareDataForResearch,
      storeImagesInCloud,
      allowDoctorReportSharing,
    } = req.body;

    const updates = {};
    if (typeof shareDataForResearch === "boolean") {
      updates["privacySettings.shareDataForResearch"] = shareDataForResearch;
    }
    if (typeof storeImagesInCloud === "boolean") {
      updates["privacySettings.storeImagesInCloud"] = storeImagesInCloud;
    }
    if (typeof allowDoctorReportSharing === "boolean") {
      updates["privacySettings.allowDoctorReportSharing"] =
        allowDoctorReportSharing;
    }

    if (Object.keys(updates).length === 0) {
      return res.status(400).json({
        success: false,
        message: "Provide at least one privacy setting boolean value",
      });
    }

    const updatedUser = await User.findByIdAndUpdate(
      req.user._id,
      { $set: updates },
      { new: true }
    );

    return res.status(200).json({
      success: true,
      message: "Privacy & data settings updated",
      privacySettings: updatedUser.privacySettings,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/profile/export (Export personal information and assessment data)
const exportUserData = async (req, res, next) => {
  try {
    const [assessments, appointments, feedback] = await Promise.all([
      Assessment.find({ user: req.user._id }).sort({ assessedAt: -1 }),
      Appointment.find({ user: req.user._id })
        .populate("doctor", "name clinic address phone")
        .sort({ createdAt: -1 }),
      Feedback.find({ user: req.user._id }).sort({ createdAt: -1 }),
    ]);

    return res.status(200).json({
      success: true,
      exportedAt: new Date().toISOString(),
      data: {
        profile: req.user.toSafeObject(),
        assessments,
        appointments,
        feedback,
      },
    });
  } catch (error) {
    next(error);
  }
};

// DELETE /api/profile (Delete Account — permanently deletes user & all associated records)
const deleteAccount = async (req, res, next) => {
  try {
    const userId = req.user._id;

    // Clean up uploaded skin lesion files belonging to this user
    const userAssessments = await Assessment.find({ user: userId }).select(
      "originalImageUrl"
    );
    for (const item of userAssessments) {
      if (item.originalImageUrl?.startsWith("/uploads/")) {
        const filePath = path.join(uploadDir, path.basename(item.originalImageUrl));
        if (fs.existsSync(filePath)) {
          fs.unlink(filePath, () => {});
        }
      }
    }

    await Promise.all([
      Assessment.deleteMany({ user: userId }),
      Appointment.deleteMany({ user: userId }),
      Notification.deleteMany({ user: userId }),
      Feedback.deleteMany({ user: userId }),
      User.findByIdAndDelete(userId),
    ]);

    return res.status(200).json({
      success: true,
      message: "Your Skinova account and associated data have been permanently deleted.",
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getProfile,
  updateProfile,
  updateNotificationPreferences,
  updatePrivacySettings,
  exportUserData,
  deleteAccount,
};
