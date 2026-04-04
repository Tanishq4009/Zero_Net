import React, { useState, useEffect } from 'react';
import { Download, FileText, ClipboardCheck, CheckCircle, TrendingUp, Clock, Loader2 } from 'lucide-react';
import jsPDF from 'jspdf';
import autoTable from 'jspdf-autotable';

const Analytics = ({ user }) => {
    const isAdmin = user?.role === 'ADMIN';
    const [analytics, setAnalytics] = useState(null);
    const [students, setStudents] = useState([]);
    const [page, setPage] = useState(1);
    const [hasMore, setHasMore] = useState(false);
    const [isLoading, setIsLoading] = useState(true);
    const [isLoadingMore, setIsLoadingMore] = useState(false);
    const [error, setError] = useState('');

    const fetchAnalytics = async (pageNum = 1) => {
        if (pageNum === 1) setIsLoading(true);
        else setIsLoadingMore(true);

        try {
            const token = localStorage.getItem('zeronet_token');
            const response = await fetch(`${import.meta.env.VITE_API_URL}/api/admin/analytics?page=${pageNum}&limit=10`, {
                headers: { 'Authorization': `Bearer ${token}` }
            });
            const result = await response.json();

            if (result.success) {
                if (pageNum === 1) {
                    setAnalytics(result.data);
                    setStudents(result.data.studentTableData);
                } else {
                    setStudents(prev => [...prev, ...result.data.studentTableData]);
                }
                setHasMore(result.data.hasMore);
            } else {
                setError(result.error);
            }
        } catch {
            setError("Failed to connect to the server.");
        } finally {
            setIsLoading(false);
            setIsLoadingMore(false);
        }
    };

    useEffect(() => {
        fetchAnalytics(1);
    }, []);

    const loadMore = () => {
        const nextPage = page + 1;
        setPage(nextPage);
        fetchAnalytics(nextPage);
    };

    const avatarMap = {
        blue: ['#60a5fa', '#2563eb'],
        purple: ['#c084fc', '#9333ea'],
        emerald: ['#34d399', '#059669'],
        amber: ['#fbbf24', '#d97706'],
        red: ['#f87171', '#dc2626']
    };

    if (isLoading) return <div className="flex justify-center items-center h-64"><Loader2 className="w-8 h-8 animate-spin text-blue-500" /></div>;
    if (error) return <div className="p-4 text-red-400 bg-red-500/10 rounded-xl">{error}</div>;

    const displayedStudents = isAdmin ? students : students.filter(s => s.quizzes > 0); 

    const exportToCSV = () => {
        const headers = ['Student Name', 'Class', 'Quizzes Taken', 'Avg Score', 'Attendance'];
        const rows = displayedStudents.map(student => [
            student.name,
            student.className,
            student.quizzes,
            `${student.score}%`,
            student.attendance
        ]);

        const csvContent = [headers.join(','), ...rows.map(r => r.join(','))].join('\n');
        const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
        const link = document.createElement('a');
        link.href = URL.createObjectURL(blob);
        link.download = `ZeroNet_Analytics_${new Date().toISOString().split('T')[0]}.csv`;
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
    };

    const exportToPDF = () => {
        const doc = new jsPDF();
        doc.setFontSize(18);
        doc.text('ZeroNet Student Performance Report', 14, 22);
        doc.setFontSize(11);
        doc.setTextColor(100);
        doc.text(`Generated on: ${new Date().toLocaleDateString()}`, 14, 30);
        const tableColumn = ["Student Name", "Class", "Quizzes Taken", "Avg Score", "Attendance"];
        const tableRows = displayedStudents.map(student => [
            student.name,
            student.className,
            student.quizzes,
            `${student.score}%`,
            student.attendance
        ]);
        autoTable(doc, {
            head: [tableColumn],
            body: tableRows,
            startY: 35,
            theme: 'striped',
            headStyles: { fillColor: [59, 130, 246] },
            styles: { fontSize: 10 }
        });
        doc.save(`ZeroNet_Analytics_${new Date().toISOString().split('T')[0]}.pdf`);
    };

    return (
        <div className='fade-in space-y-6'>
            <div className='flex flex-col lg:flex-row items-start lg:items-center justify-between gap-4 mb-6'>
                <div className='flex flex-wrap items-center gap-3 w-full lg:w-auto'>
                    <select className='w-full sm:w-auto bg-slate-700 border border-slate-600 rounded-xl px-4 py-2 text-white focus:outline-none focus:ring-2 focus:ring-blue-500'>
                        <option>{isAdmin ? 'All Classes' : 'My Classes'}</option>
                    </select>
                </div>
                <div className='flex flex-wrap gap-2 w-full lg:w-auto'>
                    <button onClick={exportToCSV} className='flex-1 sm:flex-none flex justify-center items-center gap-2 px-4 py-2 bg-slate-700 hover:bg-slate-600 text-white font-medium rounded-xl transition text-sm cursor-pointer'>
                        <Download className="w-4 h-4" /> Export CSV
                    </button>
                    <button onClick={exportToPDF} className='flex-1 sm:flex-none flex justify-center items-center gap-2 px-4 py-2 bg-blue-600 hover:bg-blue-500 text-white font-medium rounded-xl transition text-sm cursor-pointer'>
                        <FileText className="w-4 h-4" /> Export PDF
                    </button>
                </div>
            </div>

            <div className='grid grid-cols-1 md:grid-cols-2 xl:grid-cols-4 gap-6'>
                <StatCard icon={ClipboardCheck} title="Quizzes Taken" value={analytics.topStats.totalQuizzes} bg="rgba(59, 130, 246, 0.2)" iconColor={avatarMap.blue[0]} />
                <StatCard icon={TrendingUp} title="Average Score" value={`${analytics.topStats.averageScore}%`} bg="rgba(168, 85, 247, 0.2)" iconColor={avatarMap.purple[0]} />
                <StatCard icon={CheckCircle} title="Completion Rate" value={`${analytics.topStats.completionRate}%`} bg="rgba(16, 185, 129, 0.2)" iconColor={avatarMap.emerald[0]} />
                <StatCard icon={Clock} title="Avg. Time Spent" value={`${analytics.topStats.avgTimeSpent}m`} bg="rgba(245, 158, 11, 0.2)" iconColor={avatarMap.amber[0]} />
            </div>

            <div className='grid grid-cols-1 lg:grid-cols-2 gap-6'>
                <div className='bg-slate-800 rounded-2xl p-6 border border-slate-700'>
                    <h3 className='text-lg font-semibold text-white mb-4'>{isAdmin ? 'School Score Distribution' : 'Class Score Distribution'}</h3>
                    <div className='space-y-4'>
                        {analytics.scoreDistribution.map((dist, idx) => (
                            <ProgressBar key={idx} label={dist.label} count={dist.count} percentage={dist.pct} hexColors={avatarMap[dist.hex]} />
                        ))}
                    </div>
                </div>

                <div className='bg-slate-800 rounded-2xl p-6 border border-slate-700'>
                    <h3 className='text-lg font-semibold text-white mb-4'>Subject Performance</h3>
                    <div className='space-y-4'>
                        {analytics.subjectPerformance.length > 0 ? analytics.subjectPerformance.map((subj, idx) => {
                            const colors = ['blue', 'emerald', 'purple', 'amber'];
                            const selectedColor = colors[idx % colors.length];
                            return (
                                <SubjectBar 
                                    key={idx}
                                    subject={subj.subject} 
                                    score={`${subj.score}%`} 
                                    completed={`${subj.completed} quizzes completed`} 
                                    hexColors={avatarMap[selectedColor]} 
                                    bg={avatarMap[selectedColor][0] + '33'} 
                                />
                            )
                        }) : (
                            <p className="text-slate-400 text-sm">No subject data available yet.</p>
                        )}
                    </div>
                </div>
            </div>

            <div className='bg-slate-800 rounded-2xl border border-slate-700 overflow-hidden flex flex-col'>
                <div className='px-6 py-4 border-b border-slate-700 shrink-0'>
                    <h3 className='text-lg font-semibold text-white'>{isAdmin ? 'All Students' : 'My Students'}</h3>
                </div>
                <div className="overflow-x-auto">
                    <table className='w-full'>
                        <thead className='bg-slate-700/50'>
                            <tr>
                                <th className='px-6 py-3 text-left text-sm font-semibold text-slate-300'>Student</th>
                                <th className='px-6 py-3 text-left text-sm font-semibold text-slate-300'>Class</th>
                                <th className='px-6 py-3 text-left text-sm font-semibold text-slate-300'>Quizzes Taken</th>
                                <th className='px-6 py-3 text-left text-sm font-semibold text-slate-300'>Avg Score</th>
                                <th className='px-6 py-3 text-left text-sm font-semibold text-slate-300'>Attendance</th>
                            </tr>
                        </thead>
                        <tbody className='divide-y divide-slate-700'>
                            {displayedStudents.map((student) => {
                                const hexGrad = avatarMap[student.color] || avatarMap.blue;
                                return (
                                    <tr key={student.id} className='hover:bg-slate-700/30 transition'>
                                        <td className='px-6 py-4'>
                                            <div className='flex items-center gap-3'>
                                                <div className='w-8 h-8 rounded-full flex items-center justify-center text-white text-sm font-medium shrink-0'
                                                     style={{ backgroundImage: `linear-gradient(135deg, ${hexGrad[0]}, ${hexGrad[1]})` }}>
                                                    {student.initials}
                                                </div>
                                                <span className='text-white font-medium whitespace-nowrap'>{student.name}</span>
                                            </div>
                                        </td>
                                        <td className='px-6 py-4 text-slate-300 whitespace-nowrap'>{student.className}</td>
                                        <td className='px-6 py-4 text-slate-300 whitespace-nowrap'>{student.quizzes}</td>
                                        <td className='px-6 py-4'>
                                            <span style={{ color: student.trendingDown ? '#fbbf24' : '#34d399' }} className='font-medium'>
                                                {student.score}%
                                            </span>
                                        </td>
                                        <td className='px-6 py-4'>
                                            <span style={{ color: student.trendingDown ? '#fbbf24' : '#34d399' }} className='font-medium'>
                                                {student.attendance}
                                            </span>
                                        </td>
                                    </tr>
                                )
                            })}
                        </tbody>
                    </table>
                </div>

                {hasMore && (
                    <div className="p-4 border-t border-slate-700 flex justify-center bg-slate-800/50">
                        <button 
                            onClick={loadMore} 
                            disabled={isLoadingMore}
                            className="px-6 py-2 bg-slate-700 hover:bg-slate-600 text-white text-sm font-medium rounded-full transition flex items-center gap-2 disabled:opacity-70"
                        >
                            {isLoadingMore ? <Loader2 className="w-4 h-4 animate-spin" /> : 'Load More Students'}
                        </button>
                    </div>
                )}
            </div>
        </div>
    );
};

