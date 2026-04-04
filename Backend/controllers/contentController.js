import prisma from "../db.js";
import { createClient } from "@supabase/supabase-js";

const supabaseUrl = process.env.SUPABASE_URL;
const supabaseKey = process.env.SUPABASE_SERVICE_KEY;
const supabase = createClient(supabaseUrl, supabaseKey);
// POST /api/content/class
export const createClass = async (req, res) => {
  try {
    const { name, subject, teacherId } = req.body;

    if (!name || !subject || !teacherId) {
      return res.status(400).json({
        success: false,
        error: "Missing required fields.",
      });
    }

    const newClass = await prisma.class.create({
      data: {
        name,
        subject,
        teacherId,
      },
    });

    res.status(201).json({
      success: true,
      data: newClass,
    });
  } catch (error) {
    console.error("Create Class Error: ", error);
    res.status(500).json({
      success: false,
      error: "Failed to create class.",
    });
  }
};

// POST /api/content/lesson
export const createLesson = async (req, res) => {
    try {
        const { title, type, classId } = req.body;
        const authorId = req.user.userId;
        let fileUrl = null;

        if (req.file) {
            const fileName = `${Date.now()}-${req.file.originalname.replaceAll(/[^a-zA-Z0-9.]/g, '')}`;
            const { error } = await supabase.storage
                .from('lessons')
                .upload(fileName, req.file.buffer, { contentType: req.file.mimetype, upsert: false });

            if (error) throw error;
            const { data: publicUrlData } = supabase.storage.from('lessons').getPublicUrl(fileName);
            fileUrl = publicUrlData.publicUrl;
        }
        const finalClassId = classId === 'ALL' ? null : classId;

        const newLesson = await prisma.lesson.create({
            data: {
                title,
                type,
                classId: finalClassId,
                authorId,
                contentUrl: fileUrl
            }
        });

        res.status(201).json({ success: true, data: newLesson });
    } catch (error) {
        console.error("Create Lesson Error:", error);
        res.status(500).json({ success: false, error: "Failed to upload lesson." });
    }
};

// GET /api/content/classes
export const getClasses = async (req, res) => {
    try {
        const { role, userId } = req.user;
        const whereClause = role === 'ADMIN' ? {} : { teacherId: userId };

        const classes = await prisma.class.findMany({
            where: whereClause,
            include: {
                teacher: { select: { name: true } },
                _count: { select: { students: true } }
            },
            orderBy: { name: 'asc' }
        });
        res.status(200).json({ success: true, data: classes });
    } catch {
        res.status(500).json({ success: false, error: "Failed to fetch classes." });
    }
};

// GET /api/content/lessons
export const getLessons = async (req, res) => {
    try {
        const { role, userId } = req.user;
        const isAdmin = role === 'ADMIN';
        const page = Number.parseInt(req.query.page) || 1;
        const limit = Number.parseInt(req.query.limit) || 10;
        const skip = (page - 1) * limit;
        const typeFilter = req.query.type;

        let whereClause = isAdmin ? {} : {
            OR: [
                { authorId: userId }, 
                { class: { teacherId: userId } }, 
                { classId: null } 
            ]
        };

        if (typeFilter && typeFilter !== 'All Types') {
            whereClause = { ...whereClause, type: typeFilter };
        }

        const [lessons, totalCount] = await Promise.all([
            prisma.lesson.findMany({
                where: whereClause,
                skip: skip,
                take: limit,
                include: { 
                    author: { select: { name: true } },
                    class: { select: { name: true } }
                },
                orderBy: { createdAt: 'desc' }
            }),
            prisma.lesson.count({ where: whereClause })
        ]);

        res.status(200).json({ 
            success: true, 
            data: lessons,
            hasMore: skip + lessons.length < totalCount
        });
    } catch (error) {
        console.error("Fetch lessons error", error);
        res.status(500).json({ success: false, error: "Failed to fetch lessons." });
    }
};

// GET /api/content/teachers
export const getTeachers = async (req, res) => {
  try {
    const teachers = await prisma.user.findMany({
      where: { role: 'TEACHER' },
      select: { id: true, name: true }
    });
    res.status(200).json({
      success: true,
      data: teachers
    });
  } catch {
    res.status(500).json({
      success: false,
      error: "Failed to fetch teachers."
    });
  }
};

// POST /api/content/quiz
export const createQuiz = async (req, res) => {
    try {
        const { title, classId, questions } = req.body;
        const authorId = req.user.userId;

        if (!title || !classId || !questions || questions.length === 0) {
            return res.status(400).json({ success: false, error: "Missing title, class, or questions." });
        }

        // Helper array to map React's radio button index (0,1,2,3) to SQLite letters (A,B,C,D)
        const optionLetters = ['A', 'B', 'C', 'D'];

        const newQuiz = await prisma.lesson.create({
            data: {
                title,
                type: 'QUIZ',
                classId,
                authorId,
                quizzes: {
                    create: questions.map(q => {
                        const isMCQ = q.type === 'mcq';
                        
                        return {
                            questionText: q.text,
                            type: isMCQ ? 'MCQ' : 'SHORT_ANSWER',
                            optA: isMCQ ? q.options[0] : null,
                            optB: isMCQ ? q.options[1] : null,
                            optC: isMCQ ? q.options[2] : null,
                            optD: isMCQ ? q.options[3] : null,
                            
                            // If MCQ, save 'A', 'B', 'C', or 'D'. If short answer, save the expected text.
                            correct: isMCQ ? optionLetters[q.answer] : q.expectedAnswer
                        };
                    })
                }
            }
        });

        res.status(201).json({ success: true, data: newQuiz });
    } catch (error) {
        console.error("Create Quiz Error:", error);
        res.status(500).json({ success: false, error: "Failed to publish quiz." });
    }
};

