const Feedback = require("../models/Feedback");

// POST /api/feedback (Profile -> Feedback, rating & support)
const submitFeedback = async (req, res, next) => {
  try {
    const { category, rating, subject, message } = req.body;

    if (!message || !String(message).trim()) {
      return res.status(400).json({
        success: false,
        message: "Please enter your feedback or support message",
      });
    }

    if (rating !== undefined && (Number(rating) < 1 || Number(rating) > 5)) {
      return res.status(400).json({
        success: false,
        message: "Rating must be between 1 and 5",
      });
    }

    const feedback = await Feedback.create({
      user: req.user._id,
      category: category || "feedback",
      rating: rating !== undefined ? Number(rating) : undefined,
      subject: subject ? String(subject).trim() : "General Feedback",
      message: String(message).trim(),
    });

    return res.status(201).json({
      success: true,
      message: "Thank you for helping us improve Skinova.",
      feedback,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/feedback (List logged-in user's feedback & support tickets)
const getMyFeedback = async (req, res, next) => {
  try {
    const feedbackList = await Feedback.find({ user: req.user._id }).sort({
      createdAt: -1,
    });

    return res.status(200).json({
      success: true,
      count: feedbackList.length,
      feedback: feedbackList,
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  submitFeedback,
  getMyFeedback,
};
