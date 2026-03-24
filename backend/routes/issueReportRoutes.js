import express from 'express';
import { authMiddleware, authorize } from '../middlewares/auth.js';
import { upload } from '../middlewares/upload.js';
import {
  createIssueReport,
  getMyIssueReports,
  getAllIssueReports,
  getIssueReportById,
  updateIssueStatus,
  deleteIssueReport,
} from '../controllers/issueReportController.js';

const router = express.Router();

// All routes require authentication
router.use(authMiddleware);

// ─── Teacher / Club routes ──────────────────────────────────────────
router.post('/', authorize('teacher', 'club'), upload.array('images', 5), createIssueReport);
router.get('/my', authorize('teacher', 'club'), getMyIssueReports);

// ─── Admin routes ───────────────────────────────────────────────────
router.get('/', authorize('admin'), getAllIssueReports);
router.patch('/:id/status', authorize('admin'), updateIssueStatus);
router.delete('/:id', authorize('admin'), deleteIssueReport);

// ─── Shared routes (owner or admin) ────────────────────────────────
router.get('/:id', getIssueReportById);

export default router;
