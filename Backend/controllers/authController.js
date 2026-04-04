import prisma from '../db.js';
import bcrypt from 'bcrypt';
import jwt from 'jsonwebtoken';

// POST /api/auth/register
export const register = async (req, res) => {
    try {
        const { name, email, password, role } = req.body;

        const existingUser = await prisma.user.findUnique({ where: { email } });
        if (existingUser) {
            return res.status(400).json({ success: false, error: "Email already in use." });
        }

        const salt = await bcrypt.genSalt(10);
        const passwordHash = await bcrypt.hash(password, salt);

        const newUser = await prisma.user.create({
            data: {
                name,
                email,
                passwordHash,
                role: role || 'STUDENT'
            }
        });

        res.status(201).json({ success: true, message: "User created successfully", userId: newUser.id });
    } catch (error) {
        console.error("Registration Error:", error);
        res.status(500).json({ success: false, error: "Server error during registration." });
    }
};

// POST /api/auth/login
export const login = async (req, res) => {
    try {
        const { email, password, requestedRole } = req.body;
        const user = await prisma.user.findUnique({ where: { email } });
        
        if (!user) {
            return res.status(401).json({ success: false, error: "Invalid credentials." });
        }

        if (requestedRole && user.role !== requestedRole) {
            return res.status(403).json({ success: false, error: `Access denied. You are not a ${requestedRole}.` });
        }

        const isMatch = await bcrypt.compare(password, user.passwordHash);
        if (!isMatch) {
            return res.status(401).json({ success: false, error: "Invalid credentials." });
        }

        const token = jwt.sign(
            { userId: user.id, role: user.role }, 
            process.env.JWT_SECRET || 'super_secret_fallback', 
            { expiresIn: '30d' }                  
        );

        res.status(200).json({
            success: true,
            token,
            user: {
                id: user.id,
                name: user.name,
                email: user.email,
                role: user.role
            }
        });

    } catch (error) {
        console.error("Login Error:", error);
        res.status(500).json({ success: false, error: "Server error during login." });
    }
};

// GET /api/auth/me
export const getMe = async (req, res) => {
    try {
        const user = await prisma.user.findUnique({
            where: { id: req.user.userId },
            select: { id: true, name: true, email: true, role: true }
        });

        if (!user) return res.status(404).json({ success: false, error: "User not found" });

        res.status(200).json({ success: true, data: user });
    } catch {
        res.status(500).json({ success: false, error: "Failed to fetch user profile" });
    }
}

// PUT /api/auth/profile
export const updateProfile = async (req, res) => {
    try {
        const { name } = req.body;
        
        // Update the user whose ID matches the token
        await prisma.user.update({
            where: { id: req.user.userId },
            data: { name }
        });

        res.status(200).json({ success: true, message: "Profile updated!" });
    } catch (error) {
        console.error("Profile Update Error:", error);
        res.status(500).json({ success: false, error: "Failed to update profile." });
    }
};