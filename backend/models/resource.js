import mongoose from 'mongoose';

const resourceSchema = new mongoose.Schema(
  {
    name: {
      type: String,
      required: true,
      trim: true,
      // e.g. "Room B201", "Projector #3"
    },
    resourceType: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'ResourceType',
      required: true,
    },
    status: {
      type: String,
      enum: ['available', 'in_use', 'maintenance', 'retired'],
      default: 'available',
    },
    // Flexible key-value store matching the ResourceType's customFields.
    // Use dot notation in queries: { 'customFieldValues.capacity': { $gte: 20 } }
    customFieldValues: {
      type: Map,
      of: mongoose.Schema.Types.Mixed,
      default: {},
    },
    location: {
      type: String, // e.g. "Building A, Floor 2"
      default: null,
    },
    image: {
      type: String, // Photo URL
      default: null,
    },
    blockedPeriods: {
      type: [
        {
          startDate: { type: Date, required: true },
          endDate: { type: Date, required: true },
        },
      ],
      default: [],
    },
    // Weekly recurring schedule — which sessions are blocked each day.
    // Shape: { monday: [0,1,0,0,0,0], tuesday: [0,0,0,0,0,0], ... }
    // 0 = available, 1 = blocked. Array indices map to config/sessions.js.
    weeklySchedule: {
      monday: { type: [Number], default: [] },
      tuesday: { type: [Number], default: [] },
      wednesday: { type: [Number], default: [] },
      thursday: { type: [Number], default: [] },
      friday: { type: [Number], default: [] },
      saturday: { type: [Number], default: [] },
      sunday: { type: [Number], default: [] },
    },
  },
  { timestamps: true }
);

export default mongoose.model('Resource', resourceSchema);