import React, { useState, useEffect } from 'react';
import { UserPlus, Mail, BookOpen, Key, X, Loader2, ShieldCheck, Save, Edit } from 'lucide-react';

const Teachers = ({ user }) => {
    const isAdmin = user?.role === 'ADMIN';
    const [teachers, setTeachers] = useState([]);
    const [classes, setClasses] = useState([]);
    const [isLoading, setIsLoading] = useState(true);
    const [isModalOpen, setIsModalOpen] = useState(false);
    const [isSubmitting, setIsSubmitting] = useState(false);
    const [formData, setFormData] = useState({ name: '', email: '', password: '' });
    const [isEditModalOpen, setIsEditModalOpen] = useState(false);
    const [isUpdating, setIsUpdating] = useState(false);
    const [editData, setEditData] = useState({ id: '', name: '', email: '' });
    const [selectedClasses, setSelectedClasses] = useState([]);

    const fetchData = async () => {
        try {
            const token = localStorage.getItem('zeronet_token');
            const headers = { 'Authorization': `Bearer ${token}` };

            const [teachersRes, classesRes] = await Promise.all([
                fetch(`${import.meta.env.VITE_API_URL}/api/admin/teachers-list`, { headers }),
                fetch(`${import.meta.env.VITE_API_URL}/api/content/classes`, { headers })
            ]);

            const teachersData = await teachersRes.json();
            const classesData = await classesRes.json();

            if (teachersData.success) setTeachers(teachersData.data);
            if (classesData.success) setClasses(classesData.data);
        } catch (error) {
            console.error("Failed to fetch data", error);
        } finally {
            setIsLoading(false);
        }
    };

    useEffect(() => {
        if (isAdmin) fetchData();
    }, [isAdmin]);

    const handleCheckboxChange = (classId) => {
        setSelectedClasses(prev =>
            prev.includes(classId)
                ? prev.filter(id => id !== classId)
                : [...prev, classId]
        );
    };

    const openRegisterModal = () => {
        setFormData({ name: '', email: '', password: '' });
        setSelectedClasses([]);
        setIsModalOpen(true);
    };

    const handleRegister = async (e) => {
        e.preventDefault();
        setIsSubmitting(true);

        try {
            const token = localStorage.getItem('zeronet_token');
            const response = await fetch(`${import.meta.env.VITE_API_URL}/api/admin/teacher`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Authorization': `Bearer ${token}`
                },
                body: JSON.stringify({
                    name: formData.name,
                    email: formData.email,
                    password: formData.password,
                    assignToClasses: selectedClasses
                })
            });

            const result = await response.json();

            if (result.success) {
                setIsModalOpen(false);
                fetchData();
            } else {
                alert(result.error);
            }
        } catch {
            alert("Failed to register teacher. Please check your connection.");
        } finally {
            setIsSubmitting(false);
        }
    };

    const openEditModal = (teacher) => {
        setEditData({ id: teacher.id, name: teacher.name, email: teacher.email });
        setSelectedClasses(teacher.classesTaught ? teacher.classesTaught.map(c => c.id) : []);
        setIsEditModalOpen(true);
    };

    const handleUpdate = async (e) => {
        e.preventDefault();
        setIsUpdating(true);

        try {
            const token = localStorage.getItem('zeronet_token');
            const response = await fetch(`${import.meta.env.VITE_API_URL}/api/admin/teacher/${editData.id}`, {
                method: 'PUT',
                headers: {
                    'Content-Type': 'application/json',
                    'Authorization': `Bearer ${token}`
                },
                body: JSON.stringify({
                    name: editData.name,
                    email: editData.email,
                    assignToClasses: selectedClasses
                })
            });

            const result = await response.json();

            if (result.success) {
                setIsEditModalOpen(false);
                fetchData();
            } else {
                alert(result.error);
            }
        } catch {
            alert("Failed to update teacher. Please check your connection.");
        } finally {
            setIsUpdating(false);
        }
    };

    const handleRevoke = async (teacherId) => {
        if (!globalThis.confirm("Are you sure? This will permanently remove this teacher's access and unassign them from all classes.")) return;

        try {
            const token = localStorage.getItem('zeronet_token');
            const response = await fetch(`${import.meta.env.VITE_API_URL}/api/admin/teacher/${teacherId}`, {
                method: 'DELETE',
                headers: { 'Authorization': `Bearer ${token}` }
            });

            const result = await response.json();
            if (result.success) {
                fetchData();
            } else {
                alert(result.error);
            }
        } catch {
            alert("Failed to revoke access.");
        }
    };

    if (!isAdmin) {
        return (
            <div className="flex flex-col items-center justify-center h-64 text-slate-400">
                <ShieldCheck className="w-12 h-12 mb-4 text-slate-500 opacity-50" />
                <p>You do not have permission to view this directory.</p>
            </div>
        );
    }

    if (isLoading) {
        return (
            <div className="flex justify-center items-center h-64">
                <Loader2 className="w-8 h-8 animate-spin text-blue-500" />
            </div>
        );
    }

    return (
        <>
            <div className='fade-in space-y-6'>
                <div className='flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 mb-6'>
                    <button
                        onClick={openRegisterModal}
                        className='w-full sm:w-auto flex items-center justify-center gap-2 px-4 py-2 bg-blue-600 hover:bg-blue-500 text-white font-medium rounded-xl transition shadow-lg shadow-blue-500/20'
                    >
                        <UserPlus className="w-5 h-5 shrink-0" /> Register New Teacher
                    </button>
                </div>

                <div className='grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6'>
                    {teachers.length === 0 ? (
                        <div className="col-span-full p-8 text-center text-slate-400 bg-slate-800 rounded-2xl border border-slate-700">
                            No teachers registered yet. Click "Register New Teacher" to add staff.
                        </div>
                    ) : (
                        teachers.map((teacher) => (
                            <div key={teacher.id} className='bg-slate-800 rounded-2xl p-6 border border-slate-700 hover:border-slate-600 transition flex flex-col'>
                                <div className="flex items-center gap-4 mb-4">
                                    <div className='w-14 h-14 rounded-full bg-linear-to-br from-blue-500 to-blue-700 flex items-center justify-center text-white text-xl font-bold shadow-lg shrink-0'>
                                        {teacher.name.charAt(0).toUpperCase()}
                                    </div>
                                    <div className="min-w-0 flex-1">
                                        <h3 className='text-lg font-bold text-white truncate'>{teacher.name}</h3>
                                        <div className='flex items-center gap-1.5 text-slate-400 text-sm'>
                                            <Mail className="w-3.5 h-3.5 shrink-0" />
                                            <span className="truncate">{teacher.email}</span>
                                        </div>
                                    </div>
                                </div>

                                <div className="mt-2 flex-1">
                                    <h4 className="text-sm font-medium text-slate-300 mb-2 flex items-center gap-2">
                                        <BookOpen className="w-4 h-4 text-emerald-400" /> Assigned Classes
                                    </h4>
                                    {teacher.classesTaught && teacher.classesTaught.length > 0 ? (
                                        <div className="flex flex-wrap gap-2">
                                            {teacher.classesTaught.map((cls, idx) => (
                                                <span key={idx} className="px-2 py-1 bg-slate-700 text-slate-300 text-xs rounded-md border border-slate-600">
                                                    {cls.name}
                                                </span>
                                            ))}
                                        </div>
                                    ) : (
                                        <p className="text-slate-500 text-sm italic">No classes assigned yet.</p>
                                    )}
                                </div>

                                <div className='flex gap-2 mt-6 pt-4 border-t border-slate-700'>
                                    <button
                                        onClick={() => openEditModal(teacher)}
                                        className='flex-1 py-2 bg-slate-700 hover:bg-slate-600 text-white text-sm font-medium rounded-lg transition flex justify-center items-center gap-2'
                                    >
                                        <Edit className="w-4 h-4" /> Edit
                                    </button>
                                    <button
                                        onClick={() => handleRevoke(teacher.id)}
                                        className='flex-1 py-2 bg-slate-700 hover:bg-red-500/20 hover:text-red-400 text-white text-sm font-medium rounded-lg transition'
                                    >
                                        Revoke
                                    </button>
                                </div>
                            </div>
                        ))
                    )}
                </div>
            </div>

            {isModalOpen && (
                <div className="fixed inset-0 z-100 bg-black/60 backdrop-blur-sm flex items-center justify-center p-4">
                    <div className="bg-slate-800 border border-slate-700 rounded-2xl w-full max-w-lg shadow-2xl flex flex-col max-h-[90vh] overflow-hidden">
                        <div className="flex justify-between items-center p-6 border-b border-slate-700 shrink-0">
                            <div>
                                <h2 className="text-xl font-bold text-white flex items-center gap-2">
                                    <ShieldCheck className="w-5 h-5 text-blue-400" /> Register Teacher
                                </h2>
                                <p className="text-slate-400 text-sm mt-1">Create an account and assign classes.</p>
                            </div>
                            <button onClick={() => setIsModalOpen(false)} className="text-slate-400 hover:text-white transition bg-slate-700/50 hover:bg-slate-700 p-2 rounded-lg">
                                <X className="w-5 h-5" />
                            </button>
                        </div>

                        <form onSubmit={handleRegister} className="overflow-y-auto p-6 space-y-5">
                            <div className="space-y-4">
                                <div>
                                    <label className="block text-sm font-medium text-slate-300 mb-1">Full Name</label>
                                    <input required type="text" value={formData.name} onChange={(e) => setFormData({ ...formData, name: e.target.value })} className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-3 text-white focus:outline-none focus:ring-2 focus:ring-blue-500" placeholder="e.g. Mr. Sharma" />
                                </div>
                                <div>
                                    <label className="block text-sm font-medium text-slate-300 mb-1">Email Address</label>
                                    <div className="relative">
                                        <Mail className="absolute left-3 top-3.5 w-5 h-5 text-slate-400" />
                                        <input required type="email" value={formData.email} onChange={(e) => setFormData({ ...formData, email: e.target.value })} className="w-full bg-slate-700 border border-slate-600 rounded-xl pl-10 pr-4 py-3 text-white focus:outline-none focus:ring-2 focus:ring-blue-500" placeholder="teacher@school.edu" />
                                    </div>
                                </div>
                                <div>
                                    <label className="block text-sm font-medium text-slate-300 mb-1">Temporary Password</label>
                                    <div className="relative">
                                        <Key className="absolute left-3 top-3.5 w-5 h-5 text-slate-400" />
                                        <input required type="password" value={formData.password} onChange={(e) => setFormData({ ...formData, password: e.target.value })} className="w-full bg-slate-700 border border-slate-600 rounded-xl pl-10 pr-4 py-3 text-white focus:outline-none focus:ring-2 focus:ring-blue-500" placeholder="••••••••" />
                                    </div>
                                </div>
                            </div>

                            <div className="pt-4 border-t border-slate-700">
                                <label className="block text-sm font-medium text-slate-300 mb-3">Assign to Classes (Optional)</label>
                                <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 max-h-40 overflow-y-auto pr-2">
                                    {classes.length === 0 ? (
                                        <p className="text-slate-500 text-sm col-span-full">No active classes found.</p>
                                    ) : (
                                        classes.map(cls => (
                                            <label key={cls.id} className={`flex items-center gap-3 p-3 rounded-lg border cursor-pointer transition ${selectedClasses.includes(cls.id) ? 'bg-blue-500/10 border-blue-500' : 'bg-slate-700/50 border-slate-600 hover:border-slate-500'}`}>
                                                <input type="checkbox" checked={selectedClasses.includes(cls.id)} onChange={() => handleCheckboxChange(cls.id)} className="w-4 h-4 text-blue-600 bg-slate-800 border-slate-500 rounded focus:ring-blue-500 focus:ring-2 cursor-pointer" />
                                                <div>
                                                    <p className="text-sm font-medium text-white">{cls.name}</p>
                                                    <p className="text-xs text-slate-400">{cls.subject}</p>
                                                </div>
                                            </label>
                                        ))
                                    )}
                                </div>
                            </div>

                            <button type="submit" disabled={isSubmitting} className="w-full mt-4 flex justify-center items-center gap-2 py-3 bg-blue-600 hover:bg-blue-500 text-white rounded-xl font-medium transition disabled:opacity-70 disabled:cursor-not-allowed">
                                {isSubmitting ? <Loader2 className="w-5 h-5 animate-spin" /> : 'Register Teacher'}
                            </button>
                        </form>
                    </div>
                </div>
            )}

            {/* EDIT MODAL */}
            {isEditModalOpen && (
                <div className="fixed inset-0 z-100 bg-black/60 backdrop-blur-sm flex items-center justify-center p-4">
                    <div className="bg-slate-800 border border-slate-700 rounded-2xl w-full max-w-lg shadow-2xl flex flex-col max-h-[90vh] overflow-hidden">
                        <div className="flex justify-between items-center p-6 border-b border-slate-700 shrink-0">
                            <div>
                                <h2 className="text-xl font-bold text-white flex items-center gap-2">
                                    <Edit className="w-5 h-5 text-blue-400" /> Edit Teacher
                                </h2>
                                <p className="text-slate-400 text-sm mt-1">Update information and reassigned classes.</p>
                            </div>
                            <button onClick={() => setIsEditModalOpen(false)} className="text-slate-400 hover:text-white transition bg-slate-700/50 hover:bg-slate-700 p-2 rounded-lg">
                                <X className="w-5 h-5" />
                            </button>
                        </div>

                        <form onSubmit={handleUpdate} className="overflow-y-auto p-6 space-y-5">
                            <div className="space-y-4">
                                <div>
                                    <label className="block text-sm font-medium text-slate-300 mb-1">Full Name</label>
                                    <input required type="text" value={editData.name} onChange={(e) => setEditData({ ...editData, name: e.target.value })} className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-3 text-white focus:outline-none focus:ring-2 focus:ring-blue-500" />
                                </div>
                                <div>
                                    <label className="block text-sm font-medium text-slate-300 mb-1">Email Address</label>
                                    <div className="relative">
                                        <Mail className="absolute left-3 top-3.5 w-5 h-5 text-slate-400" />
                                        <input required type="email" value={editData.email} onChange={(e) => setEditData({ ...editData, email: e.target.value })} className="w-full bg-slate-700 border border-slate-600 rounded-xl pl-10 pr-4 py-3 text-white focus:outline-none focus:ring-2 focus:ring-blue-500" />
                                    </div>
                                </div>
                            </div>

                            <div className="pt-4 border-t border-slate-700">
                                <label className="block text-sm font-medium text-slate-300 mb-3">Reassign Classes</label>
                                <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 max-h-40 overflow-y-auto pr-2">
                                    {classes.length === 0 ? (
                                        <p className="text-slate-500 text-sm col-span-full">No active classes found.</p>
                                    ) : (
                                        classes.map(cls => (
                                            <label key={cls.id} className={`flex items-center gap-3 p-3 rounded-lg border cursor-pointer transition ${selectedClasses.includes(cls.id) ? 'bg-blue-500/10 border-blue-500' : 'bg-slate-700/50 border-slate-600 hover:border-slate-500'}`}>
                                                <input type="checkbox" checked={selectedClasses.includes(cls.id)} onChange={() => handleCheckboxChange(cls.id)} className="w-4 h-4 text-blue-600 bg-slate-800 border-slate-500 rounded focus:ring-blue-500 focus:ring-2 cursor-pointer" />
                                                <div>
                                                    <p className="text-sm font-medium text-white">{cls.name}</p>
                                                    <p className="text-xs text-slate-400">{cls.subject}</p>
                                                </div>
                                            </label>
                                        ))
                                    )}
                                </div>
                            </div>

                            <button type="submit" disabled={isUpdating} className="w-full mt-4 flex justify-center items-center gap-2 py-3 bg-emerald-600 hover:bg-emerald-500 text-white rounded-xl font-medium transition disabled:opacity-70 disabled:cursor-not-allowed">
                                {isUpdating ? <Loader2 className="w-5 h-5 animate-spin" /> : <><Save className="w-5 h-5" /> Save Changes</>}
                            </button>
                        </form>
                    </div>
                </div>
            )}
        </>
    );
};

export default Teachers;