import express from "express";
import {
  pushOfflineData,
  pullCloudData,
} from "../controllers/syncController.js";
import { verifyToken, requireRoles } from "../middleware/authMiddleware.js";

const router = express.Router();

router.post(
  "/push",
  verifyToken,
  requireRoles(["ADMIN", "TEACHER"]),
  pushOfflineData,
);
router.get(
  "/pull",
  verifyToken,
  requireRoles(["ADMIN", "TEACHER"]),
  pullCloudData,
);

export default router;
