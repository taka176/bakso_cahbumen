import { Response } from 'express';
import { Snap } from 'midtrans-client';
import { AuthRequest } from '../types/index';
import { OrderModel } from '../models/orderModel';
import { sendResponse } from '../utils/response';

export class PaymentController {
  static async createMidtransToken(
    req: AuthRequest,
    res: Response
  ): Promise<void> {
    try {
      const { order_id, total_harga } = req.body as {
        order_id: string;
        total_harga: number;
      };

      const serverKey = process.env.MIDTRANS_SERVER_KEY;
      if (!serverKey) {
        sendResponse(
          res,
          500,
          false,
          'MIDTRANS_SERVER_KEY belum diatur di file .env'
        );
        return;
      }

      // Pastikan pesanan memang milik pelanggan yang sedang login.
      const order = await OrderModel.findByKodePesanan(order_id, req.user!.id);
      if (!order) {
        sendResponse(res, 404, false, 'Pesanan tidak ditemukan');
        return;
      }

      const grossAmount = Number(total_harga);
      if (Math.abs(Number(order.total_harga) - grossAmount) > 0.01) {
        sendResponse(res, 400, false, 'Total harga tidak sesuai dengan pesanan');
        return;
      }

      const snap = new Snap({
        isProduction: process.env.MIDTRANS_IS_PRODUCTION === 'true',
        serverKey,
        clientKey: process.env.MIDTRANS_CLIENT_KEY || '',
      });

      // Midtrans menolak order_id yang sudah pernah dipakai. Timestamp
      // membuat percobaan pembayaran ulang untuk pesanan yang sama tetap bisa.
      const midtransOrderId = `${order_id}-${Date.now()}`;

      const transaction = await snap.createTransaction({
        transaction_details: {
          order_id: midtransOrderId,
          gross_amount: grossAmount,
        },
      });

      sendResponse(res, 200, true, 'Snap token berhasil dibuat', {
        token: transaction.token,
        redirect_url: transaction.redirect_url,
      });
    } catch (error) {
      const err = error as {
        ApiResponse?: { status_message?: string };
        message?: string;
      };
      let message =
        err.ApiResponse?.status_message ||
        err.message ||
        'Gagal membuat transaksi Midtrans';
      if (
        message.includes('401') ||
        message.toLowerCase().includes('unauthorized')
      ) {
        message =
          'Server key Midtrans ditolak. Periksa MIDTRANS_SERVER_KEY dan ' +
          'MIDTRANS_IS_PRODUCTION di file .env';
      }
      sendResponse(res, 500, false, message);
    }
  }
}
