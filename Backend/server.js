import express from "express";
import cors from "cors";
import "dotenv/config";
import { testDbConnection } from "./db.js";

const app = express();

app.use(cors());
// Increase JSON limit because sync payloads from the mobile app can be large (MBs)
app.use(express.json({ limit: "50mb" }));

// Make the 'uploads' folder publicly accessible
app.use("/uploads", express.static("uploads"));

import syncRoutes from "./routes/sync.js";
import webAdminRoutes from "./routes/admin.js";
import authRoutes from "./routes/auth.js";
import contentRoutes from "./routes/content.js";

app.use("/api/auth", authRoutes);
app.use("/api/sync", syncRoutes);
app.use("/api/admin", webAdminRoutes);
app.use("/api/content", contentRoutes);

const PORT = process.env.PORT || 5000;
app.listen(PORT, async () => {
  console.log(`ZeroNet Backend running on port ${PORT}`);
  await testDbConnection();
});
