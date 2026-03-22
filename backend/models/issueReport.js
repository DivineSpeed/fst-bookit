const mongoose = require('mongoose');

const issueReportSchema = new mongoose.Schema(
  {
    reportedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    resource: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Resource',
      required: true,
    },
    type: {
      type: String,
      enum: ['damage', 'malfunction', 'conflict', 'other'],
      required: true,
    },
    description: {
      type: String,
      required: true,
      trim: true,
    },
    images: {
      type: [String], // Optional photo URLs
      default: [],
    },
    status: {
      type: String,
      enum: ['open', 'in_progress', 'resolved', 'dismissed'],
      default: 'open',
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('IssueReport', issueReportSchema);