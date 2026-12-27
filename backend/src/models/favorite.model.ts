import mongoose, { Document, Schema, Types } from 'mongoose';

export interface IFavorite {
  user: Types.ObjectId;
  property: Types.ObjectId;
  createdAt?: Date;
}

export type FavoriteDocument = Document & IFavorite;

const favoriteSchema = new Schema<IFavorite>(
  {
    user: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    property: {
      type: Schema.Types.ObjectId,
      ref: 'Property',
      required: true,
      index: true,
    },
  },
  {
    timestamps: { createdAt: true, updatedAt: false },
    toJSON: {
      virtuals: true,
      transform: (_doc, ret: any) => {
        ret.id = ret._id.toString();
        delete ret._id;
        delete ret.__v;
        return ret;
      },
    },
  }
);

// Each user can only favorite a property once
favoriteSchema.index({ user: 1, property: 1 }, { unique: true });

export const FavoriteModel = mongoose.model<IFavorite>('Favorite', favoriteSchema);
