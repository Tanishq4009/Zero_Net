import React, { useState, useEffect } from 'react';
import {
    Chart as ChartJS, CategoryScale, LinearScale, BarElement, Title, Tooltip, Legend
} from 'chart.js';
import { Bar } from 'react-chartjs-2';
import {
    Users, GraduationCap, BookOpen, ClipboardList,
    CheckCircle2, CloudUpload, Loader2, LogOut, Info, Bell
} from 'lucide-react';

ChartJS.register(CategoryScale, LinearScale, BarElement, Title, Tooltip, Legend);

const Dashboard = ({ user, onLogout }) => {

    const [dashboardData, setDashboardData] = useState({
        stats: { activeTeachers: 0, totalStudents: 0, lessonsUploaded: 0, quizzesToReview: 0 },
        chartData: [0, 0, 0, 0, 0, 0, 0],
        recentActivity: []
    });
    const [isLoading, setIsLoading] = useState(true);
    const [error, setError] = useState('');

    useEffect(() => {
        const fetchStats = async () => {
            try {
                const token = localStorage.getItem('zeronet_token');
                const response = await fetch(`${import.meta.env.VITE_API_URL}/api/admin/dashboard-stats`, {
                    headers: { 'Authorization': `Bearer ${token}` }
                });
                const result = await response.json();

                if (result.success) {
                    setDashboardData(result.data);
                } else {
                    setError(result.error);
                }
            } catch {
                setError('Could not connect to the server.');
            } finally {
                setIsLoading(false);
            }
        };
        fetchStats();
    }, []);

    const handleLogout = () => {
        localStorage.removeItem('zeronet_token');
        onLogout();
    };

    const chartOptions = {
        responsive: true,
        maintainAspectRatio: false,
        plugins: {
            legend: { display: false },
            tooltip: {
                backgroundColor: '#1e293b', titleColor: '#f1f5f9', bodyColor: '#cbd5e1',
                borderColor: '#334155', borderWidth: 1, padding: 10, displayColors: false,
                callbacks: { label: (context) => `${context.raw}% Performance` }
            }
        },
        scales: {
            y: { beginAtZero: true, max: 100, grid: { color: '#334155' }, ticks: { color: '#94a3b8' }, border: { display: false } },
            x: { grid: { display: false }, ticks: { color: '#94a3b8' }, border: { display: false } }
        }
    };

    const chartConfig = {
        labels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        datasets: [{
            label: 'Performance',
            data: dashboardData.chartData,
            backgroundColor: (context) => {
                const ctx = context.chart.ctx;
                const gradient = ctx.createLinearGradient(0, 0, 0, 300);
                if (context.dataIndex < 5) {
                    gradient.addColorStop(0, '#3b82f6');
                    gradient.addColorStop(1, '#1e3a8a');
                } else {
                    gradient.addColorStop(0, '#475569');
                    gradient.addColorStop(1, '#1e293b');
                }
                return gradient;
            },
            borderRadius: 4,
            borderSkipped: false,
            barPercentage: 0.6
        }]
    };

    if (isLoading) {
        return (
            <div className="min-h-screen bg-slate-900 flex justify-center items-center">
                <Loader2 className="w-8 h-8 animate-spin text-blue-500" />
            </div>
        );
    }

    return (
        <div className='min-h-screen bg-slate-900 text-white p-8 fade-in space-y-8'>
            <div className="flex justify-between items-center mb-6">
                <div>
                    <h1 className="text-3xl font-bold mb-1">Overview Dashboard</h1>
                    <p className="text-slate-400">Welcome back, {user?.name}!</p>
                </div>
                <button onClick={handleLogout} className="flex items-center gap-2 px-4 py-2 bg-slate-800 hover:bg-slate-700 rounded-xl transition border border-slate-700 text-sm">
                    <LogOut className="w-4 h-4" /> Sign Out
                </button>
            </div>

            {error && <div className="p-4 bg-red-500/10 text-red-400 border border-red-500/20 rounded-xl">{error}</div>}

            <div className='grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6'>
                <div className='card-hover bg-slate-800 rounded-2xl p-6 border border-slate-700'>
                    <div className='flex items-center justify-between mb-4'>
                        <div className='w-12 h-12 rounded-xl bg-blue-500/20 flex items-center justify-center text-blue-400'><Users className="w-6 h-6" /></div>
                    </div>
                    <h3 className='text-3xl font-bold text-white mb-1'>{dashboardData.stats.activeTeachers}</h3>
                    <p className='text-slate-400 text-sm'>Active Teachers</p>
                </div>
                <div className='card-hover bg-slate-800 rounded-2xl p-6 border border-slate-700'>
                    <div className='flex items-center justify-between mb-4'>
                        <div className='w-12 h-12 rounded-xl bg-emerald-500/20 flex items-center justify-center text-emerald-400'><GraduationCap className="w-6 h-6" /></div>
                    </div>
                    <h3 className='text-3xl font-bold text-white mb-1'>{dashboardData.stats.totalStudents}</h3>
                    <p className='text-slate-400 text-sm'>Total Students</p>
                </div>
                <div className='card-hover bg-slate-800 rounded-2xl p-6 border border-slate-700'>
                    <div className='flex items-center justify-between mb-4'>
                        <div className='w-12 h-12 rounded-xl bg-purple-500/20 flex items-center justify-center text-purple-400'><BookOpen className="w-6 h-6" /></div>
                    </div>
                    <h3 className='text-3xl font-bold text-white mb-1'>{dashboardData.stats.lessonsUploaded}</h3>
                    <p className='text-slate-400 text-sm'>Lessons Uploaded</p>
                </div>
                <div className='card-hover bg-slate-800 rounded-2xl p-6 border border-slate-700'>
                    <div className='flex items-center justify-between mb-4'>
                        <div className='w-12 h-12 rounded-xl bg-amber-500/20 flex items-center justify-center text-amber-400'><ClipboardList className="w-6 h-6" /></div>
                    </div>
                    <h3 className='text-3xl font-bold text-white mb-1'>{dashboardData.stats.quizzesToReview}</h3>
                    <p className='text-slate-400 text-sm'>Quizzes to Review</p>
                </div>
            </div>

            <div className='grid grid-cols-1 lg:grid-cols-3 gap-6'>
                <div className='lg:col-span-2 bg-slate-800 rounded-2xl p-6 border border-slate-700'>
                    <div className='flex items-center justify-between mb-6'>
                        <h3 className='text-lg font-semibold text-white'>Weekly Performance</h3>
                    </div>
                    <div className='h-64 relative w-full'>
                        <Bar data={chartConfig} options={chartOptions} />
                    </div>
                </div>

                <div className='bg-slate-800 rounded-2xl p-6 border border-slate-700'>
                    <h3 className='text-lg font-semibold text-white mb-6'>Recent Activity</h3>
                    <div className='space-y-4'>
                        {dashboardData.recentActivity.length > 0 ? (
                            dashboardData.recentActivity.map((activity) => {
                                let icon = CheckCircle2;
                                let color = "#10b981"; // Emerald
                                let bg = "rgba(16, 185, 129, 0.2)";

                                if (activity.type === 'lesson') {
                                    icon = CloudUpload;
                                    color = "#3b82f6"; // Blue
                                    bg = "rgba(59, 130, 246, 0.2)";
                                } else if (activity.type === 'notification') {
                                    icon = Bell;
                                    color = "#f59e0b"; // Amber
                                    bg = "rgba(245, 158, 11, 0.2)";
                                }

                                return (
                                    <ActivityItem 
                                        key={activity.id}
                                        icon={icon} 
                                        color={color} 
                                        bg={bg} 
                                        title={activity.title} 
                                        desc={activity.desc} 
                                        time={new Date(activity.time).toLocaleDateString()} 
                                    />
                                );
                            })
                        ) : (
                            <div className="flex flex-col items-center justify-center h-40 text-slate-500 text-center">
                                <Info className="w-8 h-8 mb-2 opacity-50" />
                                <p className="text-sm">No recent activity found.</p>
                                <p className="text-xs mt-1">Activities will appear here once teachers sync data.</p>
                            </div>
                        )}
                    </div>
                </div>
            </div>
        </div>
    );
};

// eslint-disable-next-line no-unused-vars
function ActivityItem({ icon: Icon, color, bg, title, desc, time }) {
    return (
        <div className='flex items-start gap-3'>
            <div className='w-8 h-8 rounded-full flex items-center justify-center shrink-0 mt-0.5' style={{ backgroundColor: bg, color: color }}>
                <Icon className='w-4 h-4' />
            </div>
            <div>
                <p className='text-white text-sm font-medium'>{title}</p>
                <p className='text-slate-400 text-xs'>{desc}</p>
                <p className='text-slate-500 text-xs mt-1'>{time}</p>
            </div>
        </div>
    );
}

export default Dashboard;