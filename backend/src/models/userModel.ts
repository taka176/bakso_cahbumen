import { pool } from "../config/database";
import { IUser } from "../types/index";
import { RowDataPacket, ResultSetHeader } from "mysql2";

export class UserModel {
  static async findByEmail(email: string): Promise<IUser | null> {
    const [rows] = await pool.execute<RowDataPacket[]>(
      "SELECT id, nama, email, password, role, created_at, updated_at FROM users WHERE email = ?",
      [email],
    );
    return rows.length > 0 ? (rows[0] as IUser) : null;
  }

  static async findById(id: number): Promise<IUser | null> {
    const [rows] = await pool.execute<RowDataPacket[]>(
      "SELECT id, nama, email, role, created_at, updated_at FROM users WHERE id = ?",
      [id],
    );
    return rows.length > 0 ? (rows[0] as IUser) : null;
  }

  static async create(user: Omit<IUser, "id">): Promise<number> {
    const [result] = await pool.execute<ResultSetHeader>(
      "INSERT INTO users (nama, email, password, role) VALUES (?, ?, ?, ?)",
      [
        user.nama ?? null,
        user.email ?? null,
        user.password ?? null,
        user.role ?? null,
      ],
    );
    return result.insertId;
  }
}
