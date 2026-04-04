import React, { useState, useEffect } from 'react';
import { Loader2 } from 'lucide-react';

const Notifications = ({ user }) => {
    const isAdmin = user?.role === 'ADMIN';

    const [notifType, setNotifType] = useState('announcement');
    const [title, setTitle] = useState('');
    const [message, setMessage] = useState('');
    const [targetClass, setTargetClass] = useState('ALL');
    const [classes, setClasses] = useState([]);
    const [history, setHistory] = useState([]);
    const [page, setPage] = useState(1);
    const [hasMore, setHasMore] = useState(false);
    const [isLoading, setIsLoading] = useState(true);
    const [isLoadingMore, setIsLoadingMore] = useState(false);
    const [isSending, setIsSending] = useState(false);

    const fetchClasses = async () => {
        try {
            const token = localStorage.getItem('zeronet_token');
            const res = await fetch(`${import.meta.env.VITE_API_URL}/api/content/classes`, {
                headers: { 'Authorization': `Bearer ${token}` }
            });
            const data = await res.json();
            if (data.success) setClasses(data.data);
        } catch (error) {
            console.error("Failed to fetch classes", error);
        }
    };

    const fetchNotifications = async (pageNum = 1) => {
        if (pageNum === 1) setIsLoading(true);
        else setIsLoadingMore(true);

        try {
            const token = localStorage.getItem('zeronet_token');
            const res = await fetch(`${import.meta.env.VITE_API_URL}/api/content/notifications?page=${pageNum}&limit=10`, {
                headers: { 'Authorization': `Bearer ${token}` }
            });
            const data = await res.json();

            if (data.success) {
                if (pageNum === 1) {
                    setHistory(data.data);
                } else {
                    setHistory(prev => [...prev, ...data.data]);
                }
                setHasMore(data.hasMore);
            }
        } catch (error) {
            console.error("Failed to fetch notifications", error);
        } finally {
            setIsLoading(false);
            setIsLoadingMore(false);
        }
    };

    useEffect(() => {
        fetchClasses();
        fetchNotifications(1);
    }, []);

    const loadMore = () => {
        const nextPage = page + 1;
        setPage(nextPage);
        fetchNotifications(nextPage);
    };

    const handleSubmit = async (e) => {
        e.preventDefault();
        setIsSending(true);

        try {
            const token = localStorage.getItem('zeronet_token');
            const response = await fetch(`${import.meta.env.VITE_API_URL}/api/content/notification`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Authorization': `Bearer ${token}`
                },
                body: JSON.stringify({
                    title,
                    message,
                    type: notifType,
                    targetClassId: targetClass === 'ALL' ? null : targetClass
                })
            });

            const result = await response.json();

            if (result.success) {
                setTitle('');
                setMessage('');
                setNotifType('announcement');
                setTargetClass('ALL');
                setPage(1);
                fetchNotifications(1);
            } else {
                alert(result.error);
            }
        } catch {
            alert("Failed to send notification.");
        } finally {
            setIsSending(false);
        }
    };

    const formatDate = (dateString) => {
        const date = new Date(dateString);
        return date.toLocaleDateString('en-US', { month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' });
    };

    return (
        <div className='grid grid-cols-1 lg:grid-cols-2 gap-6 fade-in'>
            <div className='bg-slate-800 rounded-2xl p-6 border border-slate-700 h-fit'>
                <h3 className='text-lg font-semibold text-white mb-4'>Send Notification</h3>
                <form onSubmit={handleSubmit} className='space-y-4'>
                    <div>
                        <label className='block text-sm font-medium text-slate-300 mb-2'>Target Audience</label>
                        <select value={targetClass} onChange={(e) => setTargetClass(e.target.value)} className='w-full px-4 py-3 bg-slate-700 border border-slate-600 rounded-xl text-white focus:outline-none focus:ring-2 focus:ring-blue-500'>
                            {isAdmin && <option value="ALL">All Users</option>}
                            {!isAdmin && <option value="">Select a Class...</option>}
                            {classes.map(c => <option key={c.id} value={c.id}>{c.name}</option>)}
                        </select>
                    </div>
                    <div>
                        <label className='block text-sm font-medium text-slate-300 mb-2'>Notification Type</label>
                        <div className='grid grid-cols-1 sm:grid-cols-3 gap-3'>
                            <label className='cursor-pointer w-full'>
                                <input type="radio" value="announcement" checked={notifType === 'announcement'} onChange={() => setNotifType('announcement')} className='peer sr-only' />
                                <div className='px-3 py-3 sm:py-2 bg-slate-700 border-2 border-slate-600 rounded-lg text-center text-sm peer-checked:border-blue-500 peer-checked:bg-blue-500/10 transition text-slate-300 peer-checked:text-blue-400'>Announcement</div>
                            </label>
                            <label className='cursor-pointer w-full'>
                                <input type="radio" value="reminder" checked={notifType === 'reminder'} onChange={() => setNotifType('reminder')} className='peer sr-only' />
                                <div className='px-3 py-3 sm:py-2 bg-slate-700 border-2 border-slate-600 rounded-lg text-center text-sm peer-checked:border-amber-500 peer-checked:bg-amber-500/10 transition text-slate-300 peer-checked:text-amber-400'>Reminder</div>
                            </label>
                            <label className='cursor-pointer w-full'>
                                <input type="radio" value="quiz" checked={notifType === 'quiz'} onChange={() => setNotifType('quiz')} className='peer sr-only' />
                                <div className='px-3 py-3 sm:py-2 bg-slate-700 border-2 border-slate-600 rounded-lg text-center text-sm peer-checked:border-emerald-500 peer-checked:bg-emerald-500/10 transition text-slate-300 peer-checked:text-emerald-400'>Quiz Alert</div>
                            </label>
                        </div>
                    </div>
                    <div>
                        <label className='block text-sm font-medium text-slate-300 mb-2'>Title</label>
                        <input required type="text" value={title} onChange={(e) => setTitle(e.target.value)} className='w-full px-4 py-3 bg-slate-700 border border-slate-600 rounded-xl text-white focus:outline-none focus:ring-2 focus:ring-blue-500' placeholder='e.g. Tomorrow is a Holiday' />
                    </div>
                    <div>
                        <label className='block text-sm font-medium text-slate-300 mb-2'>Message</label>
                        <textarea required value={message} onChange={(e) => setMessage(e.target.value)} className='w-full px-4 py-3 bg-slate-700 border border-slate-600 rounded-xl text-white focus:outline-none focus:ring-2 focus:ring-blue-500 h-32 resize-none' placeholder='Enter your message...'></textarea>
                    </div>
                    <button type="submit" disabled={isSending} className='w-full py-3 px-4 flex justify-center items-center gap-2 bg-linear-to-r from-blue-600 to-blue-700 hover:from-blue-500 text-white font-semibold rounded-xl shadow-lg transition disabled:opacity-70'>
                        {isSending ? <Loader2 className="w-5 h-5 animate-spin" /> : 'Send Notification'}
                    </button>
                </form>
            </div>

            <div className='bg-slate-800 rounded-2xl p-6 border border-slate-700 flex flex-col max-h-200'>
                <h3 className='text-lg font-semibold text-white mb-4 shrink-0'>Notification History</h3>
                
                {isLoading && page === 1 ? (
                    <div className="flex-1 flex justify-center items-center"><Loader2 className="w-8 h-8 animate-spin text-blue-500" /></div>
                ) : (
                    <div className='space-y-4 overflow-y-auto pr-2 flex-1 custom-scrollbar'>
                        {history.length === 0 ? (
                            <p className="text-slate-400 text-center py-8">No notifications sent yet.</p>
                        ) : (
                            history.map(notif => {
                                let badgeStyles = "text-blue-400 bg-blue-500/20";
                                let displayType = "Announcement";

                                if (notif.type === 'reminder') {
                                    badgeStyles = "text-amber-400 bg-amber-500/20";
                                    displayType = "Reminder";
                                } else if (notif.type === 'quiz') {
                                    badgeStyles = "text-emerald-400 bg-emerald-500/20";
                                    displayType = "Quiz Alert";
                                }

                                return (
                                    <div key={notif.id} className='bg-slate-700/50 rounded-xl p-4 border border-slate-600'>
                                        <div className='flex items-start justify-between mb-2'>
                                            <div className='flex items-center gap-2'>
                                                <span className={`text-xs font-medium px-2 py-1 rounded ${badgeStyles}`}>
                                                    {displayType}
                                                </span>
                                                {notif.targetClass && (
                                                    <span className="text-xs font-medium text-slate-300 bg-slate-600 px-2 py-1 rounded">
                                                        {notif.targetClass.name}
                                                    </span>
                                                )}
                                            </div>
                                            <span className='text-slate-500 text-xs shrink-0'>{formatDate(notif.createdAt)}</span>
                                        </div>
                                        <h4 className='text-white font-medium mb-1'>{notif.title}</h4>
                                        <p className='text-slate-400 text-sm mb-2'>{notif.message}</p>
                                        <p className='text-slate-500 text-xs text-right mt-2 border-t border-slate-600/50 pt-2'>
                                            Sent by {notif.author?.name}
                                        </p>
                                    </div>
                                )
                            })
                        )}

                        {hasMore && (
                            <div className="pt-4 pb-2 flex justify-center border-t border-slate-700/50 mt-4">
                                <button 
                                    onClick={loadMore} 
                                    disabled={isLoadingMore}
                                    className="px-6 py-2 bg-slate-700 hover:bg-slate-600 text-white text-sm font-medium rounded-full transition flex items-center gap-2 disabled:opacity-70"
                                >
                                    {isLoadingMore ? <Loader2 className="w-4 h-4 animate-spin" /> : 'Load Older Notifications'}
                                </button>
                            </div>
                        )}
                    </div>
                )}
            </div>
        </div>
    );
};

export default Notifications;