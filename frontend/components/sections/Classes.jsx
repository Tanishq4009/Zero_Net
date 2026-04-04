import React, { useState, useEffect } from "react";
import {
  Plus,
  User,
  Users,
  BookOpen,
  X,
  Loader2,
  Settings,
  Trash2,
  FileText,
} from "lucide-react";

const Classes = ({ user }) => {
  const isAdmin = user?.role === "ADMIN";
  const [classes, setClasses] = useState([]);
  const [teachers, setTeachers] = useState([]);
  const [isLoading, setIsLoading] = useState(true);
  const [selectedSubjectFilter, setSelectedSubjectFilter] =
    useState("All Subjects");
  const [classStatusFilter, setClassStatusFilter] = useState("Active");
  const [isCreateModalOpen, setIsCreateModalOpen] = useState(false);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [createData, setCreateData] = useState({
    name: "",
    subject: "",
    teacherId: "",
  });
  const [detailsModalOpen, setDetailsModalOpen] = useState(false);
  const [activeTab, setActiveTab] = useState("view");
  const [selectedClass, setSelectedClass] = useState(null);
  const [isFetchingDetails, setIsFetchingDetails] = useState(false);
  const [manageData, setManageData] = useState({
    name: "",
    subject: "",
    teacherId: "",
    status: "",
  });

  const fetchData = async () => {
    try {
      const token = localStorage.getItem("zeronet_token");
      const headers = { Authorization: `Bearer ${token}` };

      const [classesRes, teachersRes] = await Promise.all([
        fetch(`${import.meta.env.VITE_API_URL}/api/content/classes`, {
          headers,
        }),
        fetch(`${import.meta.env.VITE_API_URL}/api/content/teachers`, {
          headers,
        }),
      ]);

      const classesData = await classesRes.json();
      const teachersData = await teachersRes.json();

      if (classesData.success) setClasses(classesData.data);
      if (teachersData.success) setTeachers(teachersData.data);
    } catch (error) {
      console.error("Failed to fetch classes", error);
    } finally {
      setIsLoading(false);
    }
  };

  useEffect(() => {
    fetchData();
  }, []);

  const handleCreateClass = async (e) => {
    e.preventDefault();
    setIsSubmitting(true);
    try {
      const token = localStorage.getItem("zeronet_token");
      const response = await fetch(
        `${import.meta.env.VITE_API_URL}/api/content/class`,
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            Authorization: `Bearer ${token}`,
          },
          body: JSON.stringify(createData),
        },
      );
      const result = await response.json();
      if (result.success) {
        setIsCreateModalOpen(false);
        setCreateData({ name: "", subject: "", teacherId: "" });
        fetchData();
      } else alert(result.error);
    } catch {
      alert("Failed to create class.");
    } finally {
      setIsSubmitting(false);
    }
  };

  const openClassDetails = async (classId, defaultTab = "view") => {
    setActiveTab(defaultTab);
    setDetailsModalOpen(true);
    setIsFetchingDetails(true);
    try {
      const token = localStorage.getItem("zeronet_token");
      const response = await fetch(
        `${import.meta.env.VITE_API_URL}/api/content/class/${classId}`,
        {
          headers: { Authorization: `Bearer ${token}` },
        },
      );

      if (!response.ok)
        throw new Error(`Server responded with ${response.status}`);

      const result = await response.json();

      if (result.success) {
        setSelectedClass(result.data);
        setManageData({
          name: result.data.name,
          subject: result.data.subject,
          teacherId: result.data.teacherId,
          status: result.data.status,
        });
      } else {
        alert("Server rejected the request: " + result.error);
      }
    } catch (error) {
      console.error("Fetch Details Error:", error);
      alert("Failed to connect to the backend.");
    } finally {
      setIsFetchingDetails(false);
    }
  };

  const handleUpdateClass = async (e) => {
    e.preventDefault();
    setIsSubmitting(true);
    try {
      const token = localStorage.getItem("zeronet_token");
      const response = await fetch(
        `${import.meta.env.VITE_API_URL}/api/content/class/${selectedClass.id}`,
        {
          method: "PUT",
          headers: {
            "Content-Type": "application/json",
            Authorization: `Bearer ${token}`,
          },
          body: JSON.stringify(manageData),
        },
      );
      const result = await response.json();
      if (result.success) {
        setDetailsModalOpen(false);
        fetchData();
      } else alert(result.error);
    } catch {
      alert("Failed to update class.");
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleDeleteClass = async () => {
    if (
      !globalThis.confirm(
        "Are you sure you want to permanently delete this class and all its enrollments?",
      )
    )
      return;
    try {
      const token = localStorage.getItem("zeronet_token");
      const response = await fetch(
        `${import.meta.env.VITE_API_URL}/api/content/class/${selectedClass.id}`,
        {
          method: "DELETE",
          headers: { Authorization: `Bearer ${token}` },
        },
      );
      if (response.ok) {
        setDetailsModalOpen(false);
        fetchData();
      }
    } catch {
      alert("Failed to delete class.");
    }
  };

  const uniqueSubjects = [
    "All Subjects",
    ...new Set(classes.map((cls) => cls.subject)),
  ];

  const displayedClasses = classes
    .filter((cls) => (isAdmin ? true : cls.teacherId === user?.id))
    .filter(
      (cls) =>
        selectedSubjectFilter === "All Subjects" ||
        cls.subject === selectedSubjectFilter,
    )
    .filter((cls) => cls.status === classStatusFilter); // <-- NEW STATUS FILTER

  const gradientColors = ["blue", "emerald", "purple", "amber", "rose"];
  const gradientMap = {
    blue: ["#3b82f6", "#1d4ed8"],
    emerald: ["#10b981", "#047857"],
    purple: ["#a855f7", "#7e22ce"],
    amber: ["#f59e0b", "#b45309"],
    rose: ["#f43f5e", "#be123c"],
  };

  if (isLoading)
    return (
      <div className="flex justify-center items-center h-64">
        <Loader2 className="w-8 h-8 animate-spin text-blue-500" />
      </div>
    );

  return (
    <>
      <div className="fade-in">
        <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 mb-6">
          <div className="flex flex-wrap items-center gap-3 w-full sm:w-auto">
            <select
              value={selectedSubjectFilter}
              onChange={(e) => setSelectedSubjectFilter(e.target.value)}
              className="w-full sm:w-auto bg-slate-700 border border-slate-600 rounded-xl px-4 py-2 text-white focus:outline-none focus:ring-2 focus:ring-blue-500"
            >
              {uniqueSubjects.map((subject) => (
                <option key={subject} value={subject}>
                  {subject}
                </option>
              ))}
            </select>
            <div className="flex bg-slate-700 rounded-xl p-1 border border-slate-600">
              <button
                onClick={() => setClassStatusFilter("Active")}
                className={`px-4 py-1.5 text-sm font-medium rounded-lg transition ${classStatusFilter === "Active" ? "bg-slate-600 text-white shadow" : "text-slate-400 hover:text-white"}`}
              >
                Active
              </button>
              <button
                onClick={() => setClassStatusFilter("Archived")}
                className={`px-4 py-1.5 text-sm font-medium rounded-lg transition ${classStatusFilter === "Archived" ? "bg-slate-600 text-white shadow" : "text-slate-400 hover:text-white"}`}
              >
                Archived
              </button>
            </div>
          </div>

          {isAdmin && (
            <button
              onClick={() => setIsCreateModalOpen(true)}
              className="w-full sm:w-auto flex items-center justify-center gap-2 px-4 py-2 bg-blue-600 hover:bg-blue-500 text-white font-medium rounded-xl transition shadow-lg shadow-blue-500/20"
            >
              <Plus className="w-5 h-5 shrink-0" /> Add Class
            </button>
          )}
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-6">
          {displayedClasses.map((cls, idx) => {
            const hexGrad =
              gradientMap[gradientColors[idx % gradientColors.length]];
            return (
              <div
                key={cls.id}
                className="card-hover bg-slate-800 rounded-2xl border border-slate-700 overflow-hidden flex flex-col"
              >
                <div
                  className="h-2 w-full"
                  style={{
                    backgroundImage: `linear-gradient(90deg, ${hexGrad[0]}, ${hexGrad[1]})`,
                  }}
                ></div>
                <div className="p-6 flex-1 flex flex-col">
                  <div className="flex items-center justify-between mb-4">
                    <h3 className="text-xl font-bold text-white">{cls.name}</h3>
                    <span
                      className="px-3 py-1 text-xs font-medium rounded-full"
                      style={{
                        backgroundColor:
                          cls.status === "Active"
                            ? "rgba(16, 185, 129, 0.2)"
                            : "rgba(245, 158, 11, 0.2)",
                        color: cls.status === "Active" ? "#34d399" : "#fbbf24",
                      }}
                    >
                      {cls.status}
                    </span>
                  </div>
                  <div className="space-y-3 mb-6 flex-1">
                    <div className="flex items-center gap-2 text-slate-400 text-sm">
                      <User className="w-4 h-4 shrink-0" />{" "}
                      <span className="truncate">
                        {cls.teacher?.name || "Unassigned"}
                      </span>
                    </div>
                    <div className="flex items-center gap-2 text-slate-400 text-sm">
                      <Users className="w-4 h-4 shrink-0" />{" "}
                      <span>{cls._count?.students || 0} Students</span>
                    </div>
                    <div className="flex items-center gap-2 text-slate-400 text-sm">
                      <BookOpen className="w-4 h-4 shrink-0" />{" "}
                      <span className="truncate">{cls.subject}</span>
                    </div>
                  </div>
                  <div className="flex gap-2 mt-auto">
                    <button
                      onClick={() => openClassDetails(cls.id, "view")}
                      className="flex-1 px-3 py-2 bg-slate-700 hover:bg-slate-600 text-white text-sm font-medium rounded-lg transition flex justify-center items-center gap-2"
                    >
                      <Users className="w-4 h-4" /> View
                    </button>
                    {isAdmin && (
                      <button
                        onClick={() => openClassDetails(cls.id, "manage")}
                        className="flex-1 px-3 py-2 bg-blue-600 hover:bg-blue-500 text-white text-sm font-medium rounded-lg transition flex justify-center items-center gap-2"
                      >
                        <Settings className="w-4 h-4" /> Manage
                      </button>
                    )}
                  </div>
                </div>
              </div>
            );
          })}

          {isAdmin && classStatusFilter === "Active" && (
            <div
              onClick={() => setIsCreateModalOpen(true)}
              className="card-hover bg-slate-800/50 rounded-2xl border-2 border-dashed border-slate-600 flex items-center justify-center min-h-62.5 cursor-pointer hover:border-blue-500 hover:bg-slate-800 transition"
            >
              <div className="text-center">
                <div className="w-14 h-14 mx-auto mb-3 rounded-full bg-slate-700 flex items-center justify-center">
                  <Plus className="w-7 h-7 text-slate-400" />
                </div>
                <p className="text-slate-400 font-medium">Add New Class</p>
              </div>
            </div>
          )}

          {displayedClasses.length === 0 && (
            <div className="col-span-full p-12 text-center text-slate-400 bg-slate-800/50 rounded-2xl border border-slate-700 border-dashed">
              <BookOpen className="w-12 h-12 mx-auto mb-3 opacity-30" />
              <p>
                No {classStatusFilter.toLowerCase()} classes found matching your
                criteria.
              </p>
            </div>
          )}
        </div>
      </div>

      {/* CREATE MODAL */}
      {isCreateModalOpen && (
        <div className="fixed inset-0 z-100 bg-black/60 backdrop-blur-sm flex justify-center p-4 overflow-y-auto">
          <div className="bg-slate-800 border border-slate-700 rounded-2xl p-6 w-full max-w-md shadow-2xl fade-in flex flex-col my-auto max-h-full">
            <div className="flex justify-between items-center mb-6 shrink-0">
              <h2 className="text-xl font-bold text-white">Create New Class</h2>
              <button
                onClick={() => setIsCreateModalOpen(false)}
                className="text-slate-400 hover:text-white transition bg-slate-700/50 hover:bg-slate-700 p-2 rounded-lg"
              >
                <X className="w-6 h-6" />
              </button>
            </div>
            <form
              onSubmit={handleCreateClass}
              className="space-y-4 overflow-y-auto pr-2"
            >
              <div>
                <label className="block text-sm font-medium text-slate-300 mb-1">
                  Class Name
                </label>
                <input
                  required
                  type="text"
                  value={createData.name}
                  onChange={(e) =>
                    setCreateData({ ...createData, name: e.target.value })
                  }
                  className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-2 text-white focus:outline-none focus:ring-2 focus:ring-blue-500"
                  placeholder="e.g. Class 10-A"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-slate-300 mb-1">
                  Subject
                </label>
                <input
                  required
                  type="text"
                  value={createData.subject}
                  onChange={(e) =>
                    setCreateData({ ...createData, subject: e.target.value })
                  }
                  className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-2 text-white focus:outline-none focus:ring-2 focus:ring-blue-500"
                  placeholder="e.g. Mathematics"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-slate-300 mb-1">
                  Assign Teacher
                </label>
                <select
                  required
                  value={createData.teacherId}
                  onChange={(e) =>
                    setCreateData({ ...createData, teacherId: e.target.value })
                  }
                  className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-2 text-white focus:outline-none focus:ring-2 focus:ring-blue-500"
                >
                  <option value="">Select Teacher...</option>
                  {teachers.map((t) => (
                    <option key={t.id} value={t.id}>
                      {t.name}
                    </option>
                  ))}
                </select>
              </div>
              <button
                type="submit"
                disabled={isSubmitting}
                className="w-full mt-4 flex justify-center items-center gap-2 py-3 bg-blue-600 hover:bg-blue-500 text-white rounded-xl font-medium transition disabled:opacity-70"
              >
                {isSubmitting ? (
                  <Loader2 className="w-5 h-5 animate-spin" />
                ) : (
                  "Create Class"
                )}
              </button>
            </form>
          </div>
        </div>
      )}

      {detailsModalOpen && (
        <div className="fixed inset-0 z-100 bg-black/60 backdrop-blur-sm flex justify-center p-4 sm:p-8 overflow-y-auto">
          <div className="bg-slate-800 border border-slate-700 rounded-2xl w-full max-w-3xl shadow-2xl fade-in flex flex-col my-auto max-h-[90vh]">
            <div className="flex justify-between items-center p-6 border-b border-slate-700 shrink-0">
              <div>
                <h2 className="text-xl font-bold text-white">
                  {selectedClass?.name || "Class Details"}
                </h2>
                <p className="text-slate-400 text-sm mt-1">
                  {selectedClass?.subject} • {selectedClass?.teacher?.name}
                </p>
              </div>
              <button
                onClick={() => setDetailsModalOpen(false)}
                className="text-slate-400 hover:text-white transition bg-slate-700/50 hover:bg-slate-700 p-2 rounded-lg"
              >
                <X className="w-6 h-6" />
              </button>
            </div>

            {isFetchingDetails ? (
              <div className="flex justify-center items-center p-12">
                <Loader2 className="w-8 h-8 animate-spin text-blue-500" />
              </div>
            ) : (
              <div className="flex flex-col flex-1 overflow-hidden">
                <div className="flex gap-4 px-6 border-b border-slate-700 shrink-0 pt-2">
                  <button
                    onClick={() => setActiveTab("view")}
                    className={`pb-3 text-sm font-medium border-b-2 transition ${activeTab === "view" ? "border-blue-500 text-blue-400" : "border-transparent text-slate-400 hover:text-white"}`}
                  >
                    Class Overview
                  </button>
                  {isAdmin && (
                    <button
                      onClick={() => setActiveTab("manage")}
                      className={`pb-3 text-sm font-medium border-b-2 transition ${activeTab === "manage" ? "border-blue-500 text-blue-400" : "border-transparent text-slate-400 hover:text-white"}`}
                    >
                      Manage Settings
                    </button>
                  )}
                </div>

                <div className="p-6 overflow-y-auto flex-1">
                  {activeTab === "view" && (
                    <div className="space-y-8">
                      <section>
                        <h3 className="text-lg font-semibold text-white mb-4 flex items-center gap-2">
                          <Users className="w-5 h-5 text-emerald-400" />{" "}
                          Enrolled Students ({selectedClass?._count?.students})
                        </h3>
                        <div className="bg-slate-900 rounded-xl border border-slate-700 divide-y divide-slate-700 overflow-hidden">
                          {selectedClass?.students.length > 0 ? (
                            selectedClass.students.map((s) => (
                              <div
                                key={s.student.id}
                                className="p-4 flex items-center justify-between hover:bg-slate-800/50 transition"
                              >
                                <div className="flex items-center gap-3">
                                  <div className="w-8 h-8 rounded-full bg-slate-700 flex items-center justify-center text-white text-xs font-bold">
                                    {s.student.name.charAt(0)}
                                  </div>
                                  <div>
                                    <p className="text-sm font-medium text-white">
                                      {s.student.name}
                                    </p>
                                    <p className="text-xs text-slate-400">
                                      {s.student.email}
                                    </p>
                                  </div>
                                </div>
                              </div>
                            ))
                          ) : (
                            <div className="p-4 text-center text-slate-500 text-sm">
                              No students enrolled yet.
                            </div>
                          )}
                        </div>
                      </section>

                      <section>
                        <h3 className="text-lg font-semibold text-white mb-4 flex items-center gap-2">
                          <FileText className="w-5 h-5 text-blue-400" />{" "}
                          Assigned Lessons ({selectedClass?._count?.lessons})
                        </h3>
                        <div className="bg-slate-900 rounded-xl border border-slate-700 divide-y divide-slate-700 overflow-hidden">
                          {selectedClass?.lessons.length > 0 ? (
                            selectedClass.lessons.map((l) => (
                              <div
                                key={l.id}
                                className="p-4 flex items-center justify-between hover:bg-slate-800/50 transition"
                              >
                                <div>
                                  <p className="text-sm font-medium text-white">
                                    {l.title}
                                  </p>
                                  <p className="text-xs text-slate-400">
                                    {new Date(l.createdAt).toLocaleDateString()}
                                  </p>
                                </div>
                                <span className="px-2 py-1 text-xs font-medium rounded-md bg-slate-800 text-slate-300 border border-slate-700">
                                  {l.type}
                                </span>
                              </div>
                            ))
                          ) : (
                            <div className="p-4 text-center text-slate-500 text-sm">
                              No lessons assigned yet.
                            </div>
                          )}
                        </div>
                      </section>
                    </div>
                  )}

                  {activeTab === "manage" && isAdmin && (
                    <form onSubmit={handleUpdateClass} className="space-y-6">
                      <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                        <div>
                          <label className="block text-sm font-medium text-slate-300 mb-1">
                            Class Name
                          </label>
                          <input
                            required
                            type="text"
                            value={manageData.name}
                            onChange={(e) =>
                              setManageData({
                                ...manageData,
                                name: e.target.value,
                              })
                            }
                            className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-2.5 text-white focus:ring-2 focus:ring-blue-500"
                          />
                        </div>
                        <div>
                          <label className="block text-sm font-medium text-slate-300 mb-1">
                            Subject
                          </label>
                          <input
                            required
                            type="text"
                            value={manageData.subject}
                            onChange={(e) =>
                              setManageData({
                                ...manageData,
                                subject: e.target.value,
                              })
                            }
                            className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-2.5 text-white focus:ring-2 focus:ring-blue-500"
                          />
                        </div>
                        <div>
                          <label className="block text-sm font-medium text-slate-300 mb-1">
                            Change Teacher
                          </label>
                          <select
                            required
                            value={manageData.teacherId}
                            onChange={(e) =>
                              setManageData({
                                ...manageData,
                                teacherId: e.target.value,
                              })
                            }
                            className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-2.5 text-white focus:ring-2 focus:ring-blue-500"
                          >
                            <option value="">Select Teacher...</option>
                            {teachers.map((t) => (
                              <option key={t.id} value={t.id}>
                                {t.name}
                              </option>
                            ))}
                          </select>
                        </div>
                        <div>
                          <label className="block text-sm font-medium text-slate-300 mb-1">
                            Status
                          </label>
                          <select
                            required
                            value={manageData.status}
                            onChange={(e) =>
                              setManageData({
                                ...manageData,
                                status: e.target.value,
                              })
                            }
                            className="w-full bg-slate-700 border border-slate-600 rounded-xl px-4 py-2.5 text-white focus:ring-2 focus:ring-blue-500"
                          >
                            <option value="Active">Active</option>
                            <option value="Archived">Archived</option>
                          </select>
                        </div>
                      </div>

                      <div className="flex gap-3 pt-4 border-t border-slate-700">
                        <button
                          type="submit"
                          disabled={isSubmitting}
                          className="flex-1 py-3 bg-blue-600 hover:bg-blue-500 text-white rounded-xl font-medium transition flex justify-center items-center"
                        >
                          {isSubmitting ? (
                            <Loader2 className="w-5 h-5 animate-spin" />
                          ) : (
                            "Save Changes"
                          )}
                        </button>
                        <button
                          type="button"
                          onClick={handleDeleteClass}
                          className="px-6 py-3 bg-red-500/10 hover:bg-red-500/20 text-red-500 rounded-xl font-medium transition flex items-center gap-2 border border-red-500/20"
                        >
                          <Trash2 className="w-5 h-5" /> Delete Class
                        </button>
                      </div>
                    </form>
                  )}
                </div>
              </div>
            )}
          </div>
        </div>
      )}
    </>
  );
};

export default Classes;
