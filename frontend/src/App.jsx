import React, { useState, useEffect } from "react";
import { Loader2 } from "lucide-react";
import Login from "./components/Login";
import Sidebar from "./components/Sidebar";
import Header from "./components/Header";
import Dashboard from "./components/sections/Dashboard";
import Classes from "./components/sections/Classes";
import Lessons from "./components/sections/Lessons";
import QuizBuilder from "./components/sections/QuizBuilder";
import Analytics from "./components/sections/Analytics";
import Notifications from "./components/sections/Notifications";
import Settings from "./components/sections/Settings";
import Teachers from "./components/sections/Teachers";

function App() {
  const [user, setUser] = useState(null);
  const [currentSection, setCurrentSection] = useState("dashboard");
  const [isSidebarOpen, setIsSidebarOpen] = useState(false);
  const [isCheckingAuth, setIsCheckingAuth] = useState(true);

  useEffect(() => {
    const verifySession = async () => {
      const token = localStorage.getItem("zeronet_token");
      if (!token) {
        setIsCheckingAuth(false);
        return;
      }
      try {
        const response = await fetch(
          `${import.meta.env.VITE_API_URL}/api/auth/me`,
          {
            headers: { Authorization: `Bearer ${token}` },
          },
        );
        const result = await response.json();
        if (result.success) {
          setUser(result.data);
        } else {
          localStorage.removeItem("zeronet_token");
        }
      } catch {
        localStorage.removeItem("zeronet_token");
      } finally {
        setIsCheckingAuth(false);
      }
    };
    verifySession();
  }, []);

  const handleLogin = (userData) => setUser(userData);
  const handleLogout = () => {
    setUser(null);
    setCurrentSection("dashboard");
    localStorage.removeItem("zeronet_token");
  };

  if (isCheckingAuth) {
    return (
      <div className="min-h-screen bg-slate-900 flex justify-center items-center">
        <Loader2 className="w-8 h-8 animate-spin text-blue-500" />
      </div>
    );
  }

  if (!user) {
    return <Login onLogin={handleLogin} />;
  }

  const renderSection = () => {
    switch (currentSection) {
      case "dashboard":
        return <Dashboard user={user} onLogout={handleLogout} />;
      case "classes":
        return <Classes user={user} />;
      case "lessons":
        return <Lessons user={user} />;
      case "quiz-builder":
        return <QuizBuilder user={user} />;
      case "analytics":
        return <Analytics user={user} />;
      case "notifications":
        return <Notifications user={user} />;
      case "teachers":
        return user.role === "ADMIN" ? (
          <Teachers user={user} />
        ) : (
          <Dashboard user={user} onLogout={handleLogout} />
        );
      case "settings":
        return <Settings user={user} />;
      default:
        return <Dashboard user={user} onLogout={handleLogout} />;
    }
  };

  return (
    <div className="flex h-full">
      <Sidebar
        user={user}
        onLogout={handleLogout}
        currentSection={currentSection}
        setCurrentSection={setCurrentSection}
        isSidebarOpen={isSidebarOpen}
        setIsSidebarOpen={setIsSidebarOpen}
      />
      <main className="flex-1 overflow-y-auto relative flex flex-col w-full">
        <Header
          currentSection={currentSection}
          setIsSidebarOpen={setIsSidebarOpen}
        />
        <div className="p-4 md:p-8 flex-1">{renderSection()}</div>
      </main>
    </div>
  );
}

export default App;
