const mongoose = require("mongoose");

const doctorSchema = new mongoose.Schema(
  {
    category: {
      type: String,
      required: [true, "Doctor or clinic category is required"],
      trim: true,
    },
    name: {
      type: String,
      required: [true, "Doctor or clinic name is required"],
      trim: true,
    },
    clinic: {
      type: String,
      required: [true, "Clinic or specialization info is required"],
      trim: true,
    },
    specialization: {
      type: String,
      trim: true,
      default: "Dermatology & Skin Cancer Screening",
    },
    address: {
      type: String,
      required: [true, "Clinic address is required"],
      trim: true,
    },
    city: {
      type: String,
      trim: true,
      default: "San Francisco",
    },
    phone: {
      type: String,
      required: [true, "Phone number is required"],
      trim: true,
    },
    website: {
      type: String,
      trim: true,
      default: "",
    },
    visitTypes: {
      type: [String],
      enum: ["In-Person", "Video Consult"],
      default: ["In-Person", "Video Consult"],
    },
    availableDays: {
      type: [String],
      default: ["Mon", "Tue", "Wed", "Thu", "Fri"],
    },
    availableTimeSlots: {
      type: [String],
      default: ["09:30 AM", "11:15 AM", "02:00 PM", "04:15 PM"],
    },
    rating: {
      type: Number,
      min: 0,
      max: 5,
      default: 4.8,
    },
    acceptingNewPatients: {
      type: Boolean,
      default: true,
    },
    isActive: {
      type: Boolean,
      default: true,
    },
  },
  {
    timestamps: true,
  }
);

doctorSchema.index({ name: "text", clinic: "text", address: "text", category: "text" });

module.exports = mongoose.model("Doctor", doctorSchema);
