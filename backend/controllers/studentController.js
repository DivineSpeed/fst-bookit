import { Readable } from 'stream';
import csvParser from 'csv-parser';
import Student from '../models/student.js';
import asyncHandler from '../utils/asyncHandler.js';
import ApiError from '../utils/ApiError.js';
import QueryFeatures from '../utils/QueryFeatures.js';

/**
 * POST /api/students/upload
 * Admin uploads a CSV file to bulk insert/update students.
 * Uses upsert: updates existing students (by email) or inserts new ones.
 *
 * CSV format:
 *   name,email,section,club
 *   Ali Ben Salah,ali@student.fst.utm.tn,LST-INFO-S4,
 *   Fatima Zahra,fatima@student.fst.utm.tn,LST-INFO-S4,Robotics Club
 */
export const uploadStudents = asyncHandler(async (req, res) => {
  if (!req.file) {
    throw new ApiError(400, 'CSV file is required. Upload with field name "file"');
  }

  if (!req.file.originalname.endsWith('.csv')) {
    throw new ApiError(400, 'Only CSV files are accepted');
  }

  const rows = await parseCSVBuffer(req.file.buffer);

  if (rows.length === 0) {
    throw new ApiError(400, 'CSV file is empty or has no data rows');
  }

  const results = { total: rows.length, inserted: 0, updated: 0, failed: 0 };
  const errors = [];

  for (let i = 0; i < rows.length; i++) {
    const row = rows[i];
    const rowNum = i + 2; // +2 because row 1 is the header

    // Validate required fields
    const validation = validateStudentRow(row, rowNum);
    if (validation) {
      errors.push(validation);
      results.failed++;
      continue;
    }

    try {
      const result = await Student.findOneAndUpdate(
        { email: row.email.toLowerCase().trim() },
        {
          name: row.name.trim(),
          email: row.email.toLowerCase().trim(),
          section: row.section.trim(),
          club: row.club?.trim() || null,
        },
        { upsert: true, new: true, rawResult: true }
      );

      if (result.lastErrorObject?.updatedExisting) {
        results.updated++;
      } else {
        results.inserted++;
      }
    } catch (error) {
      errors.push({ row: rowNum, error: error.message });
      results.failed++;
    }
  }

  res.status(201).json({ success: true, summary: results, errors });
});

/**
 * GET /api/students
 * Admin lists all students with filtering, sorting, pagination.
 *
 * Useful filters:
 *   ?section=LST-INFO-S4
 *   ?club=Robotics Club
 */
export const getAllStudents = asyncHandler(async (req, res) => {
  const features = new QueryFeatures(Student.find(), req.query)
    .filter()
    .search()
    .sort()
    .selectFields()
    .paginate();

  const data = await features.query;
  const pagination = await features.getPaginationInfo(Student);

  res.json({ success: true, data, pagination });
});

/**
 * GET /api/students/sections
 * Returns a sorted list of unique section values.
 */
export const getUniqueSections = asyncHandler(async (_req, res) => {
  const sections = await Student.distinct('section');
  sections.sort();

  res.json({ success: true, count: sections.length, data: sections });
});

/**
 * GET /api/students/clubs
 * Returns a sorted list of unique club values (excludes null).
 */
export const getUniqueClubs = asyncHandler(async (_req, res) => {
  const clubs = await Student.distinct('club', { club: { $ne: null } });
  clubs.sort();

  res.json({ success: true, count: clubs.length, data: clubs });
});

/**
 * GET /api/students/:id
 * Admin gets a single student by ID.
 */
export const getStudentById = asyncHandler(async (req, res) => {
  const student = await Student.findById(req.params.id);
  if (!student) throw new ApiError(404, 'Student not found');

  res.json({ success: true, data: student });
});

/**
 * DELETE /api/students/:id
 * Admin deletes a single student.
 */
export const deleteStudent = asyncHandler(async (req, res) => {
  const student = await Student.findByIdAndDelete(req.params.id);
  if (!student) throw new ApiError(404, 'Student not found');

  res.json({ success: true, message: 'Student deleted successfully' });
});

/**
 * DELETE /api/students/section/:section
 * Admin deletes all students in a specific section.
 */
export const deleteBySection = asyncHandler(async (req, res) => {
  const { section } = req.params;

  const result = await Student.deleteMany({ section });

  if (result.deletedCount === 0) {
    throw new ApiError(404, `No students found in section "${section}"`);
  }

  res.json({
    success: true,
    message: `Deleted ${result.deletedCount} students from section "${section}"`,
  });
});

/**
 * DELETE /api/students
 * Admin deletes all students. Requires confirmation query param.
 *   DELETE /api/students?confirm=true
 */
export const deleteAllStudents = asyncHandler(async (req, res) => {
  if (req.query.confirm !== 'true') {
    throw new ApiError(
      400,
      'This will delete ALL students. Add ?confirm=true to proceed.'
    );
  }

  const result = await Student.deleteMany({});

  res.json({
    success: true,
    message: `Deleted all ${result.deletedCount} students`,
  });
});

// ─── Helpers ────────────────────────────────────────────────────────

/**
 * Parses a CSV buffer into an array of row objects using csv-parser.
 */
function parseCSVBuffer(buffer) {
  return new Promise((resolve, reject) => {
    const rows = [];
    const stream = Readable.from(buffer.toString());

    stream
      .pipe(csvParser())
      .on('data', (row) => rows.push(row))
      .on('end', () => resolve(rows))
      .on('error', (err) => reject(new ApiError(400, `CSV parsing error: ${err.message}`)));
  });
}

/**
 * Validates a single CSV row. Returns an error object if invalid, null if valid.
 */
function validateStudentRow(row, rowNum) {
  if (!row.name || !row.name.trim()) {
    return { row: rowNum, error: 'Name is required' };
  }
  if (!row.email || !row.email.trim()) {
    return { row: rowNum, error: 'Email is required' };
  }
  if (!row.section || !row.section.trim()) {
    return { row: rowNum, error: 'Section is required' };
  }
  // Basic email format check
  const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  if (!emailRegex.test(row.email.trim())) {
    return { row: rowNum, error: `Invalid email format: "${row.email.trim()}"` };
  }
  return null;
}
