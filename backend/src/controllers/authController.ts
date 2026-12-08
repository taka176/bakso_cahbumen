import { Request, Response } from 'express';
import bcrypt from 'bcrypt';
import { UserModel } from '../models/userModel';
import { generateToken } from '../utils/jwt';
import { sendResponse } from '../utils/response';

export class AuthController {
  static async register(req: Request, res: Response): Promise<void> {
    try {
      const { nama, email, password, role } = req.body;

      const existingUser = await UserModel.findByEmail(email);
      if (existingUser) {
        sendResponse(res, 400, false, 'Email sudah terdaftar dalam sistem');
        return;
      }

      const saltRounds = 10;
      const hashedPassword = await bcrypt.hash(password, saltRounds);

      const userId = await UserModel.create({
        nama,
        email,
        password: hashedPassword,
        role: role || 'pelanggan',
      });

      sendResponse(res, 201, true, 'Registrasi akun berhasil', {
        id: userId,
        nama,
        email,
        role: role || 'pelanggan',
      });
    } catch (error) {
      sendResponse(res, 500, false, 'Terjadi kegagalan saat registrasi');
    }
  }

  static async login(req: Request, res: Response): Promise<void> {
    try {
      const { email, password } = req.body;

      const user = await UserModel.findByEmail(email);
      if (!user || !user.password) {
        sendResponse(res, 401, false, 'Kombinasi email atau password salah');
        return;
      }

      const isPasswordValid = await bcrypt.compare(password, user.password);
      if (!isPasswordValid) {
        sendResponse(res, 401, false, 'Kombinasi email atau password salah');
        return;
      }

      const token = generateToken({
        id: user.id,
        email: user.email,
        role: user.role,
      });

      sendResponse(res, 200, true, 'Login berhasil', {
        user: {
          id: user.id,
          nama: user.nama,
          email: user.email,
          role: user.role,
        },
        token,
      });
    } catch (error) {
      sendResponse(res, 500, false, 'Terjadi kegagalan saat proses login');
    }
  }
}
