import { Response, NextFunction } from 'express';
import { AuthRequest } from '../types/index';
import { verifyToken } from '../utils/jwt';
import { sendResponse } from '../utils/response';

export const authenticate = (req: AuthRequest, res: Response, next: NextFunction): void => {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    sendResponse(res, 401, false, 'Akses ditolak. Token autentikasi tidak tersedia');
    return;
  }

  const token = authHeader.split(' ')[1];
  try {
    const decoded = verifyToken(token);
    req.user = decoded;
    next();
  } catch (err) {
    sendResponse(res, 401, false, 'Sesi tidak valid atau telah kedaluwarsa');
  }
};
