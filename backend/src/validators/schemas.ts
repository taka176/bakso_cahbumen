import { z } from 'zod';

export const registerSchema = z.object({
  nama: z.string().min(2, 'Nama minimal 2 karakter').max(100),
  email: z.string().email('Format email tidak valid'),
  password: z.string().min(6, 'Password minimal 6 karakter'),
  role: z.enum(['admin', 'pelanggan']).optional().default('pelanggan'),
});

export const loginSchema = z.object({
  email: z.string().email('Format email tidak valid'),
  password: z.string().min(1, 'Password wajib diisi'),
});

export const menuSchema = z.object({
  nama: z.string().min(2, 'Nama menu minimal 2 karakter'),
  deskripsi: z.string().optional(),
  harga: z.coerce.number().positive('Harga harus bernilai positif'),
  stok: z.coerce.number().int().min(0, 'Stok minimal 0').default(0),
});

export const orderItemSchema = z.object({
  menu_id: z.number().int().positive('ID menu harus valid'),
  jumlah: z.number().int().positive('Jumlah minimal 1'),
});

export const createOrderSchema = z.object({
  items: z.array(orderItemSchema).min(1, 'Pesanan minimal memiliki 1 menu'),
  catatan: z.string().optional(),
});

export const updateOrderStatusSchema = z.object({
  status: z.enum(['pending', 'diproses', 'selesai', 'dibatalkan']),
});

export const createMidtransTokenSchema = z.object({
  order_id: z.string().min(1, 'Order ID wajib diisi').max(50),
  total_harga: z.coerce.number().positive('Total harga harus bernilai positif'),
});
