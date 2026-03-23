import mongoose from 'mongoose';
 
const userSchema = new mongoose.Schema(
  {
    firebaseUid: {
      type: String,
      required: true,
      unique: true,
      // The Firebase Auth UID — links this MongoDB user to their Firebase identity
    },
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
    role: {
      type: String,
      enum: ['admin', 'teacher', 'club'],
      required: true,
    },
    profileImage: {
      type: String, // URL or file path
      default: null,
    },
    onesignalPlayerId: {
      type: String, // OneSignal player ID for push notifications
      default: null,
    },
  },
  { timestamps: true }
);
 
export default mongoose.model('User', userSchema);