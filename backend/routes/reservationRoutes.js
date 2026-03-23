import express from 'express';
import { authMiddleware, authorize } from '../middlewares/auth.js';
import {
  createReservation,
  getMyReservations,
  getAllReservations,
  getReservationById,
  cancelReservation,
  approveReservation,
  rejectReservation,
} from '../controllers/reservationController.js';

const router = express.Router();

// All routes require authentication
router.use(authMiddleware);

// ─── Teacher / Club routes ──────────────────────────────────────────
router.post('/', authorize('teacher', 'club'), createReservation);
router.get('/my', authorize('teacher', 'club'), getMyReservations);
router.patch('/:id/cancel', authorize('teacher', 'club'), cancelReservation);

// ─── Admin routes ───────────────────────────────────────────────────
router.get('/', authorize('admin'), getAllReservations);
router.patch('/:id/approve', authorize('admin'), approveReservation);
router.patch('/:id/reject', authorize('admin'), rejectReservation);

// ─── Shared routes (owner or admin) ────────────────────────────────
router.get('/:id', getReservationById);

export default router;
