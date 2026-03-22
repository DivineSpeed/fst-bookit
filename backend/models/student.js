const mongoose = require('mongoose');

const studentSchema = new mongoose.Schema(
  {
    name: {
      type: String,
      required: true,
      trim: true,
    },
    email: {
      type: String,
      required: true,
      unique: true,
      lowercase: true,
      trim: true,
    },
    section: {
      type: String,
      required: true,
      trim: true,
    },
    club: {
      type: String,
      default: null,
      trim: true,
      // e.g. "Robotics Club", null if not a member
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Student', studentSchema);