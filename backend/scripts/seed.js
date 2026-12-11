const bcrypt = require('bcryptjs');
const env = require('../src/config/env');
const { connectDB, disconnectDB } = require('../src/config/db');
const User = require('../src/models/User');
const PgListing = require('../src/models/PgListing');
const Favourite = require('../src/models/Favourite');
const Notification = require('../src/models/Notification');

// Curated Unsplash accommodation photos (free under Unsplash License)
const SAMPLE_PHOTOS = {
  modernBedroom1:
    'https://images.unsplash.com/photo-1522771739844-6a9f6d5f14af?auto=format&fit=crop&w=1080&q=80',
  modernBedroom2:
    'https://images.unsplash.com/photo-1505693416388-ac5ce068fe85?auto=format&fit=crop&w=1080&q=80',
  twinRoom:
    'https://images.unsplash.com/photo-1595526114035-0d45ed16cfbf?auto=format&fit=crop&w=1080&q=80',
  cozyRoom:
    'https://images.unsplash.com/photo-1560448204-e02f11c3d0e2?auto=format&fit=crop&w=1080&q=80',
  studioRoom:
    'https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?auto=format&fit=crop&w=1080&q=80',
  studyCorner:
    'https://images.unsplash.com/photo-1540518614846-7eded433c457?auto=format&fit=crop&w=1080&q=80',
  diningLounge:
    'https://images.unsplash.com/photo-1554995207-c18c203602cb?auto=format&fit=crop&w=1080&q=80',
  brightInterior:
    'https://images.unsplash.com/photo-1513694203232-719a280e022f?auto=format&fit=crop&w=1080&q=80',
};

