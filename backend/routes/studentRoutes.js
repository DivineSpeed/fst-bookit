import express from 'express';
import { authMiddleware, authorize } from '../middlewares/auth.js';
import { upload } from '../middlewares/upload.js';
import {
  uploadStudents,
  getAllStudents,
  getStudentById,
  deleteStudent,
  deleteBySection,
  deleteAllStudents,
} from '../controllers/studentController.js';

const router = express.Router();

// All routes require authentication + admin role
router.use(authMiddleware, authorize('admin'));

// CSV upload (reuses multer memory storage, field name = "file")
router.post('/upload', upload.single('file'), uploadStudents);

// List & get
router.get('/', getAllStudents);
router.get('/:id', getStudentById);

// Delete operations
router.delete('/section/:section', deleteBySection);
router.delete('/:id', deleteStudent);
router.delete('/', deleteAllStudents);

export default router;
