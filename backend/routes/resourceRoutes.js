import express from 'express';
import { authMiddleware, authorize } from '../middlewares/auth.js';
import { upload } from '../middlewares/upload.js';
import {
  createResource,
  getAllResources,
  getResourceById,
  updateResource,
  deleteResource,
} from '../controllers/resourceController.js';

const router = express.Router();

// All routes require authentication
router.use(authMiddleware);

// Anyone authenticated can read
router.get('/', getAllResources);
router.get('/:id', getResourceById);

// Only admins can create, update, delete (with optional image upload)
router.post('/', authorize('admin'), upload.single('image'), createResource);
router.put('/:id', authorize('admin'), upload.single('image'), updateResource);
router.delete('/:id', authorize('admin'), deleteResource);

export default router;
