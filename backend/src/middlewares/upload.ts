import multer, { FileFilterCallback } from 'multer';
import path from 'path';
import fs from 'fs';
import { Request } from 'express';
import { menuUploadDir } from '../utils/paths';

if (!fs.existsSync(menuUploadDir)) {
  fs.mkdirSync(menuUploadDir, { recursive: true });
}

const allowedExtensions = ['.jpg', '.jpeg', '.png', '.webp'];
const allowedMimeTypes = [
  'image/jpeg',
  'image/jpg',
  'image/png',
  'image/webp',
];

const storage = multer.diskStorage({
  destination: (_req: Request, _file: Express.Multer.File, cb) => {
    cb(null, menuUploadDir);
  },
  filename: (_req: Request, file: Express.Multer.File, cb) => {
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1e9);
    const originalExtension = path.extname(file.originalname).toLowerCase();
    const extension = allowedExtensions.includes(originalExtension)
      ? originalExtension
      : file.mimetype === 'image/png'
        ? '.png'
        : file.mimetype === 'image/webp'
          ? '.webp'
          : '.jpg';
    cb(null, `menu-${uniqueSuffix}${extension}`);
  },
});

const fileFilter = (_req: Request, file: Express.Multer.File, cb: FileFilterCallback) => {
  const extension = path.extname(file.originalname).toLowerCase();
  const mimeAllowed = allowedMimeTypes.includes(file.mimetype);
  // Some platforms send application/octet-stream for multipart uploads.
  const unknownMimeWithImageExtension =
    (file.mimetype === 'application/octet-stream' || !file.mimetype) &&
    allowedExtensions.includes(extension);

  if (mimeAllowed || unknownMimeWithImageExtension) {
    cb(null, true);
  } else {
    cb(new Error('Format file tidak didukung! Gunakan JPG, PNG, atau WEBP.'));
  }
};

export const uploadMenuPhoto = multer({
  storage,
  limits: { fileSize: 2 * 1024 * 1024 }, // 2 Megabytes
  fileFilter,
});
