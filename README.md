# 🚀 Zero-Net Classroom

Zero-Net is an innovative, offline-first, hybrid Learning Management System (LMS) and examination platform. It allows teachers to conduct secure exams over a local Wi-Fi hotspot **without an active internet connection**. Once evaluation is complete, the data can be seamlessly synced to the cloud for students to view their progress remotely.

---

## 📂 Project Structure

This monorepo consists of three main components:

- **`/Backend`**: The Node.js/Express server that handles cloud data syncing, user authentication, and dashboard analytics. Powered by Prisma and PostgreSQL.
- **`/frontend`**: The web-based admin and teacher dashboard to view analytics, manage classes, and oversee students. 
- **`/zeronet-app`**: The Flutter mobile application used by Teachers (to host exams via local hotspot) and Students (to join exams offline and sync results later).

---

## 🛠️ Tech Stack

* **Backend:** Node.js, Express.js, Prisma ORM, PostgreSQL (Supabase), JWT Authentication.
* **Frontend:** React.js, Tailwind CSS (Dashboard UI).
* **Mobile App:** Flutter, SQLite (Local Offline Database), Firebase Cloud Firestore (Cloud Sync), HTTP (Local Network Routing).

---

## ⚙️ Getting Started & Installation

Follow these steps to get the entire Zero-Net ecosystem running on your local machine.

### Prerequisites
Before you begin, ensure you have the following installed on your system:
* [Node.js](https://nodejs.org/) (v16 or higher)
* [Flutter SDK](https://flutter.dev/docs/get-started/install)
* [Git](https://git-scm.com/)
* A PostgreSQL Database (e.g., [Supabase](https://supabase.com/) or local pgAdmin)
* A [Firebase Project](https://console.firebase.google.com/) for the mobile app cloud sync.

---

### 1️⃣ Backend Setup

1. Open your terminal and navigate to the backend folder:
   ```bash
   cd Backend
   ```
2. Install the required dependencies:
   ```bash
   npm install
   ```
3. Create a `.env` file in the `/Backend` directory and add the following variables:
   ```env
   PORT=8001
   DATABASE_URL="postgresql://your_db_user:your_db_password@your_host:5432/your_db_name"
   JWT_SECRET="your_super_secret_jwt_key"
   SUPABASE_URL="your_supabase_url"
   SUPABASE_SERVICE_KEY="your_supabase_anon_key"
   ```
4. Initialize the database and apply the Prisma schema:
   ```bash
   npx prisma generate
   npx prisma db push
   ```
5. *(Optional)* Seed the database with dummy data (Admin, Teachers, Students):
   ```bash
   node seed.js
   ```
6. Start the backend server:
   ```bash
   npm start
   # Server should be running on http://localhost:8001
   ```

---

### 2️⃣ Frontend (Web Dashboard) Setup

1. Open a new terminal and navigate to the frontend folder:
   ```bash
   cd frontend
   ```
2. Install the required dependencies:
   ```bash
   npm install
   ```
3. Create a `.env` file in the `/frontend` directory to link it to your backend:
   ```env
   VITE_API_URL=http://localhost:8001/api
   ```
   *(Note: Change the prefix depending on whether you used Vite, Create React App, or Next.js)*
4. Start the development server:
   ```bash
   npm run dev
   # Open the URL provided in the terminal (usually http://localhost:5173 or 3000)
   ```

---

### 3️⃣ Mobile App (Flutter) Setup

1. Open a new terminal and navigate to the app folder:
   ```bash
   cd zeronet-app
   ```
2. Fetch the Flutter dependencies:
   ```bash
   flutter pub get
   ```
3. **Firebase Configuration:**
   * Go to your Firebase Console and register an Android/iOS app.
   * Download the `google-services.json` file and place it in `zeronet-app/android/app/`.
   * Download the `GoogleService-Info.plist` file and place it in `zeronet-app/ios/Runner/`.
4. Connect a physical Android/iOS device or start an emulator.
5. Run the app:
   ```bash
   flutter run
   ```

---

## 📡 The "Hybrid Sync" Workflow (How it works)

1. **Host Mode (No Internet):** The Teacher opens the app, creates a local Wi-Fi Hotspot, and starts the "ZeroNet Offline Server".
2. **Exam Mode (No Internet):** Students connect to the Teacher's hotspot, scan the QR code to join the lobby, and fetch the exam directly from the Teacher's device.
3. **Evaluation:** The Teacher evaluates subjective answers locally on their device.
4. **Cloud Uplink (Internet Required):** The Teacher connects to the internet and hits "Publish". The backend `sync-results` API is called, pushing all local SQLite data to the Cloud (PostgreSQL/Firestore).
5. **Student Sync (Internet Required):** Students connect to the internet at home, hit "Sync from Cloud", and view their updated progress.

---

## 🤝 Contributing
Contributions, issues, and feature requests are welcome! Feel free to check the issues page.

## 📄 License
This project is licensed under the MIT License.
