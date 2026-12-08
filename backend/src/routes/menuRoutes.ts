import { Router } from 'express';
import { MenuController } from '../controllers/menuController';
import { authenticate } from '../middlewares/auth';
import { authorizeRole } from '../middlewares/role';
import { uploadMenuPhoto } from '../middlewares/upload';
import { validate } from '../middlewares/validate';
import { menuSchema } from '../validators/schemas';

const router = Router();

router.use(authenticate);

router.get('/', MenuController.getAll);
router.get('/:id', MenuController.getById);

// Admin Only
router.post(
  '/',
  authorizeRole(['admin']),
  uploadMenuPhoto.single('foto'),
  validate(menuSchema),
  MenuController.create
);

router.put(
  '/:id',
  authorizeRole(['admin']),
  uploadMenuPhoto.single('foto'),
  validate(menuSchema),
  MenuController.update
);

router.delete('/:id', authorizeRole(['admin']), MenuController.delete);

export default router;
