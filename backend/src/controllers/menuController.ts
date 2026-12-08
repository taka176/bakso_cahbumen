import { Request, Response } from 'express';
import { MenuModel } from '../models/menuModel';
import { sendResponse } from '../utils/response';
import { menuUploadDir } from '../utils/paths';
import fs from 'fs';
import path from 'path';

export class MenuController {
  static async getAll(_req: Request, res: Response): Promise<void> {
    try {
      const menus = await MenuModel.findAll();
      sendResponse(res, 200, true, 'Daftar menu berhasil diambil', menus);
    } catch (error) {
      sendResponse(res, 500, false, 'Gagal mengambil data menu');
    }
  }

  static async getById(req: Request, res: Response): Promise<void> {
    try {
      const id = Number(req.params.id);
      const menu = await MenuModel.findById(id);

      if (!menu) {
        sendResponse(res, 404, false, 'Data menu tidak ditemukan');
        return;
      }

      sendResponse(res, 200, true, 'Detail menu berhasil diambil', menu);
    } catch (error) {
      sendResponse(res, 500, false, 'Gagal mengambil detail menu');
    }
  }

  static async create(req: Request, res: Response): Promise<void> {
    try {
      const { nama, deskripsi, harga, stok } = req.body;
      const foto = req.file ? req.file.filename : null;

      const menuId = await MenuModel.create({
        nama,
        deskripsi: deskripsi || null,
        harga: Number(harga),
        foto,
        stok: Number(stok) || 0,
      });

      sendResponse(res, 201, true, 'Menu baru berhasil ditambahkan', { id: menuId });
    } catch (error) {
      // Do not leave an orphaned file when the insert fails.
      if (req.file) {
        const uploadedPath = path.join(menuUploadDir, req.file.filename);
        if (fs.existsSync(uploadedPath)) fs.unlinkSync(uploadedPath);
      }
      sendResponse(res, 500, false, 'Gagal menambahkan menu');
    }
  }

  static async update(req: Request, res: Response): Promise<void> {
    try {
      const id = Number(req.params.id);
      const { nama, deskripsi, harga, stok } = req.body;

      const existingMenu = await MenuModel.findById(id);
      if (!existingMenu) {
        sendResponse(res, 404, false, 'Menu tidak ditemukan');
        return;
      }

      let foto = existingMenu.foto;
      if (req.file) {
        foto = req.file.filename;
        if (existingMenu.foto) {
          const oldPath = path.join(menuUploadDir, existingMenu.foto);
          if (fs.existsSync(oldPath)) fs.unlinkSync(oldPath);
        }
      }

      const updated = await MenuModel.update(id, {
        nama,
        deskripsi: deskripsi || null,
        harga: Number(harga),
        foto,
        stok: Number(stok),
      });

      if (!updated) {
        sendResponse(res, 400, false, 'Tidak ada perubahan pada menu');
        return;
      }

      sendResponse(res, 200, true, 'Menu berhasil diperbarui');
    } catch (error) {
      sendResponse(res, 500, false, 'Gagal memperbarui data menu');
    }
  }

  static async delete(req: Request, res: Response): Promise<void> {
    try {
      const id = Number(req.params.id);
      const existingMenu = await MenuModel.findById(id);

      if (!existingMenu) {
        sendResponse(res, 404, false, 'Menu tidak ditemukan');
        return;
      }

      if (existingMenu.foto) {
        const photoPath = path.join(menuUploadDir, existingMenu.foto);
        if (fs.existsSync(photoPath)) fs.unlinkSync(photoPath);
      }

      await MenuModel.delete(id);
      sendResponse(res, 200, true, 'Menu berhasil dihapus');
    } catch (error: any) {
      if (error.code === 'ER_ROW_IS_REFERENCED_2') {
        sendResponse(res, 400, false, 'Menu tidak dapat dihapus karena sudah memiliki riwayat pesanan');
        return;
      }
      sendResponse(res, 500, false, 'Gagal menghapus menu');
    }
  }
}
