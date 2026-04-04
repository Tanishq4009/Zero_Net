import express from "express";
import {
  getDashboardStats,
  getAnalytics,
  registerTeacher,
  getTeachersList,
  updateTeacher,
  deleteTeacher,
} from "../controllers/adminController.js";
import { verifyToken, requireRoles } from "../middleware/authMiddleware.js";

const router = express.Router();

router.get(
  "/dashboard-stats",
  verifyToken,
  requireRoles(["ADMIN", "TEACHER"]),
  getDashboardStats,
);
router.get(
  "/analytics",
  verifyToken,
  requireRoles(["ADMIN", "TEACHER"]),
  getAnalytics,
);
router.post("/teacher", verifyToken, requireRoles(["ADMIN"]), registerTeacher);
router.get(
  "/teachers-list",
  verifyToken,
  requireRoles(["ADMIN"]),
  getTeachersList,
);
router.put("/teacher/:id", verifyToken, requireRoles(["ADMIN"]), updateTeacher);
router.delete(
  "/teacher/:id",
  verifyToken,
  requireRoles(["ADMIN"]),
  deleteTeacher,
);

export default router;
