const jwt = require("jsonwebtoken");
const User = require("../models/User");

const getJwtSecret = () =>
  process.env.JWT_SECRET || "skinova_dev_jwt_secret_key_2026";

const generateToken = (userId) => {
  return jwt.sign({ id: userId }, getJwtSecret(), {
    expiresIn: process.env.JWT_EXPIRES_IN || "7d",
  });
};

// Require valid Bearer JWT token
const protect = async (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith("Bearer ")) {
      return res.status(401).json({
        success: false,
        message: "Not authorized. Please sign in to continue.",
      });
    }

    const token = authHeader.split(" ")[1];
    const decoded = jwt.verify(token, getJwtSecret());

    const user = await User.findById(decoded.id);
    if (!user) {
      return res.status(401).json({
        success: false,
        message: "User account no longer exists.",
      });
    }

    req.user = user;
    next();
  } catch (error) {
    return res.status(401).json({
      success: false,
      message:
        error.name === "TokenExpiredError"
          ? "Session expired. Please sign in again."
          : "Invalid authentication token.",
    });
  }
};

// Optional auth (supports "Explore app" guest mode on Home / Doctors / Learn)
const optionalAuth = async (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;
    if (authHeader && authHeader.startsWith("Bearer ")) {
      const token = authHeader.split(" ")[1];
      const decoded = jwt.verify(token, getJwtSecret());
      const user = await User.findById(decoded.id);
      if (user) {
        req.user = user;
      }
    }
  } catch (_error) {
    // Ignore invalid/expired token for optional auth routes
  }
  next();
};

module.exports = {
  generateToken,
  protect,
  optionalAuth,
};
