import React, { useState, useEffect } from 'react';
import { Loader2 } from 'lucide-react';

const QuizBuilder = ({ user }) => {
    const isAdmin = user?.role === 'ADMIN';

    const [title, setTitle] = useState('');
    const [classId, setClassId] = useState('');
    const [classes, setClasses] = useState([]);
    
    const [isPublishing, setIsPublishing] = useState(false);
    const [questions, setQuestions] = useState([
        { id: 1, type: 'mcq', text: '', options: ['', '', '', ''], answer: 0 }
    ]);

    useEffect(() => {
        const fetchClasses = async () => {
            const token = localStorage.getItem('zeronet_token');
            const res = await fetch(`${import.meta.env.VITE_API_URL}/api/content/classes`, {
                headers: { 'Authorization': `Bearer ${token}` }
            });
            const data = await res.json();
            if (data.success) setClasses(data.data);
        };
        fetchClasses();
    }, []);

    const addQuestion = (type) => {
        const newId = questions.length ? Math.max(...questions.map(q => q.id)) + 1 : 1;
        setQuestions([...questions, {
            id: newId,
            type,
            text: '',
            options: type === 'mcq' ? ['', '', '', ''] : undefined,
            expectedAnswer: type === 'short' ? '' : undefined,
            answer: type === 'mcq' ? 0 : undefined
        }]);
    };

    const removeQuestion = (id) => setQuestions(questions.filter(q => q.id !== id));

    const updateQuestion = (id, field, value) => {
        setQuestions(questions.map(q => q.id === id ? { ...q, [field]: value } : q));
    };

    const updateOption = (qId, optIndex, value) => {
        setQuestions(questions.map(q => {
            if (q.id === qId) {
                const newOptions = [...q.options];
                newOptions[optIndex] = value;
                return { ...q, options: newOptions };
            }
            return q;
        }));
    };

    const handlePublish = async () => {
        if (!title || !classId) return alert("Please add a title and select a class.");
        if (questions.some(q => !q.text)) return alert("Please fill out all question texts.");

        setIsPublishing(true);
        try {
            const token = localStorage.getItem('zeronet_token');
            const response = await fetch(`${import.meta.env.VITE_API_URL}/api/content/quiz`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Authorization': `Bearer ${token}`
                },
                body: JSON.stringify({ title, classId, questions })
            });

            const result = await response.json();
            if (result.success) {
                alert("Quiz Published Successfully!");
                setTitle('');
                setClassId('');
                setQuestions([{ id: 1, type: 'mcq', text: '', options: ['', '', '', ''], answer: 0 }]);
            } else {
                alert(result.error);
            }
        } catch {
            alert("Failed to connect to server.");
        } finally {
            setIsPublishing(false);
        }
    };

    return (
        <div className='fade-in space-y-6'>
            <div className='bg-slate-800 rounded-2xl p-6 border border-slate-700 flex flex-col md:flex-row gap-4'>
                <div className='flex-1'>
                    <label className='block text-sm font-medium text-slate-300 mb-1'>Quiz Title</label>
                    <input 
                        type="text" 
                        value={title}
                        onChange={(e) => setTitle(e.target.value)}
                        className='w-full px-4 py-2 bg-slate-700 border border-slate-600 rounded-xl text-white focus:outline-none focus:ring-2 focus:ring-blue-500' 
                        placeholder='e.g. Chapter 4 Mid-Term' 
                    />
                </div>
                <div className='flex-1'>
                    <label className='block text-sm font-medium text-slate-300 mb-1'>Assign to Class</label>
                    <select 
                        value={classId}
                        onChange={(e) => setClassId(e.target.value)}
                        className='w-full px-4 py-2 bg-slate-700 border border-slate-600 rounded-xl text-white focus:outline-none focus:ring-2 focus:ring-blue-500'
                    >
                        <option value="">Select Class...</option>
                        {isAdmin && <option value="ALL">Global (All Classes)</option>}
                        
                        {classes.map(c => <option key={c.id} value={c.id}>{c.name}</option>)}
                    </select>
                </div>
            </div>

            <div className='grid grid-cols-1 lg:grid-cols-3 gap-6'>
                <div className='lg:col-span-2 space-y-6'>
                    <div className='bg-slate-800 rounded-2xl p-6 border border-slate-700'>
                        <div className='flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 mb-4'>
                            <h3 className='text-lg font-semibold text-white'>Questions</h3>
                            <div className='flex flex-wrap gap-2 w-full sm:w-auto'>
                                <button onClick={() => addQuestion('mcq')} className='flex-1 sm:flex-none px-3 py-2 bg-blue-600 hover:bg-blue-500 text-white text-sm font-medium rounded-lg transition'>+ MCQ</button>
                                <button onClick={() => addQuestion('short')} className='flex-1 sm:flex-none px-3 py-2 bg-slate-700 hover:bg-slate-600 text-white text-sm font-medium rounded-lg transition'>+ Short Answer</button>
                            </div>
                        </div>

                        <div className='space-y-4'>
                            {questions.map((q, index) => (
                                <div key={q.id} className='bg-slate-700/50 rounded-xl p-4 border border-slate-600'>
                                    <div className='flex items-center justify-between mb-3'>
                                        <div className='flex items-center gap-3'>
                                            <span className='text-slate-400 font-medium'>Q{index + 1}.</span>
                                            <span className={`text-xs font-medium px-2 py-1 rounded ${q.type === 'mcq' ? 'text-blue-400 bg-blue-500/20' : 'text-emerald-400 bg-emerald-500/20'}`}>
                                                {q.type === 'mcq' ? 'MCQ' : 'Short Answer'}
                                            </span>
                                        </div>
                                        <button onClick={() => removeQuestion(q.id)} className='text-slate-400 hover:text-red-400 transition text-sm'>Remove</button>
                                    </div>

                                    <input 
                                        type="text" 
                                        value={q.text}
                                        onChange={(e) => updateQuestion(q.id, 'text', e.target.value)}
                                        className='w-full px-3 py-2 bg-slate-700 border border-slate-600 rounded-lg text-white mb-3 focus:outline-none focus:border-blue-500' 
                                        placeholder='Enter question' 
                                    />

                                    {q.type === 'mcq' ? (
                                        <div className='grid grid-cols-1 sm:grid-cols-2 gap-3'>
                                            {[0, 1, 2, 3].map(optIndex => (
                                                <div key={optIndex} className='flex items-center gap-2'>
                                                    <input 
                                                        type="radio" 
                                                        name={`q${q.id}`} 
                                                        checked={q.answer === optIndex}
                                                        onChange={() => updateQuestion(q.id, 'answer', optIndex)}
                                                        className='text-blue-500 shrink-0 w-4 h-4 cursor-pointer' 
                                                    />
                                                    <input 
                                                        type="text" 
                                                        value={q.options[optIndex]}
                                                        onChange={(e) => updateOption(q.id, optIndex, e.target.value)}
                                                        className='flex-1 px-3 py-2 bg-slate-700 border border-slate-600 rounded-lg text-white focus:outline-none focus:border-blue-500' 
                                                        placeholder={`Option ${optIndex + 1}`} 
                                                    />
                                                </div>
                                            ))}
                                        </div>
                                    ) : (
                                        <input 
                                            type='text' 
                                            value={q.expectedAnswer}
                                            onChange={(e) => updateQuestion(q.id, 'expectedAnswer', e.target.value)}
                                            className='w-full px-3 py-2 bg-slate-700 border border-slate-600 rounded-lg text-slate-400 focus:outline-none focus:border-blue-500' 
                                            placeholder='Expected answer (for grading reference)' 
                                        />
                                    )}
                                </div>
                            ))}
                        </div>
                    </div>
                </div>

                <div className='space-y-6'>
                    <div className='bg-slate-800 rounded-2xl p-6 border border-slate-700'>
                        <h3 className='text-lg font-semibold text-white mb-4'>Quiz Summary</h3>
                        <div className='space-y-3'>
                            <div className='flex justify-between text-sm'>
                                <span className='text-slate-400'>Total Questions</span>
                                <span className='text-white font-medium'>{questions.length}</span>
                            </div>
                            <div className='flex justify-between text-sm'>
                                <span className='text-slate-400'>MCQ</span>
                                <span className='text-white font-medium'>{questions.filter(q => q.type === 'mcq').length}</span>
                            </div>
                            <div className='flex justify-between text-sm'>
                                <span className='text-slate-400'>Short Answer</span>
                                <span className='text-white font-medium'>{questions.filter(q => q.type === 'short').length}</span>
                            </div>
                        </div>
                    </div>
                    <button 
                        onClick={handlePublish}
                        disabled={isPublishing}
                        className='w-full py-3 px-4 flex justify-center items-center gap-2 bg-linear-to-r from-blue-600 to-blue-700 hover:from-blue-500 text-white font-semibold rounded-xl shadow-lg transition disabled:opacity-70'
                    >
                        {isPublishing ? <Loader2 className="w-5 h-5 animate-spin" /> : 'Publish Quiz'}
                    </button>
                </div>
            </div>
        </div>
    )
}

export default QuizBuilder;