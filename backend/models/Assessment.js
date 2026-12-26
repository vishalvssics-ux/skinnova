const mongoose = require("mongoose");

const assessmentSchema = new mongoose.Schema(
  {
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "User",
      required: true,
      index: true,
    },
    title: {
      type: String,
      required: [true, "Assessment classification title is required"],
      trim: true,
    },
    location: {
      type: String,
      trim: true,
      default: "Unspecified area",
    },
    notes: {
      type: String,
      trim: true,
      default: "",
      maxlength: [1000, "Notes cannot exceed 1000 characters"],
    },
    originalImageUrl: {
      type: String,
      required: [true, "Lesion image URL is required"],
    },
    gradCamImageUrl: {
      type: String,
      default: "",
    },
    imageMetadata: {
      originalName: { type: String, default: "" },
      mimeType: { type: String, default: "" },
      sizeBytes: { type: Number, default: 0 },
    },
    qualityCheck: {
      passed: { type: Boolean, default: true },
      status: {
        type: String,
        enum: ["Quality Passed", "Quality Warning", "Quality Failed"],
        default: "Quality Passed",
      },
      lighting: { type: String, default: "Even" },
      clarity: { type: String, default: "Sharp" },
      framing: { type: String, default: "Centered" },
      warnings: [{ type: String }],
    },
    riskLevel: {
      type: String,
      enum: ["Low Risk", "Moderate Risk", "High Risk"],
      required: true,
      index: true,
    },
    confidenceScore: {
      type: Number,
      required: true,
      min: 0,
      max: 100,
    },
    modelName: {
      type: String,
      default: "EfficientNet-B4 Skinova Triage",
    },
    gradCamExplanation: {
      type: String,
      default:
        "Highlighted regions indicate pigment and border features that most influenced the AI screening score.",
    },
    recommendation: {
      type: String,
      required: true,
    },
    disclaimer: {
      type: String,
      default:
        "Medical disclaimer: AI predictions are preliminary screening support, not a medical diagnosis. A low-risk result never proves a lesion is harmless.",
    },
    nextFollowUpDate: {
      type: Date,
    },
    isBookmarked: {
      type: Boolean,
      default: false,
      index: true,
    },
    assessedAt: {
      type: Date,
      default: Date.now,
      index: true,
    },
  },
  {
    timestamps: true,
  }
);

assessmentSchema.index({ user: 1, assessedAt: -1 });
assessmentSchema.index({ user: 1, location: 1, assessedAt: -1 });

module.exports = mongoose.model("Assessment", assessmentSchema);
