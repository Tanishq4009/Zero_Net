import React, { useState, useEffect } from 'react';
import { Upload, FileText, Video, HelpCircle, AlignLeft, Edit, Trash2, Library, X, Loader2, Save } from 'lucide-react';

const Lessons = ({ user }) => {
    const isAdmin = user?.role === 'ADMIN';
    const [lessons, setLessons] = useState([]);
    const [classes, setClasses] = useState([]);
    const [page, setPage] = useState(1);
    const [hasMore, setHasMore] = useState(false);
    const [isLoading, setIsLoading] = useState(true);
    const [isLoadingMore, setIsLoadingMore] = useState(false);
    const [selectedTypeFilter, setSelectedTypeFilter] = useState('All Types');
    const [isModalOpen, setIsModalOpen] = useState(false);
    const [isUploading, setIsUploading] = useState(false);
    const [formData, setFormData] = useState({ title: '', type: 'PDF', classId: '', file: null, textContent: '' });
    const [isEditModalOpen, setIsEditModalOpen] = useState(false);
    const [isUpdating, setIsUpdating] = useState(false);
    const [editData, setEditData] = useState({ id: '', title: '', textContent: '' });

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

    const fetchLessons = async (pageNum = 1, currentFilter = selectedTypeFilter) => {
        if (pageNum === 1) setIsLoading(true);
        else setIsLoadingMore(true);

        try {
            const token = localStorage.getItem('zeronet_token');
            // Sending page, limit, and type to the backend
            const url = `${import.meta.env.VITE_API_URL}/api/content/lessons?page=${pageNum}&limit=10&type=${currentFilter}`;
            
            const res = await fetch(url, {
                headers: { 'Authorization': `Bearer ${token}` }
            });
            const data = await res.json();

            if (data.success) {
                if (pageNum === 1) {
                    setLessons(data.data);
                } else {
                    setLessons(prev => [...prev, ...data.data]);
                }
                setHasMore(data.hasMore);
            }
        } catch (error) {
            console.error("Failed to fetch lessons", error);
        } finally {
            setIsLoading(false);
            setIsLoadingMore(false);
        }
    };

    // Initial Mount
    useEffect(() => {
        fetchClasses();
        // The fetchLessons call is handled by the filter useEffect below
    }, []);

    // Re-fetch page 1 whenever the dropdown filter changes
    useEffect(() => {
        setPage(1);
        fetchLessons(1, selectedTypeFilter);
    }, [selectedTypeFilter]);

    const loadMore = () => {
        const nextPage = page + 1;
        setPage(nextPage);
        fetchLessons(nextPage, selectedTypeFilter);
    };

    const handleUpload = async (e) => {
        e.preventDefault();
        setIsUploading(true);

        try {
            const token = localStorage.getItem('zeronet_token');
            const submitData = new FormData();
            submitData.append('title', formData.title);
            submitData.append('type', formData.type);
            submitData.append('classId', formData.classId);
            
            if (formData.file) {
                submitData.append('file', formData.file);
            }

            const response = await fetch(`${import.meta.env.VITE_API_URL}/api/content/lesson`, {
                method: 'POST',
                headers: { 'Authorization': `Bearer ${token}` },
                body: submitData
            });

            const result = await response.json();

            if (result.success) {
                if (formData.type === 'TEXT' && formData.textContent) {
                    await fetch(`${import.meta.env.VITE_API_URL}/api/content/lesson/${result.data.id}`, {
                        method: 'PUT',
                        headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${token}` },
                        body: JSON.stringify({ title: formData.title, textContent: formData.textContent })
                    });
                }

                setIsModalOpen(false);
                setFormData({ title: '', type: 'PDF', classId: '', file: null, textContent: '' });
                
                // Refresh list
                setPage(1);
                fetchLessons(1, selectedTypeFilter);
            } else {
                alert(result.error);
            }
        } catch {
            alert("Upload failed. Is the server running?");
        } finally {
            setIsUploading(false);
        }
    };

    const openEditModal = async (lesson) => {
        let textToEdit = lesson.textContent || '';
        if (!textToEdit && lesson.contentUrl) {
            try {
                const response = await fetch(lesson.contentUrl);
                textToEdit = await response.text();
            } catch (error) {
                console.error("Failed to read cloud file", error);
                alert("Could not load the file contents from the cloud.");
            }
        }
        
        setEditData({ id: lesson.id, title: lesson.title, textContent: textToEdit });
        setIsEditModalOpen(true);
    };

    const handleUpdateLesson = async (e) => {
        e.preventDefault();
        setIsUpdating(true);
        try {
            const token = localStorage.getItem('zeronet_token');
            const response = await fetch(`${import.meta.env.VITE_API_URL}/api/content/lesson/${editData.id}`, {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${token}` },
                body: JSON.stringify({ title: editData.title, textContent: editData.textContent })
            });
            const result = await response.json();
            if (result.success) {
                setIsEditModalOpen(false);
                // Refresh to show updated title
                setPage(1);
                fetchLessons(1, selectedTypeFilter);
            } else alert(result.error);
        } catch { 
            alert("Failed to save changes."); 
        } finally { 
            setIsUpdating(false); 
        }
    };

    const handleDeleteLesson = async (lessonId) => {
        if (!globalThis.confirm("Are you sure you want to permanently delete this content?")) return;
        try {
            const token = localStorage.getItem('zeronet_token');
            const response = await fetch(`${import.meta.env.VITE_API_URL}/api/content/lesson/${lessonId}`, {
                method: 'DELETE',
                headers: { 'Authorization': `Bearer ${token}` }
            });
            if (response.ok) {
                setPage(1);
                fetchLessons(1, selectedTypeFilter);
            }
        } catch {
            alert("An error occurred while trying to delete.");
        }
    };

    const getIconForType = (type) => {
        switch (type) {
            case 'PDF': return FileText;
            case 'VIDEO': return Video;
            case 'QUIZ': return HelpCircle;
            case 'TEXT': return AlignLeft;
            default: return FileText;
        }
    };

    const getTypeColor = (type) => {
        switch (type) {
            case 'PDF': return { bg: 'rgba(59, 130, 246, 0.2)', text: '#60a5fa' }; 
            case 'VIDEO': return { bg: 'rgba(168, 85, 247, 0.2)', text: '#c084fc' }; 
            case 'QUIZ': return { bg: 'rgba(16, 185, 129, 0.2)', text: '#34d399' }; 
            case 'TEXT': return { bg: 'rgba(245, 158, 11, 0.2)', text: '#fbbf24' }; 
            default: return { bg: 'rgba(59, 130, 246, 0.2)', text: '#60a5fa' };
        }
    };

    return (
        <>
            <div className='fade-in'>
                <div className='flex flex-col lg:flex-row items-start lg:items-center justify-between gap-4 mb-6'>
                    <div className='flex flex-wrap items-center gap-3 w-full lg:w-auto'>
                        <select value={selectedTypeFilter} onChange={(e) => setSelectedTypeFilter(e.target.value)} className='w-full sm:w-auto bg-slate-700 border border-slate-600 rounded-xl px-4 py-2 text-white focus:outline-none focus:ring-2 focus:ring-blue-500'>
                            <option value="All Types">All Types</option>
                            <option value="PDF">PDFs</option>
                            <option value="VIDEO">Videos</option>
                            <option value="QUIZ">Quizzes</option>
                            <option value="TEXT">Text</option>
                        </select>
                    </div>

                    <button onClick={() => setIsModalOpen(true)} className='w-full lg:w-auto flex items-center justify-center gap-2 px-4 py-2 bg-blue-600 hover:bg-blue-500 text-white font-medium rounded-xl transition shadow-lg shadow-blue-500/20'>
                        <Upload className="w-5 h-5 shrink-0" /> Upload Content
                    </button>
                </div>
                
                <div className='bg-slate-800 rounded-2xl border border-slate-700 overflow-hidden flex flex-col'>
                    <div className="overflow-x-auto">
                        <table className='w-full min-w-200'>
                            <thead className='bg-slate-700/50'>
                                <tr>
                                    <th className='px-6 py-4 text-left text-sm font-semibold text-slate-300'>Title</th>
                                    <th className='px-6 py-4 text-left text-sm font-semibold text-slate-300'>Type</th>
                                    <th className='px-6 py-4 text-left text-sm font-semibold text-slate-300'>Class</th>
                                    <th className='px-6 py-4 text-left text-sm font-semibold text-slate-300'>Actions</th>
                                </tr>
                            </thead>
                            
                            {!isLoading && (
                                <tbody className='divide-y divide-slate-700'>
                                    {lessons.map((lesson) => {
                                        const typeColors = getTypeColor(lesson.type);
                                        const TypeIcon = getIconForType(lesson.type);

                                        return (
                                            <tr key={lesson.id} className='hover:bg-slate-700/30 transition'>
                                                <td className='px-6 py-4'>
                                                    <div className='flex items-center gap-3'>
                                                        <div className='w-10 h-10 rounded-lg flex items-center justify-center shrink-0' style={{ backgroundColor: typeColors.bg, color: typeColors.text }}>
                                                            <TypeIcon className="w-5 h-5" />
                                                        </div>
                                                        <div>
                                                            <p className='text-white font-medium'>{lesson.title}</p>
                                                            <p className='text-slate-400 text-xs'>Uploaded by {lesson.author?.name || 'Unknown'}</p>
                                                        </div>
                                                    </div>
                                                </td>
                                                <td className='px-6 py-4'>
                                                    <span className='px-3 py-1 text-xs font-medium rounded-full inline-block' style={{ backgroundColor: typeColors.bg, color: typeColors.text }}>
                                                        {lesson.type}
                                                    </span>
                                                </td>
                                                <td className='px-6 py-4 text-slate-300'>
                                                    {lesson.classId === null ? <span className="text-blue-400 font-medium">Global</span> : (lesson.class?.name || 'Unassigned')}
                                                </td>
                                                <td className='px-6 py-4'>
                                                    <div className='flex items-center gap-2'>
                                                        {lesson.contentUrl && (
                                                            <a href={lesson.contentUrl} target="_blank" rel="noreferrer" className='p-2 text-blue-400 hover:bg-slate-600 rounded-lg transition' title="View File">
                                                                <FileText className="w-4 h-4" />
                                                            </a>
                                                        )}
                                                        
                                                        {lesson.type === 'TEXT' && (
                                                            <button onClick={() => openEditModal(lesson)} className='p-2 text-slate-400 hover:text-white hover:bg-slate-600 rounded-lg transition' title="Edit Text Content">
                                                                <Edit className="w-4 h-4" />
                                                            </button>
                                                        )}

                                                        <button onClick={() => handleDeleteLesson(lesson.id)} className='p-2 text-slate-400 hover:text-red-400 hover:bg-slate-600 rounded-lg transition' title="Delete Content">
                                                            <Trash2 className="w-4 h-4" />
                                                        </button>
                                                    </div>
                                                </td>
                                            </tr>
                                        )
                                    })}
                                </tbody>
                            )}
                        </table>
                    </div>

                    {isLoading && (
                        <div className="flex justify-center items-center py-12"><Loader2 className="w-8 h-8 animate-spin text-blue-500" /></div>
                    )}

                    {!isLoading && lessons.length === 0 && (
                        <div className="p-8 text-center text-slate-400">
                            <Library className="w-12 h-12 mx-auto mb-3 opacity-50" />
                            <p>No {selectedTypeFilter !== 'All Types' ? selectedTypeFilter : 'content'} uploaded yet.</p>
                        </div>
                    )}

                    {/* Load More Button */}
                    {!isLoading && hasMore && (
                        <div className="p-4 border-t border-slate-700 flex justify-center bg-slate-800/50">
                            <button 
                                onClick={loadMore} 
                                disabled={isLoadingMore}
                                className="px-6 py-2 bg-slate-700 hover:bg-slate-600 text-white text-sm font-medium rounded-full transition flex items-center gap-2 disabled:opacity-70"
                            >
                                {isLoadingMore ? <Loader2 className="w-4 h-4 animate-spin" /> : 'Load Older Lessons'}
                            </button>
                        </div>
                    )}
                </div>
            </div>

            {/* CREATE MODAL */}
            {isModalOpen && (
                <div className="fixed inset-0 z-100 bg-black/60 backdrop-blur-sm flex justify-center p-4 overflow-y-auto">
                    <div className="bg-slate-800 border border-slate-700 rounded-2xl p-6 w-full max-w-md shadow-2xl fade-in flex flex-col my-auto max-h-full">
                        <div className="flex justify-between items-center mb-6 shrink-0">
                            <h2 className="text-xl font-bold text-white">Upload Lesson</h2>
                            <button onClick={() => setIsModalOpen(false)} className="text-slate-400 hover:text-white transition bg-slate-700/50 hover:bg-slate-700 p-2 rounded-lg">
                                <X className="w-5 h-5" />
                            </button>
                        </div>
                        <form onSubmit={handleUpload} className="space-y-4 overflow-y-auto pr-2">
                            <div>
                                <label className="block text-sm font-medium text-slate-300 mb-1">Title</label>
                                <input required type="text" value={formData.title} onChange={(e) => setFormData({ ...formData, title: e.target.value })} className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-2 text-white focus:outline-none focus:ring-2 focus:ring-blue-500" placeholder="e.g. Intro to Algebra" />
                            </div>
                            <div className="grid grid-cols-2 gap-4">
                                <div>
                                    <label className="block text-sm font-medium text-slate-300 mb-1">Type</label>
                                    <select value={formData.type} onChange={(e) => setFormData({ ...formData, type: e.target.value })} className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-2 text-white focus:outline-none focus:ring-2 focus:ring-blue-500">
                                        <option value="PDF">PDF Document</option>
                                        <option value="VIDEO">Video</option>
                                        <option value="TEXT">Text Content</option>
                                    </select>
                                </div>
                                <div>
                                    <label className="block text-sm font-medium text-slate-300 mb-1">Class</label>
                                    <select required value={formData.classId} onChange={(e) => setFormData({ ...formData, classId: e.target.value })} className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-2 text-white focus:outline-none focus:ring-2 focus:ring-blue-500">
                                        <option value="">Select Class...</option>
                                        {isAdmin && <option value="ALL">Global (All Classes)</option>}
                                        {classes.map(c => <option key={c.id} value={c.id}>{c.name}</option>)}
                                    </select>
                                </div>
                            </div>

                            {formData.type === 'TEXT' ? (
                                <div>
                                    <label className="block text-sm font-medium text-slate-300 mb-1">Lesson Content</label>
                                    <textarea required rows="6" value={formData.textContent} onChange={(e) => setFormData({ ...formData, textContent: e.target.value })} className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-2 text-white focus:outline-none focus:ring-2 focus:ring-blue-500" placeholder="Type your lesson here..."></textarea>
                                </div>
                            ) : (
                                <div>
                                    <label className="block text-sm font-medium text-slate-300 mb-1">File</label>
                                    <input required type="file" onChange={(e) => setFormData({ ...formData, file: e.target.files[0] })} className="w-full text-sm text-slate-400 file:mr-4 file:py-2 file:px-4 file:rounded-xl file:border-0 file:text-sm file:font-semibold file:bg-blue-500/10 file:text-blue-400 hover:file:bg-blue-500/20 transition cursor-pointer" />
                                </div>
                            )}

                            <button type="submit" disabled={isUploading} className="w-full mt-4 flex justify-center items-center gap-2 py-3 bg-blue-600 hover:bg-blue-500 text-white rounded-xl font-medium transition disabled:opacity-70 disabled:cursor-not-allowed">
                                {isUploading ? <Loader2 className="w-5 h-5 animate-spin" /> : 'Publish Lesson'}
                            </button>
                        </form>
                    </div>
                </div>
            )}

            {/* EDIT MODAL */}
            {isEditModalOpen && (
                <div className="fixed inset-0 z-100 bg-black/60 backdrop-blur-sm flex justify-center p-4 sm:p-8 overflow-y-auto">
                    <div className="bg-slate-800 border border-slate-700 rounded-2xl w-full max-w-4xl shadow-2xl fade-in flex flex-col my-auto max-h-[90vh]">
                        <div className="flex justify-between items-center p-6 border-b border-slate-700 shrink-0">
                            <div>
                                <h2 className="text-xl font-bold text-white">Edit Lesson Content</h2>
                                <p className="text-slate-400 text-sm mt-1">Make changes to your text lesson.</p>
                            </div>
                            <button onClick={() => setIsEditModalOpen(false)} className="text-slate-400 hover:text-white transition bg-slate-700/50 hover:bg-slate-700 p-2 rounded-lg">
                                <X className="w-6 h-6" />
                            </button>
                        </div>
                        
                        <form onSubmit={handleUpdateLesson} className="flex flex-col flex-1 overflow-hidden p-6 gap-4">
                            <div>
                                <label className="block text-sm font-medium text-slate-300 mb-1">Lesson Title</label>
                                <input required type="text" value={editData.title} onChange={(e) => setEditData({...editData, title: e.target.value})} className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-2.5 text-white focus:ring-2 focus:ring-blue-500" />
                            </div>
                            
                            <div className="flex flex-col flex-1 min-h-75">
                                <label className="block text-sm font-medium text-slate-300 mb-1">Content</label>
                                <textarea required value={editData.textContent} onChange={(e) => setEditData({...editData, textContent: e.target.value})} className="w-full flex-1 bg-slate-700 border border-slate-600 rounded-xl px-4 py-4 text-white focus:outline-none focus:ring-2 focus:ring-blue-500 resize-none font-sans leading-relaxed"></textarea>
                            </div>

                            <div className="flex gap-3 pt-4 border-t border-slate-700 mt-2 shrink-0">
                                <button type="submit" disabled={isUpdating} className="flex-1 py-3 bg-emerald-600 hover:bg-emerald-500 text-white rounded-xl font-medium transition flex justify-center items-center gap-2">
                                    {isUpdating ? <Loader2 className="w-5 h-5 animate-spin" /> : <><Save className="w-5 h-5" /> Save Changes</>}
                                </button>
                            </div>
                        </form>
                    </div>
                </div>
            )}
        </>
    );
};

export default Lessons;