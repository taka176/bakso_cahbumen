import { Request } from 'express';

export type UserRole = 'admin' | 'pelanggan';

export interface IUser {
  id: number;
  nama: string;
  email: string;
  password?: string;
  role: UserRole;
  created_at?: Date;
  updated_at?: Date;
}

export interface IMenu {
  id: number;
  nama: string;
  deskripsi: string | null;
  harga: number;
  foto: string | null;
  stok: number;
  created_at?: Date;
  updated_at?: Date;
}

export type OrderStatus = 'pending' | 'diproses' | 'selesai' | 'dibatalkan';

export interface IPesanan {
  id: number;
  user_id: number;
  kode_pesanan: string;
  status: OrderStatus;
  total_harga: number;
  catatan: string | null;
  created_at?: Date;
  updated_at?: Date;
  items?: IDetailPesanan[];
  nama_pelanggan?: string;
}

export interface IDetailPesanan {
  id?: number;
  pesanan_id?: number;
  menu_id: number;
  jumlah: number;
  subtotal: number;
  nama_menu?: string;
  harga?: number;
  foto?: string | null;
}

export interface ApiResponse<T = any> {
  success: boolean;
  message: string;
  data?: T;
  error?: any;
}

export interface AuthRequest extends Request {
  user?: {
    id: number;
    email: string;
    role: UserRole;
  };
}
