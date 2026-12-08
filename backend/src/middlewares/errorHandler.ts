import { Request, Response, NextFunction } from 'express';
import { MulterError } from 'multer';
import { sendResponse } from '../utils/response';

export const errorHandler = (
  err: any,
  _req: Request,
  res: Response,
  _next: NextFunction
): void => {
  console.error('🔥 Global Error Handler:', err);

  if (err instanceof MulterError) {
    if (err.code === 'LIMIT_FILE_SIZE') {
      sendResponse(res, 400, false, 'Ukuran file melebihi batas maksimal 2MB');
      return;
    }
    sendResponse(res, 400, false, `Upload error: ${err.message}`);
    return;
  }

  if (err.message && err.message.includes('Format file tidak didukung')) {
    sendResponse(res, 400, false, err.message);
    return;
  }

  sendResponse(res, 500, false, 'Terjadi kesalahan internal pada server');
};
