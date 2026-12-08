import { Response, NextFunction } from 'express';
import { AuthRequest, UserRole } from '../types/index';
import { sendResponse } from '../utils/response';

export const authorizeRole = (allowedRoles: UserRole[]) => {
  return (req: AuthRequest, res: Response, next: NextFunction): void => {
    if (!req.user) {
      sendResponse(res, 401, false, 'Pengguna belum terautentikasi');
      return;
    }

    if (!allowedRoles.includes(req.user.role)) {
      sendResponse(res, 403, false, 'Akses terlarang. Anda tidak memiliki izin untuk tindakan ini');
      return;
    }

    next();
  };
};
