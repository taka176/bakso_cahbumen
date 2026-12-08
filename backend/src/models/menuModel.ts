import { pool } from '../config/database';
import { IMenu } from '../types/index';
import { RowDataPacket, ResultSetHeader } from 'mysql2';

export class MenuModel {
  static async findAll(): Promise<IMenu[]> {
    const [rows] = await pool.execute<RowDataPacket[]>(
      'SELECT id, nama, deskripsi, harga, foto, stok, created_at, updated_at FROM menu ORDER BY id DESC'
    );
    return rows as IMenu[];
  }

  static async findById(id: number): Promise<IMenu | null> {
    const [rows] = await pool.execute<RowDataPacket[]>(
      'SELECT id, nama, deskripsi, harga, foto, stok, created_at, updated_at FROM menu WHERE id = ?',
      [id]
    );
    return rows.length > 0 ? (rows[0] as IMenu) : null;
  }

  static async create(menu: Omit<IMenu, 'id'>): Promise<number> {
    const [result] = await pool.execute<ResultSetHeader>(
      'INSERT INTO menu (nama, deskripsi, harga, foto, stok) VALUES (?, ?, ?, ?, ?)',
      [menu.nama, menu.deskripsi, menu.harga, menu.foto, menu.stok]
    );
    return result.insertId;
  }

  static async update(id: number, menu: Partial<IMenu>): Promise<boolean> {
    const [result] = await pool.execute<ResultSetHeader>(
      'UPDATE menu SET nama = ?, deskripsi = ?, harga = ?, foto = COALESCE(?, foto), stok = ? WHERE id = ?',
      [
        menu.nama ?? null,
        menu.deskripsi ?? null,
        menu.harga ?? null,
        menu.foto ?? null,
        menu.stok ?? null,
        id,
      ]
    );
    return result.affectedRows > 0;
  }

  static async delete(id: number): Promise<boolean> {
    const [result] = await pool.execute<ResultSetHeader>(
      'DELETE FROM menu WHERE id = ?',
      [id]
    );
    return result.affectedRows > 0;
  }
}
