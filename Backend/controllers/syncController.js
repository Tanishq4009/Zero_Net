import prisma from "../db.js";

// POST /api/sync/push - Called when the mobile app uploads offline data
export const pushOfflineData = async (req, res) => {
    try {
        const { userId, role, lastSync, payload } = req.body;
        // payload contains: { lessons: [], submissions: [] }
        console.log(`Starting sync push for ${role} ${userId} at ${new Date().toISOString()}`);

        // 1. Sync Lessons (Created offline by Teacher)
        if(payload.lessons && payload.lessons.length > 0) {
            const lessonPromises = payload.lessons.map(lesson => {
                prisma.lesson.upsert({
                    where: { id: lesson.id }, // ID generated on the mobile device
                    update: {
                        title: lesson.title,
                        contentUrl: lesson.contentUrl
                    },
                    create: {
                        id: lesson.id,
                        title: lesson.title,
                        type: lesson.type,
                        authorId: userId,
                        classId: lesson.classId,
                        createdAt: new Date(lesson.createdAt)
                    }
                })
            });
            await Promise.all(lessonPromises);
        }

        if(payload.submissions && payload.submissions.length > 0) {
            const submissionPromises = payload.submissions.map(sub => {
                prisma.submission.upsert({
                    where: { id: sub.id },
                    update: {
                        score: sub.score,
                        status: sub.status,
                        syncedAt: new Date()
                    },
                    create: {
                        id: sub.id,
                        studentId: sub.studentId,
                        lessonId: sub.lessonId,
                        score: sub.score,
                        status: sub.status,
                        completedAt: new Date(sub.completedAt),
                        syncedAt: new Date()
                    }
                })
            });
            await Promise.all(submissionPromises);
        }

        res.status(200).json({
            success: true,
            message: "Offline data synced successfully.",
            syncTimestamp: new Date().toISOString()
        });
    } catch(error) {
        console.error("Sync Push Error: ", error);
        res.status(500).json({
            success: false,
            error: "Data synchronization failed."
        });
    }
};

// GET /api/sync/pull - Called by mobile app to download new content from Admins
export const pullCloudData = async (req, res) => {
    try {
        const { lastSync, classId } = req.query;
        console.log(`Starting sync pull for class ${classId} since ${lastSync}`);

        // find lessons added by admins to this class since the teacher's last sync
        const newLessons = await prisma.lesson.findMany({
            where: {
                classId: classId,
                createdAt: {
                    gt: new Date(lastSync || 0)
                }
            }
        });

        res.status(200).json({ 
            success: true,
            data: { newLessons }
        });
    } catch(error) {
        console.error("Sync Pull Error: ", error);
        res.status(500).json({
            success: false,
            error: "Failed to pull cloud data."
        });
    }
};