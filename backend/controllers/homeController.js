const Assessment = require("../models/Assessment");
const Appointment = require("../models/Appointment");
const Education = require("../models/Education");
const Notification = require("../models/Notification");

const getGreeting = () => {
  const hour = new Date().getHours();
  if (hour < 12) return "Good morning,";
  if (hour < 17) return "Good afternoon,";
  return "Good evening,";
};

// GET /api/home/dashboard (Works for authenticated users and Explore App guest mode)
const getHomeDashboard = async (req, res, next) => {
  try {
    const featuredTip =
      (await Education.findOne({
        section: "sun_protection",
        isFeaturedTip: true,
        isActive: true,
      }).sort({ order: 1 })) ||
      (await Education.findOne({
        section: "sun_protection",
        isActive: true,
      }).sort({ order: 1 }));

    const disclaimer =
      "Screening support only: AI predictions are preliminary and not a medical diagnosis.";

    if (!req.user) {
      return res.status(200).json({
        success: true,
        isGuest: true,
        greeting: getGreeting(),
        user: null,
        unreadNotificationsCount: 0,
        recentAssessment: null,
        totalAssessments: 0,
        upcomingAppointmentsCount: 0,
        dailySkinTip: featuredTip || {
          title: "Daily broad-spectrum SPF",
          description:
            "Apply SPF 30+ every morning, even on overcast days, and reapply every two hours outdoors.",
        },
        disclaimer,
      });
    }

    const [
      recentAssessment,
      totalAssessments,
      unreadNotificationsCount,
      upcomingAppointmentsCount,
    ] = await Promise.all([
      Assessment.findOne({ user: req.user._id }).sort({ assessedAt: -1 }),
      Assessment.countDocuments({ user: req.user._id }),
      Notification.countDocuments({ user: req.user._id, isRead: false }),
      Appointment.countDocuments({
        user: req.user._id,
        status: { $in: ["pending", "confirmed"] },
      }),
    ]);

    return res.status(200).json({
      success: true,
      isGuest: false,
      greeting: getGreeting(),
      user: {
        id: req.user._id,
        fullName: req.user.fullName,
        email: req.user.email,
        avatarUrl: req.user.avatarUrl,
      },
      unreadNotificationsCount,
      recentAssessment,
      totalAssessments,
      upcomingAppointmentsCount,
      dailySkinTip: featuredTip || {
        title: "Daily broad-spectrum SPF",
        description:
          "Apply SPF 30+ every morning, even on overcast days, and reapply every two hours outdoors.",
      },
      disclaimer,
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getHomeDashboard,
};
