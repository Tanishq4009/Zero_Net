import { PrismaClient } from "@prisma/client";
import { PrismaPg } from "@prisma/adapter-pg";
import pg from "pg";
import "dotenv/config";

const { Pool } = pg;
const connectionString = process.env.DATABASE_URL;
const pool = new Pool({ connectionString, ssl: { rejectUnauthorized: false } });
const adapter = new PrismaPg(pool);
const prisma = new PrismaClient({ adapter });

export async function testDbConnection() {
  try {
    // Runs a simple query to verify the connection
    await prisma.$queryRaw`SELECT 1`;
    console.log("✅ Database connection successful!");
  } catch (error) {
    console.error("❌ Database connection failed:");
    console.error(error);
    process.exit(1); // kill the server if the DB is down
  }
}

export default prisma;
