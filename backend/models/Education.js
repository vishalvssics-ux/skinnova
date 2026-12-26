const mongoose = require("mongoose");

const educationSchema = new mongoose.Schema(
  {
    section: {
      type: String,
      enum: ["abcde", "sun_protection", "condition", "faq"],
      required: true,
      index: true,
    },
    order: {
      type: Number,
      default: 0,
    },
    // Used for ABCDE mole-checking items (A, B, C, D, E)
    letter: {
      type: String,
      trim: true,
      default: "",
    },
    title: {
      type: String,
      required: [true, "Title is required"],
      trim: true,
    },
    subtitle: {
      type: String,
      trim: true,
      default: "",
    },
    description: {
      type: String,
      trim: true,
      default: "",
    },
    // Used for expandable cards (Common skin conditions & FAQs)
    details: {
      type: [String],
      default: [],
    },
    isFeaturedTip: {
      type: Boolean,
      default: false,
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

educationSchema.index({ section: 1, order: 1 });

module.exports = mongoose.model("Education", educationSchema);
