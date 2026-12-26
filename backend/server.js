const path = require("path");
require("dotenv").config({ path: path.join(__dirname, ".env") });

const express = require("express");
const cors = require("cors");
const helmet = require("helmet");
const morgan = require("morgan");
const mongoose = require("mongoose");

const connectDB = require("./config/db");
const routes = require("./routes/route");
const { notFound, errorHandler } = require("./middleware/errorMiddleware");
const { seedDefaultsIfEmpty } = require("./seed/seedData");

const app = express();
const PORT = Number(process.env.PORT) || 5000;

// Security & logging middleware
app.use(
  helmet({
    crossOriginResourcePolicy: { policy: "cross-origin" },
  })
);
app.use(
  cors({
    origin: process.env.CLIENT_ORIGIN || "*",
    credentials: true,
  })
);
app.use(morgan(process.env.NODE_ENV === "production" ? "combined" : "dev"));

// Body parsers
app.use(express.json({ limit: "10mb" }));
app.use(express.urlencoded({ extended: true, limit: "10mb" }));

// Serve uploaded lesion scan images
app.use("/uploads", express.static(path.join(__dirname, "uploads")));

// Root welcome endpoint
app.get("/", (_req, res) => {
  res.status(200).json({
    success: true,
    name: "Skinova Backend API",
    description: "Early Skin Lesion & Dermatological Triage Assistant API",
    databaseConnected: mongoose.connection.readyState === 1,
    apiBase: "/api",
    healthCheck: "/api/health",
  });
});

// Mount all API routes from routes/route.js
app.use("/api", routes);

// 404 & global error handling
app.use(notFound);
app.use(errorHandler);

// Start Express port listener and connect to MongoDB
const startServer = async () => {
  const server = app.listen(PORT, "0.0.0.0", () => {
    console.log(`Skinova server running on http://localhost:${PORT}`);
  });

  server.on("error", (err) => {
    if (err.code === "EADDRINUSE") {
      console.error(
        `Port ${PORT} is already in use. Stop the existing process or change PORT in backend/.env.`
      );
    } else {
      console.error("Server startup error:", err.message);
    }
    process.exit(1);
  });

  const conn = await connectDB();
  if (conn) {
    try {
      await seedDefaultsIfEmpty();
    } catch (seedErr) {
      console.error("Initial seed warning:", seedErr.message);
    }
  }

  return server;
};

// Run server when invoked with `node server.js`
if (require.main === module) {
  startServer();
}

module.exports = { app, startServer };