const DEMO_PGS = [
  {
    pgName: 'Emerald Nest Residences (Demo)',
    description:
      'Demonstration listing: Quiet, sunlit rooms near Velachery MRTS station with high-speed Wi-Fi, home-style meals, and biometric entry.',
    businessContact: { phone: '9000010001', email: 'emerald.demo@pgfinder.local' },
    address: {
      line1: '14, 2nd Cross Street, Vijaya Nagar',
      locality: 'Velachery',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600042',
      fullAddress: '14, 2nd Cross Street, Vijaya Nagar, Velachery, Chennai 600042',
    },
    coordinates: [80.2206, 12.9759],
    minRent: 7500,
    maxRent: 13500,
    genderCategory: 'Boys',
    sharingTypes: ['Single', 'Double', 'Triple'],
    roomTypes: ['AC', 'Non-AC'],
    foodAvailable: true,
    foodDetails: '3 daily South & North Indian meals included',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: true,
      powerBackup: true,
      cctv: true,
      housekeeping: true,
      waterPurifier: true,
      attachedBathroom: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.modernBedroom1, caption: 'Single AC Suite', order: 0 },
      { url: SAMPLE_PHOTOS.twinRoom, caption: 'Twin Sharing Room', order: 1 },
      { url: SAMPLE_PHOTOS.diningLounge, caption: 'Common Lounge', order: 2 },
    ],
  },
  {
    pgName: 'Lotus Pearl Women’s PG (Demo)',
    description:
      'Demonstration listing: Safe, women-managed hostel in Velachery near Phoenix Marketcity with 24/7 CCTV, warden support, and nutritious dining.',
    businessContact: { phone: '9000010002', email: 'lotus.demo@pgfinder.local' },
    address: {
      line1: '28, Bypass Road, Tansi Nagar',
      locality: 'Velachery',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600042',
      fullAddress: '28, Bypass Road, Tansi Nagar, Velachery, Chennai 600042',
    },
    coordinates: [80.2248, 12.9812],
    minRent: 8000,
    maxRent: 14500,
    genderCategory: 'Girls',
    sharingTypes: ['Single', 'Double', 'Triple'],
    roomTypes: ['AC', 'Non-AC'],
    foodAvailable: true,
    foodDetails: 'Breakfast, lunch box & dinner included',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: false,
      powerBackup: true,
      cctv: true,
      housekeeping: true,
      waterPurifier: true,
      studyRoom: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.brightInterior, caption: 'Bright Twin Bedroom', order: 0 },
      { url: SAMPLE_PHOTOS.studyCorner, caption: 'Study Space', order: 1 },
    ],
  },
  {
    pgName: 'Guindy Tech Park Stay (Demo)',
    description:
      'Demonstration listing: Walkable to Guindy Industrial Estate & Metro station. Ideal for working professionals.',
    businessContact: { phone: '9000010003', email: 'guindy.demo@pgfinder.local' },
    address: {
      line1: '9, Race Course Road',
      locality: 'Guindy',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600032',
      fullAddress: '9, Race Course Road, Guindy, Chennai 600032',
    },
    coordinates: [80.2209, 13.0067],
    minRent: 8500,
    maxRent: 15000,
    genderCategory: 'Unisex',
    sharingTypes: ['Single', 'Double'],
    roomTypes: ['AC'],
    foodAvailable: true,
    foodDetails: 'Buffet breakfast and dinner',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: true,
      powerBackup: true,
      cctv: true,
      housekeeping: true,
      gym: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.studioRoom, caption: 'Executive AC Room', order: 0 },
      { url: SAMPLE_PHOTOS.modernBedroom2, caption: 'Double Sharing', order: 1 },
    ],
  },
  {
    pgName: 'T. Nagar Heritage Co-Living (Demo)',
    description:
      'Demonstration listing: Centrally located near Pondy Bazaar & Panagal Park with quiet study desks and fast fibre Wi-Fi.',
    businessContact: { phone: '9000010004', email: 'tnagar.demo@pgfinder.local' },
    address: {
      line1: '42, North Usman Road',
      locality: 'T. Nagar',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600017',
      fullAddress: '42, North Usman Road, T. Nagar, Chennai 600017',
    },
    coordinates: [80.2341, 13.0418],
    minRent: 9000,
    maxRent: 16500,
    genderCategory: 'Girls',
    sharingTypes: ['Single', 'Double'],
    roomTypes: ['AC', 'Non-AC'],
    foodAvailable: true,
    foodDetails: 'Pure vegetarian home-style meals',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: false,
      powerBackup: true,
      cctv: true,
      housekeeping: true,
      waterPurifier: true,
      attachedBathroom: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.cozyRoom, caption: 'Cozy Single Room', order: 0 },
      { url: SAMPLE_PHOTOS.diningLounge, caption: 'Dining Area', order: 1 },
    ],
  },
  {
    pgName: 'Anna Nagar Scholar Hub (Demo)',
    description:
      'Demonstration listing: Designed for civil service & university aspirants near Anna Nagar Tower Park with dedicated quiet reading lounge.',
    businessContact: { phone: '9000010005', email: 'annanagar.demo@pgfinder.local' },
    address: {
      line1: '18, 2nd Avenue, Anna Nagar East',
      locality: 'Anna Nagar',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600102',
      fullAddress: '18, 2nd Avenue, Anna Nagar East, Chennai 600102',
    },
    coordinates: [80.2090, 13.0850],
    minRent: 7000,
    maxRent: 12500,
    genderCategory: 'Boys',
    sharingTypes: ['Single', 'Double', 'Triple'],
    roomTypes: ['AC', 'Non-AC'],
    foodAvailable: true,
    foodDetails: 'Healthy meals + evening filter coffee',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: true,
      powerBackup: true,
      cctv: true,
      studyRoom: true,
      waterPurifier: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.studyCorner, caption: 'Scholar Room', order: 0 },
      { url: SAMPLE_PHOTOS.twinRoom, caption: 'Twin Sharing', order: 1 },
    ],
  },
  {
    pgName: 'Anna Nagar West Comfort PG (Demo)',
    description:
      'Demonstration listing: Spacious ventilated rooms near Thirumangalam Metro with laundry and two-wheeler parking.',
    businessContact: { phone: '9000010006', email: 'annawest.demo@pgfinder.local' },
    address: {
      line1: '7, Park Road, Anna Nagar West',
      locality: 'Anna Nagar',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600040',
      fullAddress: '7, Park Road, Anna Nagar West, Chennai 600040',
    },
    coordinates: [80.1972, 13.0885],
    minRent: 6500,
    maxRent: 11000,
    genderCategory: 'Girls',
    sharingTypes: ['Double', 'Triple', 'Four Sharing'],
    roomTypes: ['Non-AC'],
    foodAvailable: true,
    foodDetails: 'Three meals daily',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: true,
      cctv: true,
      waterPurifier: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.brightInterior, caption: 'Ventilated Room', order: 0 },
      { url: SAMPLE_PHOTOS.modernBedroom1, caption: 'Double Room', order: 1 },
    ],
  },
  {
    pgName: 'Porur Lakeview Residency (Demo)',
    description:
      'Demonstration listing: Close to DLF IT Park & Sri Ramachandra University. Peaceful neighbourhood with shuttle connectivity.',
    businessContact: { phone: '9000010007', email: 'porur.demo@pgfinder.local' },
    address: {
      line1: '55, Mount Poonamallee High Road',
      locality: 'Porur',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600116',
      fullAddress: '55, Mount Poonamallee High Road, Porur, Chennai 600116',
    },
    coordinates: [80.1588, 13.0382],
    minRent: 6500,
    maxRent: 12000,
    genderCategory: 'Unisex',
    sharingTypes: ['Single', 'Double', 'Triple'],
    roomTypes: ['AC', 'Non-AC'],
    foodAvailable: false,
    foodDetails: 'Self-cooking pantry available',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: true,
      powerBackup: true,
      cctv: true,
      housekeeping: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.modernBedroom2, caption: 'Lakeview Room', order: 0 },
      { url: SAMPLE_PHOTOS.studioRoom, caption: 'Pantry & Lounge', order: 1 },
    ],
  },
  {
    pgName: 'Pallavaram Airport Gate PG (Demo)',
    description:
      'Demonstration listing: Budget-friendly stay 5 minutes from Pallavaram Railway Station and Chennai Airport Metro.',
    businessContact: { phone: '9000010008', email: 'pallavaram.demo@pgfinder.local' },
    address: {
      line1: '21, GST Road, Zamin Pallavaram',
      locality: 'Pallavaram',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600043',
      fullAddress: '21, GST Road, Zamin Pallavaram, Chennai 600043',
    },
    coordinates: [80.1491, 12.9675],
    minRent: 5500,
    maxRent: 9500,
    genderCategory: 'Boys',
    sharingTypes: ['Double', 'Triple', 'Four Sharing'],
    roomTypes: ['Non-AC'],
    foodAvailable: true,
    foodDetails: 'Breakfast and dinner included',
    amenities: {
      wifi: true,
      washingMachine: false,
      parking: true,
      powerBackup: true,
      cctv: true,
      waterPurifier: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.twinRoom, caption: 'Triple Sharing', order: 0 },
      { url: SAMPLE_PHOTOS.cozyRoom, caption: 'Double Room', order: 1 },
    ],
  },
  {
    pgName: 'Tambaram Campus Haven (Demo)',
    description:
      'Demonstration listing: Popular among MCC and MIT students in Tambaram East with study desks and hygienic mess.',
    businessContact: { phone: '9000010009', email: 'tambaram.demo@pgfinder.local' },
    address: {
      line1: '12, Velachery Main Road, East Tambaram',
      locality: 'Tambaram',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600059',
      fullAddress: '12, Velachery Main Road, East Tambaram, Chennai 600059',
    },
    coordinates: [80.1164, 12.9249],
    minRent: 5000,
    maxRent: 9000,
    genderCategory: 'Boys',
    sharingTypes: ['Double', 'Triple', 'Four Sharing'],
    roomTypes: ['AC', 'Non-AC'],
    foodAvailable: true,
    foodDetails: 'Three fresh meals daily',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: true,
      cctv: true,
      studyRoom: true,
      waterPurifier: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.studyCorner, caption: 'Student Room', order: 0 },
      { url: SAMPLE_PHOTOS.brightInterior, caption: 'Common Hall', order: 1 },
    ],
  },
  {
    pgName: 'Sholinganallur Tech Oasis PG (Demo)',
    description:
      'Demonstration listing: Modern co-living steps from Sholinganallur junction and major OMR IT campuses.',
    businessContact: { phone: '9000010010', email: 'sholinganallur.demo@pgfinder.local' },
    address: {
      line1: '88, Classic Farms Road, Sholinganallur',
      locality: 'Sholinganallur',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600119',
      fullAddress: '88, Classic Farms Road, Sholinganallur, Chennai 600119',
    },
    coordinates: [80.2279, 12.9010],
    minRent: 9000,
    maxRent: 17000,
    genderCategory: 'Unisex',
    sharingTypes: ['Single', 'Double'],
    roomTypes: ['AC'],
    foodAvailable: true,
    foodDetails: 'Multi-cuisine weekday & weekend menu',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: true,
      powerBackup: true,
      cctv: true,
      housekeeping: true,
      gym: true,
      attachedBathroom: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.studioRoom, caption: 'Premium AC Studio', order: 0 },
      { url: SAMPLE_PHOTOS.modernBedroom1, caption: 'Double Suite', order: 1 },
    ],
  },
  {
    pgName: 'Sholinganallur Grace Women’s Hostel (Demo)',
    description:
      'Demonstration listing: Secure women’s PG near Infosys & TCS campuses with biometric access and indoor laundry.',
    businessContact: { phone: '9000010011', email: 'grace.demo@pgfinder.local' },
    address: {
      line1: '19, Elcot Avenue, Sholinganallur',
      locality: 'Sholinganallur',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600119',
      fullAddress: '19, Elcot Avenue, Sholinganallur, Chennai 600119',
    },
    coordinates: [80.2240, 12.8975],
    minRent: 7500,
    maxRent: 13000,
    genderCategory: 'Girls',
    sharingTypes: ['Single', 'Double', 'Triple'],
    roomTypes: ['AC', 'Non-AC'],
    foodAvailable: true,
    foodDetails: 'Homely breakfast, lunch & dinner',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: true,
      powerBackup: true,
      cctv: true,
      housekeeping: true,
      waterPurifier: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.modernBedroom2, caption: 'AC Room', order: 0 },
      { url: SAMPLE_PHOTOS.diningLounge, caption: 'Lounge', order: 1 },
    ],
  },
  {
    pgName: 'Thoraipakkam Urban Stay (Demo)',
    description:
      'Demonstration listing: Contemporary rooms right off OMR Thoraipakkam bus stop with dual-band gigabit Wi-Fi for remote workers.',
    businessContact: { phone: '9000010012', email: 'thoraipakkam.demo@pgfinder.local' },
    address: {
      line1: '104, Rajiv Gandhi Salai, Thoraipakkam',
      locality: 'Thoraipakkam',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600097',
      fullAddress: '104, Rajiv Gandhi Salai, Thoraipakkam, Chennai 600097',
    },
    coordinates: [80.2358, 12.9389],
    minRent: 8000,
    maxRent: 14000,
    genderCategory: 'Boys',
    sharingTypes: ['Single', 'Double', 'Triple'],
    roomTypes: ['AC', 'Non-AC'],
    foodAvailable: false,
    foodDetails: 'Optional tiffin tie-up & shared kitchen',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: true,
      powerBackup: true,
      cctv: true,
      housekeeping: true,
      attachedBathroom: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.cozyRoom, caption: 'Work-friendly Room', order: 0 },
      { url: SAMPLE_PHOTOS.twinRoom, caption: 'Twin AC Room', order: 1 },
    ],
  },
  {
    pgName: 'Perungudi Pearl Executive PG (Demo)',
    description:
      'Demonstration listing: Minutes from RMZ Millenia and World Trade Center Perungudi. Clean AC rooms with daily housekeeping.',
    businessContact: { phone: '9000010013', email: 'perungudi.demo@pgfinder.local' },
    address: {
      line1: '31, Burma Colony, Perungudi',
      locality: 'Perungudi',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600096',
      fullAddress: '31, Burma Colony, Perungudi, Chennai 600096',
    },
    coordinates: [80.2415, 12.9654],
    minRent: 8500,
    maxRent: 15500,
    genderCategory: 'Girls',
    sharingTypes: ['Single', 'Double'],
    roomTypes: ['AC'],
    foodAvailable: true,
    foodDetails: 'Nutritious vegetarian & non-veg options',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: true,
      powerBackup: true,
      cctv: true,
      housekeeping: true,
      waterPurifier: true,
      attachedBathroom: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.brightInterior, caption: 'Executive Bedroom', order: 0 },
      { url: SAMPLE_PHOTOS.modernBedroom1, caption: 'Single Room', order: 1 },
    ],
  },
  {
    pgName: 'OMR Breeze Smart Co-Living (Demo)',
    description:
      'Demonstration listing: Along OMR Karapakkam corridor with ergonomic desks, rooftop lounge, and zero-curfew smart lock access.',
    businessContact: { phone: '9000010014', email: 'omrbreeze.demo@pgfinder.local' },
    address: {
      line1: '212, OMR Main Road, Karapakkam',
      locality: 'OMR',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600097',
      fullAddress: '212, OMR Main Road, Karapakkam, OMR, Chennai 600097',
    },
    coordinates: [80.2286, 12.9156],
    minRent: 7800,
    maxRent: 14800,
    genderCategory: 'Unisex',
    sharingTypes: ['Single', 'Double', 'Triple'],
    roomTypes: ['AC', 'Non-AC'],
    foodAvailable: false,
    foodDetails: 'Community kitchen & café lounge',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: true,
      powerBackup: true,
      cctv: true,
      gym: true,
      studyRoom: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.studioRoom, caption: 'OMR Co-Living Room', order: 0 },
      { url: SAMPLE_PHOTOS.diningLounge, caption: 'Café Lounge', order: 1 },
    ],
  },
  {
    pgName: 'OMR Navalur Horizon PG (Demo)',
    description:
      'Demonstration listing: Affordable shared and single rooms near SIPCOT IT Park OMR with shuttle parking and backup power.',
    businessContact: { phone: '9000010015', email: 'navalur.demo@pgfinder.local' },
    address: {
      line1: '77, OMR Service Road, Navalur',
      locality: 'OMR',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600130',
      fullAddress: '77, OMR Service Road, Navalur, OMR, Chennai 600130',
    },
    coordinates: [80.2268, 12.8458],
    minRent: 6000,
    maxRent: 10500,
    genderCategory: 'Boys',
    sharingTypes: ['Double', 'Triple', 'Four Sharing'],
    roomTypes: ['AC', 'Non-AC'],
    foodAvailable: true,
    foodDetails: 'Three meals daily',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: true,
      powerBackup: true,
      cctv: true,
      waterPurifier: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.twinRoom, caption: 'Double Sharing', order: 0 },
      { url: SAMPLE_PHOTOS.modernBedroom2, caption: 'Triple Room', order: 1 },
    ],
  },
  {
    pgName: 'Velachery Metro Comforts (Demo)',
    description:
      'Demonstration listing: Cozy, pocket-friendly accommodation near Velachery 100 Feet Bypass Road with RO water and high-speed Wi-Fi.',
    businessContact: { phone: '9000010016', email: 'velacherymetro.demo@pgfinder.local' },
    address: {
      line1: '63, 100 Feet Road, Velachery',
      locality: 'Velachery',
      city: 'Chennai',
      state: 'Tamil Nadu',
      pincode: '600042',
      fullAddress: '63, 100 Feet Road, Velachery, Chennai 600042',
    },
    coordinates: [80.2181, 12.9792],
    minRent: 6200,
    maxRent: 10800,
    genderCategory: 'Unisex',
    sharingTypes: ['Double', 'Triple', 'Four Sharing'],
    roomTypes: ['Non-AC', 'AC'],
    foodAvailable: true,
    foodDetails: 'Home-style meals twice daily',
    amenities: {
      wifi: true,
      washingMachine: true,
      parking: false,
      powerBackup: true,
      cctv: true,
      waterPurifier: true,
    },
    photos: [
      { url: SAMPLE_PHOTOS.cozyRoom, caption: 'Bright Double Room', order: 0 },
      { url: SAMPLE_PHOTOS.studyCorner, caption: 'Work Desk', order: 1 },
    ],
  },
];

