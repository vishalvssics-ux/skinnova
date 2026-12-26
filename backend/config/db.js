const mongoose = require("mongoose");

const connectDB = async () => {
  const mongoUri =
    process.env.MONGO_URI || "mongodb://127.0.0.1:27017/skinova";

  try {
    console.log(`Connecting to MongoDB at ${mongoUri} ...`);
    const conn = await mongoose.connect(mongoUri, {
      serverSelectionTimeoutMS: 5000,
    });
    console.log(
      `MongoDB Connected: ${conn.connection.host}/${conn.connection.name}`
    );
    return conn;
  } catch (error) {
    console.error(`MongoDB Connection Error: ${error.message}`);
    console.error(
      "Ensure MongoDB service (mongod) is running on 127.0.0.1:27017 or update MONGO_URI in backend/.env"
    );
    return null;
  }
};

module.exports = connectDB;
