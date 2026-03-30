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
  },
  { timestamps: true }
);

export default mongoose.model('Resource', resourceSchema);