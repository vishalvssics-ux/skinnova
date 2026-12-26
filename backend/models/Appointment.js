const mongoose = require("mongoose");

const appointmentSchema = new mongoose.Schema(
  {
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "User",
      required: true,
      index: true,
    },
    doctor: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Doctor",
      required: [true, "Doctor selection is required"],
      index: true,
    },
    visitType: {
      type: String,
      enum: ["In-Person", "Video Consult"],
      required: [true, "Visit type is required"],
      default: "In-Person",
    },
    visitSubtitle: {
      type: String,
      default: function () {
        return this.visitType === "Video Consult"
          ? "Initial review"
          : "Dermoscopy exam";
      },
    },
    appointmentDate: {
      type: String,
      required: [true, "Appointment date is required (YYYY-MM-DD)"],
      trim: true,
    },
    timeSlot: {
      type: String,
      required: [true, "Appointment time slot is required"],
      trim: true,
    },
    shareAiReport: {
      type: Boolean,
      default: true,
    },
    sharedAssessment: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Assessment",
      default: null,
    },
    notes: {
      type: String,
      trim: true,
      default: "",
      maxlength: [500, "Notes cannot exceed 500 characters"],
    },
    status: {
      type: String,
      enum: ["pending", "confirmed", "completed", "cancelled"],
      default: "confirmed",
      index: true,
    },
    cancellationReason: {
      type: String,
      trim: true,
      default: "",
    },
  },
  {
    timestamps: true,
  }
);

appointmentSchema.index(
  { doctor: 1, appointmentDate: 1, timeSlot: 1 },
  {
    unique: true,
    partialFilterExpression: { status: { $in: ["pending", "confirmed"] } },
  }
);

module.exports = mongoose.model("Appointment", appointmentSchema);
