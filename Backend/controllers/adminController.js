import prisma from "../db.js";
import bcrypt from "bcrypt";

// GET /api/admin/dashboard-stats
export const getDashboardStats = async (req, res) => {
    try {
        const { role, userId } = req.user;
        const isAdmin = role === 'ADMIN';
        const teacherCount = isAdmin ? await prisma.user.count({ where: { role: 'TEACHER' } }) : 0;
        
        const teacherClasses = isAdmin ? [] : await prisma.class.findMany({ where: { teacherId: userId }, select: { id: true } });
        const classIds = teacherClasses.map(c => c.id);

        const studentCount = isAdmin 
            ? await prisma.user.count({ where: { role: 'STUDENT' } })
            : await prisma.studentClass.count({ where: { classId: { in: classIds } } });

        const lessonCount = isAdmin 
            ? await prisma.lesson.count()
            : await prisma.lesson.count({ where: { authorId: userId } });

        const recentLessons = await prisma.lesson.findMany({
            where: isAdmin ? {} : { authorId: userId },
            orderBy: { createdAt: 'desc' }, take: 3,
            include: { author: { select: { name: true } } }
        });

        const recentSubmissions = await prisma.submission.findMany({
            where: isAdmin ? {} : { lesson: { authorId: userId } },
            orderBy: { completedAt: 'desc' }, take: 3,
            include: { student: { select: { name: true } } } 
        });

        const recentNotifications = await prisma.notification.findMany({
            where: isAdmin ? {} : { OR: [{ authorId: userId }, { targetClassId: { in: classIds } }, { targetClassId: null }] },
            orderBy: { createdAt: 'desc' }, take: 3,
            include: { author: { select: { name: true } } }
        });

        const activities = [
            ...recentLessons.map(l => ({ id: `lesson-${l.id}`, type: 'lesson', title: 'Content Uploaded', desc: `New ${l.type} lesson by ${l.author?.name}`, time: l.createdAt })),
            ...recentSubmissions.map(s => ({ id: `sub-${s.id}`, type: 'submission', title: 'Quiz Submitted', desc: `${s.student?.name} submitted a quiz`, time: s.completedAt })),
            ...recentNotifications.map(n => ({ id: `notif-${n.id}`, type: 'notification', title: 'Announcement', desc: `"${n.title}"`, time: n.createdAt }))
        ].sort((a, b) => new Date(b.time) - new Date(a.time)).slice(0, 5); 

        const sevenDaysAgo = new Date();
        sevenDaysAgo.setDate(sevenDaysAgo.getDate() - 7);

        const recentPerformances = await prisma.submission.findMany({
            where: {
                completedAt: { gte: sevenDaysAgo },
                score: { not: null },
                ...(isAdmin ? {} : { lesson: { authorId: userId } })
            },
            select: { score: true, completedAt: true }
        });

        const weeklyPerformance = [0, 0, 0, 0, 0, 0, 0];
        const counts = [0, 0, 0, 0, 0, 0, 0];

        recentPerformances.forEach(sub => {
            let dayIndex = sub.completedAt.getDay() - 1;
            if (dayIndex === -1) dayIndex = 6; 
            weeklyPerformance[dayIndex] += sub.score;
            counts[dayIndex] += 1;
        });

        for (let i = 0; i < 7; i++) {
            if (counts[i] > 0) weeklyPerformance[i] = Math.round(weeklyPerformance[i] / counts[i]);
        }

        res.status(200).json({
            success: true,
            data: {
                stats: { activeTeachers: teacherCount, totalStudents: studentCount, lessonsUploaded: lessonCount, quizzesToReview: 0 },
                chartData: weeklyPerformance,
                recentActivity: activities
            }
        });
    } catch {
        res.status(500).json({ success: false, error: "Failed to fetch dashboard stats." });
    }
};

