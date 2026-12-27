import mongoose, { Document, Schema } from 'mongoose';

export interface IAmenity {
  name: string;
  nameAmharic?: string;
  icon?: string;        // icon identifier for mobile
  category: string;     // 'utilities' | 'security' | 'comfort' | 'outdoor' | 'building'
  isActive: boolean;
  order: number;
}

export type AmenityDocument = Document & IAmenity;

const amenitySchema = new Schema<IAmenity>(
  {
    name:         { type: String, required: true, trim: true, unique: true },
    nameAmharic:  { type: String, trim: true, default: '' },
    icon:         { type: String, trim: true, default: '' },
    category:     { type: String, trim: true, required: true, index: true },
    isActive:     { type: Boolean, default: true },
    order:        { type: Number, default: 0 },
  },
  {
    timestamps: false,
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

export const AmenityModel = mongoose.model<IAmenity>('Amenity', amenitySchema);

// ─── Seed data ────────────────────────────────────────────────────────────────
const amenitySeedData: Omit<IAmenity, 'isActive' | 'order'>[] = [
  // Utilities
  { name: 'Water 24/7', nameAmharic: '24/7 ውሃ', icon: 'water', category: 'utilities' },
  { name: 'Electricity', nameAmharic: 'ኤሌክትሪክ', icon: 'electricity', category: 'utilities' },
  { name: 'Generator', nameAmharic: 'ጀነሬተር', icon: 'generator', category: 'utilities' },
  { name: 'Solar Power', nameAmharic: 'ሶላር', icon: 'solar', category: 'utilities' },
  { name: 'Internet/WiFi', nameAmharic: 'ኢንተርኔት', icon: 'wifi', category: 'utilities' },
  // Security
  { name: 'Security Guard', nameAmharic: 'ጥበቃ', icon: 'security', category: 'security' },
  { name: 'CCTV', nameAmharic: 'ካሜራ ቁጥጥር', icon: 'cctv', category: 'security' },
  { name: 'Compound Wall', nameAmharic: 'ቅጥር ግቢ', icon: 'compound', category: 'security' },
  { name: 'Electric Fence', nameAmharic: 'ኤሌክትሪክ አጥር', icon: 'fence', category: 'security' },
  { name: 'Intercom', nameAmharic: 'ኢንተርኮም', icon: 'intercom', category: 'security' },
  // Comfort
  { name: 'Furnished', nameAmharic: 'የታጠቀ', icon: 'furnished', category: 'comfort' },
  { name: 'Air Conditioning', nameAmharic: 'ኤር ኮንዲሽን', icon: 'ac', category: 'comfort' },
  { name: 'Elevator', nameAmharic: 'ሊፍት', icon: 'elevator', category: 'comfort' },
  { name: 'Balcony', nameAmharic: 'ሸቀጥ', icon: 'balcony', category: 'comfort' },
  { name: 'Laundry Room', nameAmharic: 'ልብስ ማጠቢያ', icon: 'laundry', category: 'comfort' },
  { name: 'Storage Room', nameAmharic: 'ማጠራቀሚያ', icon: 'storage', category: 'comfort' },
  // Outdoor
  { name: 'Garden', nameAmharic: 'የአትክልት ስፍራ', icon: 'garden', category: 'outdoor' },
  { name: 'Parking', nameAmharic: 'ፓርኪንግ', icon: 'parking', category: 'outdoor' },
  { name: 'Garage', nameAmharic: 'ጋራጅ', icon: 'garage', category: 'outdoor' },
  { name: 'Swimming Pool', nameAmharic: 'ፑል', icon: 'pool', category: 'outdoor' },
  { name: 'Playground', nameAmharic: 'የህጻናት መጫወቻ', icon: 'playground', category: 'outdoor' },
  // Building
  { name: 'Near Main Road', nameAmharic: 'ዋና መንገድ አጠገብ', icon: 'road', category: 'building' },
  { name: 'Near School', nameAmharic: 'ትምህርት ቤት አጠገብ', icon: 'school', category: 'building' },
  { name: 'Near Market', nameAmharic: 'ገበያ አጠገብ', icon: 'market', category: 'building' },
  { name: 'Near Hospital', nameAmharic: 'ሆስፒታል አጠገብ', icon: 'hospital', category: 'building' },
];

export async function seedAmenities(): Promise<void> {
  try {
    const count = await AmenityModel.countDocuments();
    if (count > 0) {
      console.log(`✓ Amenities already seeded (${count} records). Skipping.`);
      return;
    }
    const docs = amenitySeedData.map((a, i) => ({ ...a, isActive: true, order: i + 1 }));
    await AmenityModel.insertMany(docs, { ordered: false });
    console.log(`✓ Seeded ${docs.length} amenities successfully.`);
  } catch (err: any) {
    if (err.code === 11000) {
      console.log('✓ Amenities already exist. Skipping seed.');
    } else {
      console.error('⚠ Failed to seed amenities:', err.message);
    }
  }
}
