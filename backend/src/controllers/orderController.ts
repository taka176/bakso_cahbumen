import { Response } from 'express';
import { AuthRequest, OrderStatus } from '../types/index';
import { OrderModel } from '../models/orderModel';
import { sendResponse } from '../utils/response';

export class OrderController {
  static async getAllOrders(_req: AuthRequest, res: Response): Promise<void> {
    try {
      const orders = await OrderModel.findAllOrders();
      for (const order of orders) {
        order.items = await OrderModel.findOrderDetails(order.id);
      }
      sendResponse(res, 200, true, 'Seluruh pesanan berhasil diambil', orders);
    } catch (error) {
      sendResponse(res, 500, false, 'Gagal mengambil riwayat pesanan');
    }
  }

  static async getMyOrders(req: AuthRequest, res: Response): Promise<void> {
    try {
      const userId = req.user!.id;
      const orders = await OrderModel.findByUserId(userId);
      for (const order of orders) {
        order.items = await OrderModel.findOrderDetails(order.id);
      }
      sendResponse(res, 200, true, 'Pesanan saya berhasil diambil', orders);
    } catch (error) {
      sendResponse(res, 500, false, 'Gagal mengambil pesanan pelanggan');
    }
  }

  static async createOrder(req: AuthRequest, res: Response): Promise<void> {
    try {
      const userId = req.user!.id;
      const { items, catatan } = req.body;
      const kodePesanan = `CB-${Date.now().toString().slice(-6)}-${Math.floor(Math.random() * 900 + 100)}`;

      const orderId = await OrderModel.createOrder(userId, kodePesanan, catatan || null, items);
      sendResponse(res, 201, true, 'Pesanan berhasil dibuat', {
        orderId,
        kodePesanan,
      });
    } catch (error: any) {
      sendResponse(res, 400, false, error.message || 'Gagal memproses pembuatan pesanan');
    }
  }

  static async updateStatus(req: AuthRequest, res: Response): Promise<void> {
    try {
      const id = Number(req.params.id);
      const { status } = req.body as { status: OrderStatus };

      const updated = await OrderModel.updateStatus(id, status);
      if (!updated) {
        sendResponse(res, 404, false, 'Pesanan tidak ditemukan');
        return;
      }

      sendResponse(res, 200, true, 'Status pesanan berhasil diperbarui');
    } catch (error) {
      sendResponse(res, 500, false, 'Gagal memperbarui status pesanan');
    }
  }

  static async deleteOrder(req: AuthRequest, res: Response): Promise<void> {
    try {
      const id = Number(req.params.id);
      const deleted = await OrderModel.deleteOrder(id);

      if (!deleted) {
        sendResponse(res, 404, false, 'Pesanan tidak ditemukan');
        return;
      }

      sendResponse(res, 200, true, 'Pesanan berhasil dihapus');
    } catch (error) {
      sendResponse(res, 500, false, 'Gagal menghapus pesanan');
    }
  }
}
