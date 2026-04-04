import React, { useState, useEffect, Suspense, lazy } from 'react';
import { Loader2 } from 'lucide-react';
import Login from './components/Login';
import Sidebar from './components/Sidebar';
import Header from './components/Header';

const Dashboard = lazy(() => import('./components/sections/Dashboard'));
const Classes = lazy(() => import('./components/sections/Classes'));
const Lessons = lazy(() => import('./components/sections/Lessons'));
const QuizBuilder = lazy(() => import('./components/sections/QuizBuilder'));
const Analytics = lazy(() => import('./components/sections/Analytics'));
const Notifications = lazy(() => import('./components/sections/Notifications'));
const Settings = lazy(() => import('./components/sections/Settings'));
const Teachers = lazy(() => import('./components/sections/Teachers'));

function App() {
  const [user, setUser] = useState(null);
  const [currentSection, setCurrentSection] = useState('dashboard');
  const [isSidebarOpen, setIsSidebarOpen] = useState(false);
  const [isCheckingAuth, setIsCheckingAuth] = useState(true);

  useEffect(() => {
    const verifySession = async () => {
      const token = localStorage.getItem('zeronet_token');
      if(!token) {
        setIsCheckingAuth(false);
        return;
      }
      try {
        const response = await fetch(`${import.meta.env.VITE_API_URL}/api/auth/me`, {
          headers: { 'Authorization': `Bearer ${token}`}
        });
        const result = await response.json();
        if(result.success) {
          setUser(result.data);
        } else {
          localStorage.removeItem('zeronet_token');
        }
      } catch {
        localStorage.removeItem('zeronet_token');
      } finally {
        setIsCheckingAuth(false);
      }
    };
    verifySession();
  }, []);

  const handleLogin = (userData) => setUser(userData);
  const handleLogout = () => {
    setUser(null);
    setCurrentSection('dashboard');
    localStorage.removeItem('zeronet_token');
  };

  if(isCheckingAuth) {
    return (
      <div className='min-h-screen bg-slate-900 flex justify-center items-center'>
        <Loader2 className='w-8 h-8 animate-spin text-blue-500' />
      </div>
    );
  }

  if(!user) {
    return <Login onLogin={handleLogin} />;
  }

  const renderSection = () => {
    switch(currentSection) {
      case 'dashboard': return <Dashboard user={user} onLogout={handleLogout} />;
      case 'classes': return <Classes user={user} />;
      case 'lessons': return <Lessons user={user} />;
      case 'quiz-builder': return <QuizBuilder user={user} />;
      case 'analytics': return <Analytics user={user} />;
      case 'notifications': return <Notifications user={user} />;
      case 'teachers': return user.role === 'ADMIN' ? <Teachers user={user} /> : <Dashboard user={user} onLogout={handleLogout} />;
      case 'settings': return <Settings user={user} />;
      default: return <Dashboard user={user} onLogout={handleLogout} />;
    }
  };

  return (
    <div className='flex h-full'>
      <Sidebar 
        user={user} 
        onLogout={handleLogout} 
        currentSection={currentSection} 
        setCurrentSection={setCurrentSection} 
        isSidebarOpen={isSidebarOpen}
        setIsSidebarOpen={setIsSidebarOpen}
      />
      <main className='flex-1 overflow-y-auto relative flex flex-col w-full'>
        <Header 
          currentSection={currentSection} 
          setIsSidebarOpen={setIsSidebarOpen} 
        />
        <div className='p-4 md:p-8 flex-1 flex flex-col'>
          {/* 3. Suspense Boundary: Shows a loader while Vite downloads the requested chunk */}
          <Suspense fallback={
            <div className="flex-1 flex justify-center items-center">
              <Loader2 className="w-8 h-8 animate-spin text-blue-500" />
            </div>
          }>
            {renderSection()}
          </Suspense>
        </div>
      </main>
    </div>
  );
}

export default App;