const mongoose = require('mongoose');

const customFieldSchema = new mongoose.Schema(
  {
    fieldName: {
      type: String,
      required: true,
      trim: true,
    },
    label: {
      type: String,
      required: true,
      trim: true,
    },
    fieldType: {
      type: String,
      enum: ['string', 'number', 'boolean', 'enum'],
      required: true,
    },
    required: {
      type: Boolean,
      default: false,
    },
    enumValues: {
      type: [String],
      default: [],
      // Only used when fieldType === 'enum'
    },
    defaultValue: {
      type: mongoose.Schema.Types.Mixed,
      default: null,
    },
  },
  { _id: false } // No separate _id for sub-documents
);

const resourceTypeSchema = new mongoose.Schema(
  {
    name: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      // e.g. "Room", "Projector", "Whiteboard"
    },
    description: {
      type: String,
      default: null,
    },
    icon: {
      type: String, // Icon name or URL for the Flutter UI
      default: null,
    },
    customFields: {
      type: [customFieldSchema],
      default: [],
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('ResourceType', resourceTypeSchema);