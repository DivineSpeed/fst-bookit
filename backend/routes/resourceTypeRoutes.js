import express from 'express';
import { authMiddleware, authorize } from '../middlewares/auth.js';
import {
  createResourceType,
  getAllResourceTypes,
  getResourceTypeById,
  updateResourceType,
  deleteResourceType,
} from '../controllers/resourceTypeController.js';

const router = express.Router();

// All routes require authentication
router.use(authMiddleware);

// Anyone authenticated can read
router.get('/', getAllResourceTypes);
router.get('/:id', getResourceTypeById);

// Only admins can create, update, delete
router.post('/', authorize('admin'), createResourceType);
router.put('/:id', authorize('admin'), updateResourceType);
router.delete('/:id', authorize('admin'), deleteResourceType);

export default router;
