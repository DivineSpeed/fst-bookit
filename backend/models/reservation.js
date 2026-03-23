import mongoose from 'mongoose';

const reservationSchema = new mongoose.Schema(
  {
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    resource: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Resource',
      required: true,
    },
    startTime: {
      type: Date,
      required: true,
    },
    endTime: {
      type: Date,
      required: true,
    },
    status: {
      type: String,
      enum: ['pending', 'approved', 'rejected', 'cancelled', 'completed'],
      default: 'pending',
    },
    purpose: {
      type: String,
      default: null,
    },
    isRecurring: {
      type: Boolean,
      default: false,
      // For future weekly lab slots etc.
    },
    section: {
      type: String,
      default: null,
    },
    club: {
      type: String,
      default: null,
    },
    adminNote: {
      type: String,
      default: null,
      // Reason for rejection or approval note
    },
  },
  { timestamps: true }
);

// Index for efficient time-slot overlap queries
reservationSchema.index({ resource: 1, startTime: 1, endTime: 1 });

export default mongoose.model('Reservation', reservationSchema);