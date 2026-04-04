import express from "express";
import multer from "multer";
import { verifyToken, requireRoles } from "../middleware/authMiddleware.js";

import {
  createClass,
  createLesson,
  getClasses,
  getLessons,
  getTeachers,
  createQuiz,
  createNotification,
  getNotifications,
  getClassDetails,
  updateClass,
  deleteClass,
  deleteLesson,
  updateLesson,
  syncOfflineResults,
} from "../controllers/contentController.js";

const router = express.Router();
const storage = multer.memoryStorage();
const upload = multer({ storage: storage });

router.post("/class", verifyToken, requireRoles(["ADMIN"]), createClass);
router.get("/classes", verifyToken, getClasses);
router.get("/class/:id", verifyToken, getClassDetails);
router.put("/class/:id", verifyToken, requireRoles(["ADMIN"]), updateClass);
router.delete("/class/:id", verifyToken, requireRoles(["ADMIN"]), deleteClass);

router.post(
  "/lesson",
  verifyToken,
  requireRoles(["ADMIN", "TEACHER"]),
  upload.single("file"),
  createLesson,
);
router.delete(
  "/lesson/:id",
  verifyToken,
  requireRoles(["ADMIN", "TEACHER"]),
  deleteLesson,
);
router.put(
  "/lesson/:id",
  verifyToken,
  requireRoles(["ADMIN", "TEACHER"]),
  updateLesson,
);

router.get("/lessons", verifyToken, getLessons);
router.get("/teachers", verifyToken, getTeachers);
router.post(
  "/quiz",
  verifyToken,
  requireRoles(["ADMIN", "TEACHER"]),
  createQuiz,
);
router.post(
  "/notification",
  verifyToken,
  requireRoles(["ADMIN", "TEACHER"]),
  createNotification,
);
router.get("/notifications", verifyToken, getNotifications);
router.post("/sync-results", syncOfflineResults);

export default router;