// GET /api/admin/analytics
export const getAnalytics = async (req, res) => {
    try {
        const { role, userId } = req.user;
        const isAdmin = role === 'ADMIN';
        const classWhere = isAdmin ? {} : { teacherId: userId };
        const classes = await prisma.class.findMany({ where: classWhere });
        const classIds = classes.map(c => c.id);
        const page = Number.parseInt(req.query.page) || 1;
        const limit = Number.parseInt(req.query.limit) || 10;
        const skip = (page - 1) * limit;

        if (classIds.length === 0) {
             return res.status(200).json({
                 success: true,
                 data: { 
                     topStats: { totalQuizzes: 0, averageScore: 0, completionRate: 0, avgTimeSpent: 0 }, 
                     scoreDistribution: [], 
                     subjectPerformance: [], 
                     studentTableData: [],
                     hasMore: false 
                 }
             });
        }

        const [enrollments, totalStudents] = await Promise.all([
            prisma.studentClass.findMany({
                where: { classId: { in: classIds } },
                include: { student: true, class: true },
                skip: skip,
                take: limit,
                orderBy: { student: { name: 'asc' } }
            }),
            prisma.studentClass.count({ where: { classId: { in: classIds } } })
        ]);

        const studentIds = enrollments.map(e => e.studentId);
        const studentSubs = await prisma.submission.findMany({
            where: {
                studentId: { in: studentIds },
                lesson: { classId: { in: classIds } }
            },
            include: { lesson: true }
        });

        const colors = ['blue', 'purple', 'emerald', 'amber', 'red'];
        const studentTableData = enrollments.map((enr, index) => {
            const mySubs = studentSubs.filter(s => s.studentId === enr.studentId && s.lesson?.classId === enr.classId);
            
            const quizzesTaken = mySubs.length;
            const stuAvgRaw = quizzesTaken > 0 ? mySubs.reduce((acc, sub) => acc + (sub.score || 0), 0) / quizzesTaken : 0;
            const initials = enr.student.name.split(' ').map(n => n[0]).join('').substring(0, 2).toUpperCase();

            return {
                id: `${enr.studentId}-${enr.classId}`,
                name: enr.student.name,
                className: enr.class.name,
                quizzes: quizzesTaken,
                score: Math.round(stuAvgRaw),
                attendance: '95%',
                color: colors[index % colors.length],
                initials: initials,
                trendingDown: stuAvgRaw < 70
            };
        });

        let responseData = {
            studentTableData,
            hasMore: skip + enrollments.length < totalStudents
        };

        if (page === 1) {
            const allSubmissions = await prisma.submission.findMany({
                where: { lesson: { classId: { in: classIds } } },
                include: { lesson: { include: { class: true } } }
            });

            const totalQuizzes = allSubmissions.length;
            const avgScoreRaw = totalQuizzes > 0 ? allSubmissions.reduce((acc, sub) => acc + (sub.score || 0), 0) / totalQuizzes : 0;
            const averageScore = Math.round(avgScoreRaw);

            const quizzesAssigned = await prisma.lesson.count({
                where: { type: 'QUIZ', OR: [{ classId: { in: classIds } }, { classId: null }] }
            });
            
            const totalPossibleSubmissions = totalStudents * quizzesAssigned;
            const completionRate = totalPossibleSubmissions > 0 ? Math.round((totalQuizzes / totalPossibleSubmissions) * 100) : 0;
            const avgTimeSpent = 24; 

            let distMap = { '90-100%': 0, '80-89%': 0, '70-79%': 0, '60-69%': 0, '<60%': 0 };
            allSubmissions.forEach(sub => {
                const s = sub.score || 0;
                if (s >= 90) distMap['90-100%']++;
                else if (s >= 80) distMap['80-89%']++;
                else if (s >= 70) distMap['70-79%']++;
                else if (s >= 60) distMap['60-69%']++;
                else distMap['<60%']++;
            });

            const scoreDistribution = [
                { label: '90-100%', count: distMap['90-100%'], pct: `${Math.round((distMap['90-100%'] / (totalQuizzes || 1)) * 100)}%`, hex: 'emerald' },
                { label: '80-89%', count: distMap['80-89%'], pct: `${Math.round((distMap['80-89%'] / (totalQuizzes || 1)) * 100)}%`, hex: 'blue' },
                { label: '70-79%', count: distMap['70-79%'], pct: `${Math.round((distMap['70-79%'] / (totalQuizzes || 1)) * 100)}%`, hex: 'purple' },
                { label: '60-69%', count: distMap['60-69%'], pct: `${Math.round((distMap['60-69%'] / (totalQuizzes || 1)) * 100)}%`, hex: 'amber' },
                { label: '<60%', count: distMap['<60%'], pct: `${Math.round((distMap['<60%'] / (totalQuizzes || 1)) * 100)}%`, hex: 'red' }
            ];

            let subjectStats = {};
            allSubmissions.forEach(sub => {
                const subj = sub.lesson.class?.subject || 'General';
                if (!subjectStats[subj]) subjectStats[subj] = { totalScore: 0, count: 0 };
                subjectStats[subj].totalScore += (sub.score || 0);
                subjectStats[subj].count++;
            });

            const subjectPerformance = Object.keys(subjectStats).map(subj => ({
                subject: subj,
                score: Math.round(subjectStats[subj].totalScore / subjectStats[subj].count),
                completed: subjectStats[subj].count
            })).sort((a, b) => b.score - a.score);

            responseData.topStats = { totalQuizzes, averageScore, completionRate, avgTimeSpent };
            responseData.scoreDistribution = scoreDistribution;
            responseData.subjectPerformance = subjectPerformance;
        }

        res.status(200).json({ success: true, data: responseData });

    } catch (error) {
        console.error("Analytics Error:", error);
        res.status(500).json({ success: false, error: "Failed to fetch analytics." });
    }
};

