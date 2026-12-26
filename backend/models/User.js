const mongoose = require("mongoose");
const bcrypt = require("bcryptjs");
const crypto = require("crypto");

const userSchema = new mongoose.Schema(
  {
    fullName: {
      type: String,
      required: [true, "Full name is required"],
      trim: true,
      minlength: [2, "Full name must be at least 2 characters"],
      maxlength: [100, "Full name cannot exceed 100 characters"],
    },
    email: {
      type: String,
      required: [true, "Email address is required"],
      unique: true,
      lowercase: true,
      trim: true,
      match: [/^[^@]+@[^@]+\.[^@]+$/, "Please enter a valid email address"],
    },
    password: {
      type: String,
      required: [true, "Password is required"],
      minlength: [8, "Password must contain at least 8 characters"],
      select: false,
    },
    phone: {
      type: String,
      trim: true,
      default: "",
    },
    avatarUrl: {
      type: String,
      default: "",
    },
    agreedToDisclaimer: {
      type: Boolean,
      required: [true, "You must accept the screening disclaimer"],
      validate: {
        validator: (value) => value === true,
        message: "Please accept the screening disclaimer",
      },
    },
    disclaimerAcceptedAt: {
      type: Date,
      default: Date.now,
    },
    notificationPreferences: {
      assessmentNotification: {
        type: Boolean,
        default: true,
      },
      followupReminder: {
        type: Boolean,
        default: true,
      },
    },
    privacySettings: {
      shareDataForResearch: {
        type: Boolean,
        default: false,
      },
      storeImagesInCloud: {
        type: Boolean,
        default: true,
      },
      allowDoctorReportSharing: {
        type: Boolean,
        default: true,
      },
    },
    resetPasswordToken: {
      type: String,
      select: false,
    },
    resetPasswordExpire: {
      type: Date,
      select: false,
    },
    lastLoginAt: {
      type: Date,
    },
  },
  {
    timestamps: true,
  }
);

// Hash password before saving
userSchema.pre("save", async function (next) {
  if (!this.isModified("password")) {
    return next();
  }
  const salt = await bcrypt.genSalt(10);
  this.password = await bcrypt.hash(this.password, salt);
  next();
});

// Compare candidate password with stored hash
userSchema.methods.comparePassword = async function (enteredPassword) {
  return bcrypt.compare(enteredPassword, this.password);
};

// Generate password reset token valid for 15 minutes (matches Flutter UI notice)
userSchema.methods.generateResetPasswordToken = function () {
  const rawToken = crypto.randomBytes(32).toString("hex");
  this.resetPasswordToken = crypto
    .createHash("sha256")
    .update(rawToken)
    .digest("hex");
  this.resetPasswordExpire = new Date(Date.now() + 15 * 60 * 1000);
  return rawToken;
};

// Sanitize output
userSchema.methods.toSafeObject = function () {
  return {
    id: this._id,
    fullName: this.fullName,
    email: this.email,
    phone: this.phone,
    avatarUrl: this.avatarUrl,
    agreedToDisclaimer: this.agreedToDisclaimer,
    disclaimerAcceptedAt: this.disclaimerAcceptedAt,
    notificationPreferences: this.notificationPreferences,
    privacySettings: this.privacySettings,
    lastLoginAt: this.lastLoginAt,
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.model("User", userSchema);
