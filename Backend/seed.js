import prisma from './db.js'
import bcrypt from 'bcrypt';
import { v4 as uuidv4 } from 'uuid';

async function main() {
    console.log('Starting database seed...');

    const salt = await bcrypt.genSalt(10);
    const passwordHash = await bcrypt.hash('password123', salt);
    const admin = await prisma.user.upsert({
        where: { email: 'admin@iiitb.ac.in' },
        update: {},
        create: {
            name: 'System Admin',
            email: 'admin@iiitb.ac.in',
            passwordHash,
            role: 'ADMIN',
        },
    });
    console.log('Admin created.');

    const teacher = await prisma.user.upsert({
        where: { email: 'teacher@iiitb.ac.in' },
        update: {},
        create: {
            name: 'Mrs. Sharma',
            email: 'teacher@iiitb.ac.in',
            passwordHash,
            role: 'TEACHER',
        },
    });

    const studentNames = ['Ayush Shukla', 'Tanishq Yadav', 'Sanchit Shivang Mishra', 'Aryan Dwivedi', 'Rudransh Pratap Singh', 'Anik Aryan', 'Yajur Chatnani', 'Shubhi Narwaria'];

    const studentPromises = studentNames.map((name, index) => {
        return prisma.user.upsert({
            where: { email: `student${index}@iiitb.ac.in` },
            update: {},
            create: {
                name,
                email: `student${index}@iiitb.ac.in`,
                passwordHash,
                role: 'STUDENT',
            }
        });
    });

    const students = await Promise.all(studentPromises);

    console.log('Users created.');

    let mathClass = await prisma.class.findFirst({
        where: { name: 'Class 10-A Mathematics' }
    });

    if (!mathClass) {
        mathClass = await prisma.class.create({
            data: {
                name: 'Class 10-A Mathematics',
                subject: 'Mathematics',
                teacherId: teacher.id
            }
        });

        console.log('Enrolling students...');
        for (const student of students) {
            await prisma.studentClass.create({
                data: {
                    studentId: student.id,
                    classId: mathClass.id
                }
            });
        }
        console.log('Class and enrollments created.');
    } else {
        console.log('Class already exists, skipping creation.');
    }

    let videoLesson = await prisma.lesson.findFirst({
        where: { title: 'Introduction to Algebra', classId: mathClass.id }
    });

    if (!videoLesson) {
        videoLesson = await prisma.lesson.create({
            data: {
                title: 'Introduction to Algebra',
                type: 'VIDEO',
                contentUrl: 'https://example.com/algebra.mp4',
                authorId: teacher.id,
                classId: mathClass.id,
            }
        });
    }

    let quizLesson = await prisma.lesson.findFirst({
        where: { title: 'Algebra Basics Quiz', classId: mathClass.id }
    });

    if (!quizLesson) {
        quizLesson = await prisma.lesson.create({
            data: {
                title: 'Algebra Basics Quiz',
                type: 'QUIZ',
                authorId: teacher.id,
                classId: mathClass.id,
            }
        });
    }

    console.log('Lessons checked/created.');

    console.log('Generating 7-day chart data...');
    const today = new Date();

    for(let i = 0; i < 7; i++) {
        const pastDate = new Date();
        pastDate.setDate(today.getDate() - i);

        for(let j = 0; j < 2; j++) {
            const randomStudent = students[Math.floor(Math.random() * students.length)];
            const randomScore = Math.floor(Math.random() * 41) + 60;
            await prisma.submission.upsert({
                where: {
                    lessonId_studentId: {
                        lessonId: quizLesson.id,
                        studentId: randomStudent.id
                    }
                },
                update: {
                    score: randomScore,
                    mcqScore: randomScore,
                    completedAt: pastDate,
                },
                create: {
                    id: uuidv4(),
                    studentId: randomStudent.id,
                    lessonId: quizLesson.id,
                    score: randomScore,
                    mcqScore: randomScore,
                    shortScore: 0,
                    status: 'Graded',
                    isPublished: true,
                    completedAt: pastDate,
                    responsesJson: "{}"
                }
            });
        }
    }

    console.log('Database seeding complete! Check your React Dashboard.');
}

try {
    await main();
} catch (e) {
    console.error(e);
    process.exit(1);
} finally {
    await prisma.$disconnect();
}