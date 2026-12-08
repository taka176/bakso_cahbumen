import { Router } from 'express';
import { OrderController } from '../controllers/orderController';
import { authenticate } from '../middlewares/auth';
import { authorizeRole } from '../middlewares/role';
import { validate } from '../middlewares/validate';
import { createOrderSchema, updateOrderStatusSchema } from '../validators/schemas';

const router = Router();

router.use(authenticate);

// Pelanggan
router.get('/me', authorizeRole(['pelanggan']), OrderController.getMyOrders);
router.post('/', authorizeRole(['pelanggan']), validate(createOrderSchema), OrderController.createOrder);

// Admin
router.get('/', authorizeRole(['admin']), OrderController.getAllOrders);
router.patch(
  '/:id/status',
  authorizeRole(['admin']),
  validate(updateOrderStatusSchema),
  OrderController.updateStatus
);
router.delete('/:id', authorizeRole(['admin']), OrderController.deleteOrder);

export default router;
