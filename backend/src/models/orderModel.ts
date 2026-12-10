import { pool } from '../config/database';
import { IPesanan, IDetailPesanan, OrderStatus } from '../types/index';
import { RowDataPacket, ResultSetHeader } from 'mysql2';

export class OrderModel {
  static async createOrder(
    userId: number,
    kodePesanan: string,
    catatan: string | null,
    items: { menu_id: number; jumlah: number }[]
  ): Promise<number> {
    const connection = await pool.getConnection();
    try {
      await connection.beginTransaction();

      let totalHarga = 0;
      const verifiedItems: { menu_id: number; jumlah: number; subtotal: number }[] = [];

      for (const item of items) {
        const [menuRows] = await connection.execute<RowDataPacket[]>(
          'SELECT harga, stok FROM menu WHERE id = ? FOR UPDATE',
          [item.menu_id]
        );

        if (menuRows.length === 0) {
          throw new Error(`Menu ID ${item.menu_id} tidak ditemukan`);
        }

        const menuData = menuRows[0];
        if (menuData.stok < item.jumlah) {
          throw new Error(`Stok menu tidak mencukupi untuk pesanan`);
        }

        const subtotal = Number(menuData.harga) * item.jumlah;
        totalHarga += subtotal;

        verifiedItems.push({
          menu_id: item.menu_id,
          jumlah: item.jumlah,
          subtotal,
        });

        // Kurangi stok menu
        await connection.execute(
          'UPDATE menu SET stok = stok - ? WHERE id = ?',
          [item.jumlah, item.menu_id]
        );
      }

      // Masukkan ke tabel pesanan
      const [orderResult] = await connection.execute<ResultSetHeader>(
        'INSERT INTO pesanan (user_id, kode_pesanan, status, total_harga, catatan) VALUES (?, ?, ?, ?, ?)',
        [userId, kodePesanan, 'pending', totalHarga, catatan]
      );
      const orderId = orderResult.insertId;

      // Masukkan ke tabel detail_pesanan
      for (const vItem of verifiedItems) {
        await connection.execute(
          'INSERT INTO detail_pesanan (pesanan_id, menu_id, jumlah, subtotal) VALUES (?, ?, ?, ?)',
          [orderId, vItem.menu_id, vItem.jumlah, vItem.subtotal]
        );
      }

      await connection.commit();
      return orderId;
    } catch (error) {
      await connection.rollback();
      throw error;
    } finally {
      connection.release();
    }
  }

  static async findAllOrders(): Promise<IPesanan[]> {
    const [rows] = await pool.execute<RowDataPacket[]>(
      `SELECT p.id, p.user_id, p.kode_pesanan, p.status, p.total_harga, p.catatan, p.created_at, u.nama as nama_pelanggan 
       FROM pesanan p
       JOIN users u ON p.user_id = u.id
       ORDER BY p.id DESC`
    );
    return rows as IPesanan[];
  }

  static async findByUserId(userId: number): Promise<IPesanan[]> {
    const [rows] = await pool.execute<RowDataPacket[]>(
      `SELECT id, user_id, kode_pesanan, status, total_harga, catatan, created_at 
       FROM pesanan 
       WHERE user_id = ? 
       ORDER BY id DESC`,
      [userId]
    );
    return rows as IPesanan[];
  }

  static async findByKodePesanan(
    kodePesanan: string,
    userId: number
  ): Promise<IPesanan | null> {
    const [rows] = await pool.execute<RowDataPacket[]>(
      `SELECT id, user_id, kode_pesanan, status, total_harga, catatan, created_at
       FROM pesanan
       WHERE kode_pesanan = ? AND user_id = ?
       LIMIT 1`,
      [kodePesanan, userId]
    );
    return rows.length > 0 ? (rows[0] as IPesanan) : null;
  }

  static async findOrderDetails(orderId: number): Promise<IDetailPesanan[]> {
    const [rows] = await pool.execute<RowDataPacket[]>(
      `SELECT dp.id, dp.pesanan_id, dp.menu_id, dp.jumlah, dp.subtotal, m.nama as nama_menu, m.harga, m.foto
       FROM detail_pesanan dp
       JOIN menu m ON dp.menu_id = m.id
       WHERE dp.pesanan_id = ?`,
      [orderId]
    );
    return rows as IDetailPesanan[];
  }

  static async updateStatus(orderId: number, status: OrderStatus): Promise<boolean> {
    const [result] = await pool.execute<ResultSetHeader>(
      'UPDATE pesanan SET status = ? WHERE id = ?',
      [status, orderId]
    );
    return result.affectedRows > 0;
  }

  static async deleteOrder(orderId: number): Promise<boolean> {
    const [result] = await pool.execute<ResultSetHeader>(
      'DELETE FROM pesanan WHERE id = ?',
      [orderId]
    );
    return result.affectedRows > 0;
  }
}