// POST /api/admin/teacher
export const registerTeacher = async (req, res) => {
  try {
    const { name, email, password, assignToClasses } = req.body;

    if (!name || !email || !password) {
      return res.status(400).json({
        success: false,
        error: "Name, email, and password are required.",
      });
    }

    const existingUser = await prisma.user.findUnique({ where: { email } });
    if (existingUser) {
      return res.status(400).json({
        success: false,
        error: "Email is already registered.",
      });
    }

    const salt = await bcrypt.genSalt(10);
    const passwordHash = await bcrypt.hash(password, salt);

    const newTeacher = await prisma.user.create({
      data: {
        name,
        email,
        passwordHash,
        role: "TEACHER",
      },
    });

    if (assignToClasses && assignToClasses.length > 0) {
      await prisma.class.updateMany({
        where: { id: { in: assignToClasses } },
        data: { teacherId: newTeacher.id },
      });
    }

    res.status(201).json({
      success: true,
      data: newTeacher,
    });
  } catch (error) {
    console.error("Register Teacher Error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to register teacher.",
    });
  }
};

// GET /api/admin/teachers-list
export const getTeachersList = async (req, res) => {
    try {
        const teachers = await prisma.user.findMany({
            where: { role: 'TEACHER' },
            include: {
                classesTaught: { select: { name: true, subject: true }}
            },
            orderBy: { createdAt: 'desc' }
        });
        res.status(200).json({
            success: true,
            data: teachers
        });
    } catch {
        res.status(500).json({
            success: false,
            error: "Failed to fetch teachers."
        })
    }
}

// UPDATE Teacher
export const updateTeacher = async (req, res) => {
    try {
        const { id } = req.params;
        const { name, email, assignToClasses } = req.body;

        // 1. Update basic info
        await prisma.user.update({
            where: { id },
            data: { name, email }
        });

        // 2. Re-assign classes
        if (Array.isArray(assignToClasses)) {
            // THE FIX: Clean the array to remove any accidental 'null' values from the frontend
            const validClassIds = assignToClasses.filter(classId => classId !== null && classId !== undefined && classId !== '');

            // Unassign all classes currently taught by this teacher
            await prisma.class.updateMany({
                where: { teacherId: id },
                data: { teacherId: null } 
            });
            
            // If they checked any boxes (and they are valid IDs), assign those new classes
            if (validClassIds.length > 0) {
                await prisma.class.updateMany({
                    where: { id: { in: validClassIds } },
                    data: { teacherId: id } 
                });
            }
        }

        res.status(200).json({ success: true, message: "Teacher updated successfully" });
    } catch (error) {
        console.error("\n❌ UPDATE TEACHER ERROR:", error); 
        res.status(500).json({ success: false, error: "Failed to update teacher" });
    }
};

// DELETE (Revoke) Teacher
export const deleteTeacher = async (req, res) => {
    try {
        const { id } = req.params;
        await prisma.user.delete({ where: { id } });
        res.status(200).json({ success: true, message: "Teacher access revoked" });
    } catch {
        res.status(500).json({ success: false, error: "Failed to revoke access" });
    }
};