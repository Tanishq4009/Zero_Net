import React, { useState, useEffect } from "react";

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
      </main>
    </div>
  );
}

export default App;
