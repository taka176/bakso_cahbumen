import { Router } from 'express';
import { PaymentController } from '../controllers/paymentController';
import { authenticate } from '../middlewares/auth';
import { authorizeRole } from '../middlewares/role';
import { validate } from '../middlewares/validate';
import { createMidtransTokenSchema } from '../validators/schemas';

const router = Router();

router.use(authenticate);

router.post(
  '/midtrans-token',
  authorizeRole(['pelanggan']),
  validate(createMidtransTokenSchema),
  PaymentController.createMidtransToken
);

export default router;