// POST /api/content/notification
export const createNotification = async (req, res) => {
    try {
        const { title, message, type, targetClassId } = req.body;
        const authorId = req.user.userId;

        if (!title || !message) {
            return res.status(400).json({ success: false, error: "Title and message are required." });
        }

        const newNotif = await prisma.notification.create({
            data: {
                title,
                message,
                type,
                authorId,
                targetClassId: targetClassId === 'ALL' ? null : targetClassId
            }
        });

        res.status(201).json({ success: true, data: newNotif });
    } catch (error) {
        console.error("Create Notification Error:", error);
        res.status(500).json({ success: false, error: "Failed to send notification." });
    }
};

// GET /api/content/notifications
export const getNotifications = async (req, res) => {
  try {
    const page = Number.parseInt(req.query.page) || 1;
    const limit = Number.parseInt(req.query.limit) || 10;
    const skip = (page - 1) * limit;

    const [notifications, totalCount] = await Promise.all([
      prisma.notification.findMany({
        skip: skip,
        take: limit,
        orderBy: { createdAt: 'desc' },
        include: {
          targetClass: { select: { name: true } },
          author: { select: { name: true } }
        }
      }),
      prisma.notification.count()
    ]);

    res.status(200).json({
      success: true,
      data: notifications,
      hasMore: skip + notifications.length < totalCount 
    });
  } catch(error) {
    console.error("Fetch Notifications Error: ", error);
    res.status(500).json({
      success: false,
      error: "Failed to fetch notifications."
    });
  }
};

// GET /api/content/class/:id
export const getClassDetails = async (req, res) => {
    try {
        const classData = await prisma.class.findUnique({
            where: { id: req.params.id },
            include: {
                teacher: { select: { name: true, email: true } },
                students: { include: { student: { select: { id: true, name: true, email: true } } } },
                lessons: { select: { id: true, title: true, type: true, createdAt: true }, orderBy: { createdAt: 'desc' } },
                _count: { select: { students: true, lessons: true } }
            }
        });
        if (!classData) return res.status(404).json({ success: false, error: "Class not found" });
        res.status(200).json({ success: true, data: classData });
    } catch (error) {
        console.error("Get Class Details Error:", error);
        res.status(500).json({ success: false, error: "Failed to fetch class details." });
    }
};

// PUT /api/content/class/:id
export const updateClass = async (req, res) => {
    try {
        const { name, subject, teacherId, status } = req.body;
        const updatedClass = await prisma.class.update({
            where: { id: req.params.id },
            data: { name, subject, teacherId, status }
        });
        res.status(200).json({ success: true, data: updatedClass });
    } catch (error) {
        console.error("Update Class Error:", error);
        res.status(500).json({ success: false, error: "Failed to update class." });
    }
};

// DELETE /api/content/class/:id
export const deleteClass = async (req, res) => {
    try {
        await prisma.class.delete({ where: { id: req.params.id } });
        res.status(200).json({ success: true, message: "Class deleted successfully." });
    } catch (error) {
        console.error("Delete Class Error:", error);
        res.status(500).json({ success: false, error: "Failed to delete class." });
    }
};

// DELETE /api/content/lesson/:id
export const deleteLesson = async (req, res) => {
    try {
        await prisma.lesson.delete({ where: { id: req.params.id } });
        res.status(200).json({ success: true, message: "Lesson deleted successfully." });
    } catch (error) {
        console.error("Delete Lesson Error:", error);
        res.status(500).json({ success: false, error: "Failed to delete lesson." });
    }
};

// PUT /api/content/lesson/:id
export const updateLesson = async (req, res) => {
    try {
        const { title, textContent } = req.body;
        
        const updatedLesson = await prisma.lesson.update({
            where: { id: req.params.id },
            data: { 
                title, 
                textContent 
            }
        });
        
        res.status(200).json({ success: true, data: updatedLesson });
    } catch (error) {
        console.error("Update Lesson Error:", error);
        res.status(500).json({ success: false, error: "Failed to update lesson text." });
    }
};

// POST /api/content/sync-results
export const syncOfflineResults = async (req, res) => {
    try {
        const { results } = req.body; // Flutter app 'results' key mein array bhejegi

        if (!results || !Array.isArray(results)) {
            return res.status(400).json({ success: false, error: "Invalid payload format" });
        }

        for (const row of results) {
            await prisma.submission.upsert({
                where: {
                    lessonId_studentId: {
                        lessonId: row.quiz_id.toString(),
                        studentId: row.student_id 
                    }
                },
                update: {
                    mcqScore: row.mcq_score,
                    shortScore: row.short_score,
                    score: row.total_marks,
                    status: row.status,
                    isPublished: row.is_published === 1,
                    responsesJson: row.responses_json,
                },
                create: {
                    lessonId: row.quiz_id.toString(),
                    studentId: row.student_id,
                    mcqScore: row.mcq_score,
                    shortScore: row.short_score,
                    score: row.total_marks,
                    status: row.status,
                    isPublished: row.is_published === 1,
                    responsesJson: row.responses_json,
                    completedAt: new Date(row.submission_time)
                }
            });
        }

        res.status(200).json({ success: true, message: "Sync successful!" });
    } catch (error) {
        console.error("Sync Error:", error);
        res.status(500).json({ success: false, error: "Cloud sync failed" });
    }
};