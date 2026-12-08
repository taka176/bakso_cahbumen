import path from 'path';

// Resolve from this file instead of process.cwd() so uploads keep working
// whether the server is started from backend/ or from the repository root.
export const uploadsRoot = path.resolve(__dirname, '..', '..', 'uploads');
export const menuUploadDir = path.join(uploadsRoot, 'menu');