function StatCard({ icon: Icon, title, value, bg, iconColor }) {
    return (
        <div className='bg-slate-800 rounded-2xl p-6 border border-slate-700'>
            <div className='flex items-center gap-3 mb-2'>
                <div className='w-10 h-10 rounded-xl flex items-center justify-center shrink-0' style={{ backgroundColor: bg }}>
                    <Icon className="w-5 h-5" style={{ color: iconColor }} />
                </div>
                <span className='text-slate-400 text-sm'>{title}</span>
            </div>
            <h3 className='text-3xl font-bold text-white'>{value}</h3>
        </div>
    );
}

function ProgressBar({ label, count, percentage, hexColors }) {
    return (
        <div>
            <div className='flex justify-between text-sm mb-1'>
                <span className='text-slate-400'>{label}</span>
                <span className='text-white font-medium'>{count}</span>
            </div>
            <div className='h-3 bg-slate-700 rounded-full overflow-hidden'>
                <div className='h-full rounded-full transition-all duration-1000' style={{ width: percentage, backgroundImage: `linear-gradient(90deg, ${hexColors[0]}, ${hexColors[1]})` }}></div>
            </div>
        </div>
    );
}

function SubjectBar({ subject, score, completed, hexColors, bg }) {
    return (
        <div className='flex items-center gap-4'>
            <div className='w-16 h-16 rounded-xl flex items-center justify-center shrink-0' style={{ backgroundColor: bg }}>
                <span className='text-xl font-bold' style={{ color: hexColors[0] }}>{score}</span>
            </div>
            <div className='flex-1 min-w-0'>
                <p className='text-white font-medium truncate'>{subject}</p>
                <p className='text-slate-400 text-sm truncate'>{completed}</p>
                <div className='h-2 bg-slate-700 rounded-full mt-2 overflow-hidden'>
                    <div className='h-full rounded-full transition-all duration-1000' style={{ width: score, backgroundColor: hexColors[1] }}></div>
                </div>
            </div>
        </div>
    );
}

export default Analytics;