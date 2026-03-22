const mongoose = require('mongoose');
 
const userSchema = new mongoose.Schema(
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
    password: {
      type: String,
      required: true,
      // Hash with bcrypt before saving
    },
    role: {
      type: String,
      enum: ['admin', 'teacher', 'club'],
      default: 'admin',
    },
    profileImage: {
      type: String, // URL or file path
      default: null,
    },
  },
  { timestamps: true }
);
 
module.exports = mongoose.model('User', userSchema);