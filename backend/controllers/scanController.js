const fs = require("fs");
const path = require("path");
const Assessment = require("../models/Assessment");
const Notification = require("../models/Notification");
const {
  evaluateImageQuality,
  runLesionScreening,
  compareTwoAssessments,
} = require("../utils/aiScreeningService");
const { uploadDir } = require("../middleware/uploadMiddleware");

// POST /api/scans/quality-check
const checkImageQuality = async (req, res, next) => {
  try {
    if (!req.file && !req.body.imageUrl) {
      return res.status(400).json({
        success: false,
        message: "Please capture or upload an image first.",
      });
    }

    const quality = evaluateImageQuality(req.file, {
      sizeBytes: req.body.sizeBytes,
      mimeType: req.body.mimeType,
    });

    // Clean up temporary check file if this endpoint is used solely as a pre-check
    if (req.file && req.body.discardAfterCheck === "true") {
      fs.unlink(req.file.path, () => {});
    }

    return res.status(200).json({
      success: true,
      qualityCheck: quality,
      previewImageUrl: req.file
        ? `/uploads/${req.file.filename}`
        : req.body.imageUrl,
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/scans/analyze
const analyzeScan = async (req, res, next) => {
  try {
    const { location, notes, imageUrl: providedImageUrl } = req.body;

    if (!req.file && !providedImageUrl) {
      return res.status(400).json({
        success: false,
        message: "Please capture or upload a skin lesion image first.",
      });
    }

    const originalImageUrl = req.file
      ? `/uploads/${req.file.filename}`
      : providedImageUrl;

    const qualityCheck = evaluateImageQuality(req.file, {
      sizeBytes: req.body.sizeBytes,
      mimeType: req.body.mimeType,
    });

    if (!qualityCheck.passed) {
      if (req.file) {
        fs.unlink(req.file.path, () => {});
      }
      return res.status(422).json({
        success: false,
        message: qualityCheck.message,
        qualityCheck,
      });
    }

    const aiResult = await runLesionScreening({
      file: req.file,
      imageUrl: originalImageUrl,
      location: location || "",
    });

    const assessment = await Assessment.create({
      user: req.user._id,
      title: aiResult.title,
      location:
        location && location.trim() ? location.trim() : "Unspecified area",
      notes: notes ? notes.trim() : "",
      originalImageUrl,
      gradCamImageUrl: aiResult.gradCamImageUrl,
      imageMetadata: req.file
        ? {
            originalName: req.file.originalname,
            mimeType: req.file.mimetype,
            sizeBytes: req.file.size,
          }
        : {},
      qualityCheck: {
        passed: qualityCheck.passed,
        status: qualityCheck.status,
        lighting: qualityCheck.lighting,
        clarity: qualityCheck.clarity,
        framing: qualityCheck.framing,
        warnings: qualityCheck.warnings,
      },
      riskLevel: aiResult.riskLevel,
      confidenceScore: aiResult.confidenceScore,
      modelName: aiResult.modelName,
      gradCamExplanation: aiResult.gradCamExplanation,
      recommendation: aiResult.recommendation,
      disclaimer: aiResult.disclaimer,
      nextFollowUpDate: aiResult.nextFollowUpDate,
      assessedAt: new Date(),
    });

    // Notify user when AI results are ready if notification preference is enabled
    if (req.user.notificationPreferences?.assessmentNotification !== false) {
      await Notification.create({
        user: req.user._id,
        type: "assessment_ready",
        title: "Skin assessment ready",
        message: `${assessment.title} (${assessment.riskLevel}, ${assessment.confidenceScore}% confidence) is ready to review.`,
        relatedAssessment: assessment._id,
      });
    }

    // Create follow-up reminder notification if preference is enabled
    if (req.user.notificationPreferences?.followupReminder !== false && assessment.nextFollowUpDate) {
      const formattedDate = assessment.nextFollowUpDate.toLocaleDateString("en-US", {
        month: "short",
        day: "numeric",
        year: "numeric",
      });
      await Notification.create({
        user: req.user._id,
        type: "followup_reminder",
        title: "Follow-up reminder scheduled",
        message: `Next recommended re-check for ${assessment.location}: ${formattedDate}.`,
        relatedAssessment: assessment._id,
      });
    }

    return res.status(201).json({
      success: true,
      message: "AI skin screening analysis completed",
      assessment,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/assessments (History screen)
const getAssessments = async (req, res, next) => {
  try {
    const { riskLevel, location, bookmarked } = req.query;
    const filter = { user: req.user._id };

    if (riskLevel) {
      filter.riskLevel = riskLevel;
    }
    if (location) {
      filter.location = { $regex: location, $options: "i" };
    }
    if (bookmarked === "true") {
      filter.isBookmarked = true;
    }

    const assessments = await Assessment.find(filter).sort({ assessedAt: -1 });

    return res.status(200).json({
      success: true,
      count: assessments.length,
      assessments,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/assessments/recent (Home screen Recent Assessment card)
const getRecentAssessment = async (req, res, next) => {
  try {
    const assessment = await Assessment.findOne({ user: req.user._id }).sort({
      assessedAt: -1,
    });

    return res.status(200).json({
      success: true,
      assessment: assessment || null,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/assessments/:id (Results & History View Details)
const getAssessmentById = async (req, res, next) => {
  try {
    const assessment = await Assessment.findOne({
      _id: req.params.id,
      user: req.user._id,
    });

    if (!assessment) {
      return res.status(404).json({
        success: false,
        message: "Skin assessment not found",
      });
    }

    return res.status(200).json({
      success: true,
      assessment,
    });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/assessments/:id (Update body location or notes)
const updateAssessment = async (req, res, next) => {
  try {
    const { location, notes, title } = req.body;
    const updates = {};

    if (location !== undefined) updates.location = String(location).trim();
    if (notes !== undefined) updates.notes = String(notes).trim();
    if (title !== undefined && String(title).trim()) {
      updates.title = String(title).trim();
    }

    const assessment = await Assessment.findOneAndUpdate(
      { _id: req.params.id, user: req.user._id },
      { $set: updates },
      { new: true, runValidators: true }
    );

    if (!assessment) {
      return res.status(404).json({
        success: false,
        message: "Skin assessment not found",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Assessment updated successfully",
      assessment,
    });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/assessments/:id/bookmark (Bookmark toggle on Results screen)
const toggleBookmark = async (req, res, next) => {
  try {
    const assessment = await Assessment.findOne({
      _id: req.params.id,
      user: req.user._id,
    });

    if (!assessment) {
      return res.status(404).json({
        success: false,
        message: "Skin assessment not found",
      });
    }

    assessment.isBookmarked =
      typeof req.body.isBookmarked === "boolean"
        ? req.body.isBookmarked
        : !assessment.isBookmarked;
    await assessment.save();

    return res.status(200).json({
      success: true,
      message: assessment.isBookmarked
        ? "Assessment bookmarked"
        : "Bookmark removed",
      isBookmarked: assessment.isBookmarked,
      assessment,
    });
  } catch (error) {
    next(error);
  }
};

// DELETE /api/assessments/:id (Delete button on History screen)
const deleteAssessment = async (req, res, next) => {
  try {
    const assessment = await Assessment.findOneAndDelete({
      _id: req.params.id,
      user: req.user._id,
    });

    if (!assessment) {
      return res.status(404).json({
        success: false,
        message: "Skin assessment not found",
      });
    }

    // Remove uploaded local file if it exists
    if (assessment.originalImageUrl?.startsWith("/uploads/")) {
      const fileName = path.basename(assessment.originalImageUrl);
      const filePath = path.join(uploadDir, fileName);
      if (fs.existsSync(filePath)) {
        fs.unlink(filePath, () => {});
      }
    }

    await Notification.deleteMany({
      user: req.user._id,
      relatedAssessment: assessment._id,
    });

    return res.status(200).json({
      success: true,
      message: "Assessment deleted successfully",
    });
  } catch (error) {
    next(error);
  }
};

// POST or GET /api/scans/compare (Compare Scans screen)
const compareScans = async (req, res, next) => {
  try {
    const previousAssessmentId =
      req.body?.previousAssessmentId || req.query?.previousId;
    const currentAssessmentId =
      req.body?.currentAssessmentId || req.query?.currentId;
    const location = req.body?.location || req.query?.location;

    let scanA;
    let scanB;

    if (previousAssessmentId && currentAssessmentId) {
      [scanA, scanB] = await Promise.all([
        Assessment.findOne({ _id: previousAssessmentId, user: req.user._id }),
        Assessment.findOne({ _id: currentAssessmentId, user: req.user._id }),
      ]);

      if (!scanA || !scanB) {
        return res.status(404).json({
          success: false,
          message: "One or both selected assessments could not be found.",
        });
      }
    } else {
      // Auto-select latest two assessments (optionally filtered by body location)
      const filter = { user: req.user._id };
      if (location) {
        filter.location = { $regex: location, $options: "i" };
      }

      const latestTwo = await Assessment.find(filter)
        .sort({ assessedAt: -1 })
        .limit(2);

      if (latestTwo.length < 2) {
        return res.status(400).json({
          success: false,
          message:
            "At least two saved assessments are required to compare scans.",
        });
      }

      scanA = latestTwo[1];
      scanB = latestTwo[0];
    }

    const comparison = compareTwoAssessments(scanA, scanB);

    return res.status(200).json({
      success: true,
      comparison,
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  checkImageQuality,
  analyzeScan,
  getAssessments,
  getRecentAssessment,
  getAssessmentById,
  updateAssessment,
  toggleBookmark,
  deleteAssessment,
  compareScans,
};
