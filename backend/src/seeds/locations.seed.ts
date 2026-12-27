import { LocationModel } from '../models/location.model';

const locationSeedData = [
  // ── Regions ──────────────────────────────────────────────────────────────
  { type: 'REGION', name: 'Addis Ababa', nameAmharic: 'አዲስ አበባ', slug: 'addis-ababa', order: 1 },
  { type: 'REGION', name: 'Oromia', nameAmharic: 'ኦሮሚያ', slug: 'oromia', order: 2 },
  { type: 'REGION', name: 'Amhara', nameAmharic: 'አማራ', slug: 'amhara', order: 3 },
  { type: 'REGION', name: 'Tigray', nameAmharic: 'ትግራይ', slug: 'tigray', order: 4 },
  { type: 'REGION', name: 'SNNPR', nameAmharic: 'ደቡብ', slug: 'snnpr', order: 5 },
  { type: 'REGION', name: 'Dire Dawa', nameAmharic: 'ድሬዳዋ', slug: 'dire-dawa', order: 6 },
  { type: 'REGION', name: 'Somali', nameAmharic: 'ሶማሌ', slug: 'somali', order: 7 },
  { type: 'REGION', name: 'Afar', nameAmharic: 'አፋር', slug: 'afar', order: 8 },
  { type: 'REGION', name: 'Harari', nameAmharic: 'ሐረሪ', slug: 'harari', order: 9 },
  { type: 'REGION', name: 'Gambela', nameAmharic: 'ጋምቤላ', slug: 'gambela', order: 10 },
  { type: 'REGION', name: 'Benishangul-Gumuz', nameAmharic: 'ቤንሻንጉል ጉሙዝ', slug: 'benishangul-gumuz', order: 11 },
  { type: 'REGION', name: 'Sidama', nameAmharic: 'ሲዳማ', slug: 'sidama', order: 12 },
  { type: 'REGION', name: 'South West Ethiopia', nameAmharic: 'ደቡብ ምዕራብ', slug: 'south-west-ethiopia', order: 13 },
  { type: 'REGION', name: 'Central Ethiopia', nameAmharic: 'መካከለኛ ኢትዮጵያ', slug: 'central-ethiopia', order: 14 },

  // ── Cities ────────────────────────────────────────────────────────────────
  { type: 'CITY', name: 'Addis Ababa', nameAmharic: 'አዲስ አበባ', region: 'Addis Ababa', slug: 'city-addis-ababa', order: 1 },
  { type: 'CITY', name: 'Dire Dawa', nameAmharic: 'ድሬዳዋ', region: 'Dire Dawa', slug: 'city-dire-dawa', order: 2 },
  { type: 'CITY', name: 'Adama', nameAmharic: 'አዳማ', region: 'Oromia', slug: 'city-adama', order: 3 },
  { type: 'CITY', name: 'Hawassa', nameAmharic: 'ሐዋሳ', region: 'Sidama', slug: 'city-hawassa', order: 4 },
  { type: 'CITY', name: 'Bahir Dar', nameAmharic: 'ባሕር ዳር', region: 'Amhara', slug: 'city-bahir-dar', order: 5 },
  { type: 'CITY', name: 'Gondar', nameAmharic: 'ጎንደር', region: 'Amhara', slug: 'city-gondar', order: 6 },
  { type: 'CITY', name: 'Mekelle', nameAmharic: 'መቐለ', region: 'Tigray', slug: 'city-mekelle', order: 7 },
  { type: 'CITY', name: 'Jimma', nameAmharic: 'ጅማ', region: 'Oromia', slug: 'city-jimma', order: 8 },
  { type: 'CITY', name: 'Bishoftu', nameAmharic: 'ቢሾፍቱ', region: 'Oromia', slug: 'city-bishoftu', order: 9 },
  { type: 'CITY', name: 'Shashamane', nameAmharic: 'ሻሸመኔ', region: 'Oromia', slug: 'city-shashamane', order: 10 },
  { type: 'CITY', name: 'Nekemte', nameAmharic: 'ነቀምት', region: 'Oromia', slug: 'city-nekemte', order: 11 },
  { type: 'CITY', name: 'Dessie', nameAmharic: 'ደሴ', region: 'Amhara', slug: 'city-dessie', order: 12 },
  { type: 'CITY', name: 'Jijiga', nameAmharic: 'ጅጅጋ', region: 'Somali', slug: 'city-jijiga', order: 13 },
  { type: 'CITY', name: 'Sodo', nameAmharic: 'ሶዶ', region: 'SNNPR', slug: 'city-sodo', order: 14 },
  { type: 'CITY', name: 'Harar', nameAmharic: 'ሐረር', region: 'Harari', slug: 'city-harar', order: 15 },
  { type: 'CITY', name: 'Debre Berhan', nameAmharic: 'ደብረ ብርሃን', region: 'Amhara', slug: 'city-debre-berhan', order: 16 },
  { type: 'CITY', name: 'Debre Markos', nameAmharic: 'ደብረ ማርቆስ', region: 'Amhara', slug: 'city-debre-markos', order: 17 },
  { type: 'CITY', name: 'Asosa', nameAmharic: 'አሶሳ', region: 'Benishangul-Gumuz', slug: 'city-asosa', order: 18 },
  { type: 'CITY', name: 'Gambela', nameAmharic: 'ጋምቤላ', region: 'Gambela', slug: 'city-gambela', order: 19 },
  { type: 'CITY', name: 'Arba Minch', nameAmharic: 'አርባ ምንጭ', region: 'SNNPR', slug: 'city-arba-minch', order: 20 },
  { type: 'CITY', name: 'Dilla', nameAmharic: 'ዲላ', region: 'SNNPR', slug: 'city-dilla', order: 21 },
  { type: 'CITY', name: 'Burayu', nameAmharic: 'ቡራዩ', region: 'Oromia', slug: 'city-burayu', order: 22 },
  { type: 'CITY', name: 'Dukem', nameAmharic: 'ዱከም', region: 'Oromia', slug: 'city-dukem', order: 23 },
  { type: 'CITY', name: 'Holeta', nameAmharic: 'ሆለታ', region: 'Oromia', slug: 'city-holeta', order: 24 },

  // ── Addis Ababa Sub-cities ─────────────────────────────────────────────────
  { type: 'SUB_CITY', name: 'Addis Ketema', nameAmharic: 'አዲስ ከተማ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'sc-addis-ketema', order: 1 },
  { type: 'SUB_CITY', name: 'Akaki Kaliti', nameAmharic: 'አቃቂ ቃሊቲ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'sc-akaki-kaliti', order: 2 },
  { type: 'SUB_CITY', name: 'Arada', nameAmharic: 'አራዳ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'sc-arada', order: 3 },
  { type: 'SUB_CITY', name: 'Bole', nameAmharic: 'ቦሌ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'sc-bole', order: 4 },
  { type: 'SUB_CITY', name: 'Gulele', nameAmharic: 'ጉለሌ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'sc-gulele', order: 5 },
  { type: 'SUB_CITY', name: 'Kirkos', nameAmharic: 'ቂርቆስ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'sc-kirkos', order: 6 },
  { type: 'SUB_CITY', name: 'Kolfe Keranio', nameAmharic: 'ቆልፈ ቀራኒዮ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'sc-kolfe-keranio', order: 7 },
  { type: 'SUB_CITY', name: 'Lideta', nameAmharic: 'ልደታ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'sc-lideta', order: 8 },
  { type: 'SUB_CITY', name: 'Nifas Silk-Lafto', nameAmharic: 'ንፋስ ስልክ ላፍቶ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'sc-nifas-silk-lafto', order: 9 },
  { type: 'SUB_CITY', name: 'Lemi Kura', nameAmharic: 'ለሚ ኩራ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'sc-lemi-kura', order: 10 },
  { type: 'SUB_CITY', name: 'Yeka', nameAmharic: 'የካ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'sc-yeka', order: 11 },

  // ── Popular Addis Neighborhoods ───────────────────────────────────────────
  { type: 'NEIGHBORHOOD', name: 'Bole Medhanialem', nameAmharic: 'ቦሌ መድኃኒዓለም', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-bole-medhanialem', order: 1 },
  { type: 'NEIGHBORHOOD', name: 'Bole Atlas', nameAmharic: 'ቦሌ አትላስ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-bole-atlas', order: 2 },
  { type: 'NEIGHBORHOOD', name: 'Sarbet', nameAmharic: 'ሳርቤት', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-sarbet', order: 3 },
  { type: 'NEIGHBORHOOD', name: 'Kazanchis', nameAmharic: 'ካዛንቺስ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-kazanchis', order: 4 },
  { type: 'NEIGHBORHOOD', name: 'Megenagna', nameAmharic: 'መገናኛ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-megenagna', order: 5 },
  { type: 'NEIGHBORHOOD', name: 'CMC', nameAmharic: 'ሲ.ኤም.ሲ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-cmc', order: 6 },
  { type: 'NEIGHBORHOOD', name: 'Summit', nameAmharic: 'ሰሚት', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-summit', order: 7 },
  { type: 'NEIGHBORHOOD', name: 'Ayat', nameAmharic: 'አያት', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-ayat', order: 8 },
  { type: 'NEIGHBORHOOD', name: 'Jemo', nameAmharic: 'ጀሞ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-jemo', order: 9 },
  { type: 'NEIGHBORHOOD', name: 'Gerji', nameAmharic: 'ገርጂ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-gerji', order: 10 },
  { type: 'NEIGHBORHOOD', name: 'Piassa', nameAmharic: 'ፒያሳ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-piassa', order: 11 },
  { type: 'NEIGHBORHOOD', name: 'Merkato', nameAmharic: 'መርካቶ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-merkato', order: 12 },
  { type: 'NEIGHBORHOOD', name: 'Kality', nameAmharic: 'ቃሊቲ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-kality', order: 13 },
  { type: 'NEIGHBORHOOD', name: 'Shiro Meda', nameAmharic: 'ሽሮ ሜዳ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-shiro-meda', order: 14 },
  { type: 'NEIGHBORHOOD', name: 'Ferensay', nameAmharic: 'ፈረንሳይ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-ferensay', order: 15 },
  { type: 'NEIGHBORHOOD', name: 'Arat Kilo', nameAmharic: 'አራት ኪሎ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-arat-kilo', order: 16 },
  { type: 'NEIGHBORHOOD', name: 'Sidist Kilo', nameAmharic: 'ስድስት ኪሎ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-sidist-kilo', order: 17 },
  { type: 'NEIGHBORHOOD', name: 'Urael', nameAmharic: 'ኡራኤል', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-urael', order: 18 },
  { type: 'NEIGHBORHOOD', name: 'Old Airport', nameAmharic: 'አሮጌ አውሮፕላን ማረፊያ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-old-airport', order: 19 },
  { type: 'NEIGHBORHOOD', name: 'Lebu', nameAmharic: 'ለቡ', region: 'Addis Ababa', city: 'Addis Ababa', slug: 'nbh-lebu', order: 20 },
];

export async function seedLocations(): Promise<void> {
  try {
    const count = await LocationModel.countDocuments();
    if (count > 0) {
      console.log(`✓ Locations already seeded (${count} records). Skipping.`);
      return;
    }

    await LocationModel.insertMany(locationSeedData, { ordered: false });
    console.log(`✓ Seeded ${locationSeedData.length} Ethiopian locations successfully.`);
  } catch (err: any) {
    if (err.code === 11000) {
      console.log('✓ Locations already exist (duplicate key). Skipping seed.');
    } else {
      console.error('⚠ Failed to seed locations:', err.message);
    }
  }
}