async function seedDatabase({ closeConnection = true } = {}) {
  if (env.isProd) {
    throw new Error('Demo account seeding is disabled in production.');
  }
  if (!env.enableDemoSeed) {
    console.log('[Seed] ENABLE_DEMO_SEED=false; skipping demo seed.');
    return;
  }

  const demoPassword = String(process.env.DEMO_SEED_PASSWORD || '').trim();
  if (demoPassword.length < 8) {
    throw new Error(
      'Set DEMO_SEED_PASSWORD (minimum 8 characters) in your local .env before running demo seed.'
    );
  }

  await connectDB();

  const passwordHash = await bcrypt.hash(demoPassword, 12);

  // 1. Upsert Demo User Account
  const demoUser = await User.findOneAndUpdate(
    { email: 'user.demo@pgfinder.local' },
    {
      $set: {
        role: 'user',
        name: 'Aravind Krishnan (Demo User)',
        email: 'user.demo@pgfinder.local',
        passwordHash,
        dateOfBirth: new Date('2001-05-14'),
        phone: '9000000001',
        address: '12, Gandhi Nagar, Adyar, Chennai 600020',
        gender: 'Male',
        occupation: 'Employee',
        employmentDetails: {
          companyName: 'Plant Green Inertia Pvt Ltd (Demo)',
          yearsOfExperience: 2,
        },
        preferences: {
          budgetMin: 7000,
          budgetMax: 13500,
          preferredLocation: 'Velachery',
          preferredLatitude: 12.9759,
          preferredLongitude: 80.2206,
          preferredRoomType: 'AC',
          preferredFood: true,
          preferredSharing: ['Single', 'Double'],
          preferredAmenities: ['Wi-Fi', 'Washing Machine', 'Parking'],
        },
        isDemo: true,
      },
    },
    { upsert: true, returnDocument: 'after' }
  );

  // 2. Upsert Demo Owner Account
  const demoOwner = await User.findOneAndUpdate(
    { email: 'owner.demo@pgfinder.local' },
    {
      $set: {
        role: 'owner',
        name: 'Meenakshi Sundaram (Demo Owner)',
        email: 'owner.demo@pgfinder.local',
        passwordHash,
        phone: '9000010001',
        address: '14, 2nd Cross Street, Vijaya Nagar, Velachery, Chennai 600042',
        isDemo: true,
      },
    },
    { upsert: true, returnDocument: 'after' }
  );

  // Second demo owner so other properties belong to another owner (for ownership isolation tests!)
  const secondaryOwner = await User.findOneAndUpdate(
    { email: 'owner2.demo@pgfinder.local' },
    {
      $set: {
        role: 'owner',
        name: 'Karthik Rajan (Demo Owner 2)',
        email: 'owner2.demo@pgfinder.local',
        passwordHash,
        phone: '9000010002',
        address: '88, Classic Farms Road, Sholinganallur, Chennai 600119',
        isDemo: true,
      },
    },
    { upsert: true, returnDocument: 'after' }
  );

  // 3. Upsert 16 Demo PG Listings across Chennai localities
  const seededPgs = [];
  for (let i = 0; i < DEMO_PGS.length; i += 1) {
    const item = DEMO_PGS[i];
    const assignedOwner = i < 4 ? demoOwner._id : secondaryOwner._id;

    const existing = await PgListing.findOne({ pgName: item.pgName, isDemo: true });
    if (existing) {
      const inferredDistrict =
        ['Tambaram', 'Pallavaram'].includes(item.address?.locality) ||
        (item.address?.fullAddress || '').includes('Navalur')
          ? 'Chengalpattu'
          : 'Chennai';
      if (!existing.address?.district || existing.listingSource !== 'demo') {
        existing.address.district = existing.address?.district || inferredDistrict;
        existing.listingSource = 'demo';
        await existing.save();
      }
      seededPgs.push(existing);
    } else {
      const inferredDistrict =
        ['Tambaram', 'Pallavaram'].includes(item.address?.locality) ||
        (item.address?.fullAddress || '').includes('Navalur')
          ? 'Chengalpattu'
          : 'Chennai';
      const created = await PgListing.create({
        ownerId: assignedOwner,
        pgName: item.pgName,
        description: item.description,
        businessContact: item.businessContact,
        address: {
          ...item.address,
          district: item.address?.district || inferredDistrict,
        },
        location: {
          type: 'Point',
          coordinates: item.coordinates,
        },
        minRent: item.minRent,
        maxRent: item.maxRent,
        genderCategory: item.genderCategory,
        sharingTypes: item.sharingTypes,
        roomTypes: item.roomTypes,
        foodAvailable: item.foodAvailable,
        foodDetails: item.foodDetails,
        amenities: item.amenities,
        photos: item.photos,
        status: 'published',
        isVerifiedListing: false,
        isDemo: true,
        listingSource: 'demo',
        newPgNotificationSent: true,
      });
      seededPgs.push(created);
    }
  }

  // 4. Ensure initial favourites for demoUser if empty
  const existingFavCount = await Favourite.countDocuments({ userId: demoUser._id });
  if (existingFavCount === 0 && seededPgs.length >= 2) {
    for (const pg of seededPgs.slice(0, 2)) {
      await Favourite.updateOne(
        { userId: demoUser._id, pgId: pg._id },
        { $setOnInsert: { userId: demoUser._id, pgId: pg._id } },
        { upsert: true }
      );
      const count = await Favourite.countDocuments({ pgId: pg._id });
      await PgListing.updateOne({ _id: pg._id }, { $set: { favouriteCount: count } });
    }
  }

  // 5. Seed a welcome notification if none exist
  const notifCount = await Notification.countDocuments();
  if (notifCount === 0 && seededPgs.length > 0) {
    await Notification.create({
      targetRole: 'user',
      type: 'NEW_PG',
      title: 'New PG Added!',
      body: `New PG Added! Discover ${seededPgs[0].pgName} in ${seededPgs[0].address.locality} starting from ₹${seededPgs[0].minRent.toLocaleString('en-IN')}.`,
      data: {
        pgId: seededPgs[0]._id.toString(),
        locality: seededPgs[0].address.locality,
        minRent: seededPgs[0].minRent,
      },
    });
  }

  console.log(
    `[Seed] Ready: ${seededPgs.length} Chennai demo PGs, Demo User (user.demo@pgfinder.local), Demo Owner (owner.demo@pgfinder.local)`
  );

  if (closeConnection) {
    await disconnectDB();
  }
}

if (require.main === module) {
  seedDatabase({ closeConnection: true })
    .then(() => process.exit(0))
    .catch((err) => {
      console.error('[Seed Error]', err);
      process.exit(1);
    });
}

module.exports = { seedDatabase, DEMO_PGS };
