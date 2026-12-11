const request = require('supertest');
const mongoose = require('mongoose');
const { MongoMemoryServer } = require('mongodb-memory-server');
const env = require('../src/config/env');
const { validateProductionConfig } = env;
const createApp = require('../src/app');
const PgListing = require('../src/models/PgListing');
const User = require('../src/models/User');
const Notification = require('../src/models/Notification');
const { DAILY_QUOTES, getQuoteForDate } = require('../src/utils/quotes');
const { deduplicateWithRegistered } = require('../src/services/externalPlacesService');
const { calculateSmartMatch } = require('../src/services/smartMatchService');
const {
  setEmailTransportForTest,
  resetEmailTransportForTest,
} = require('../src/services/emailService');

let mongoServer;
let app;
let usingLocalTestDb = false;

beforeAll(async () => {
  process.env.NODE_ENV = 'test';
  const localTestUri =
    process.env.TEST_MONGODB_URI || 'mongodb://127.0.0.1:27017/pg_finder_test';

  try {
    await mongoose.connect(localTestUri, { serverSelectionTimeoutMS: 3000 });
    await mongoose.connection.db.dropDatabase();
    await Promise.all([
      PgListing.syncIndexes(),
    ]);
    usingLocalTestDb = true;
  } catch (_err) {
    mongoServer = await MongoMemoryServer.create({
      instance: { launchTimeout: 60000 },
    });
    const uri = mongoServer.getUri();
    await mongoose.connect(uri);
  }
  app = createApp();
});

afterAll(async () => {
  if (usingLocalTestDb && mongoose.connection.readyState === 1) {
    await mongoose.connection.db.dropDatabase();
  }
  await mongoose.disconnect();
  if (mongoServer) {
    await mongoServer.stop();
  }
});

describe('PG App Backend API Suite', () => {
  let userToken;
  let ownerToken;
  let secondOwnerToken;
  let createdPgId;
  let secondPgId;

  test('GET /api/health returns connected MongoDB status and PG App branding', async () => {
    const res = await request(app).get('/api/health');
    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.service).toBe('PG App API');
    expect(res.body.database.connected).toBe(true);
    expect(res.body.integrations).toBeDefined();
    expect(res.body.integrations.googleOAuthConfigured).toBeUndefined();
  });

  test('GET /api/quotes/today returns deterministic daily quote from >=50 quotes pool', async () => {
    expect(DAILY_QUOTES.length).toBeGreaterThanOrEqual(50);
    const res1 = await request(app).get('/api/quotes/today?date=2026-12-09');
    const res2 = await request(app).get('/api/quotes/today?date=2026-12-09');
    const res3 = await request(app).get('/api/quotes/today?date=2026-12-10');

    expect(res1.status).toBe(200);
    expect(res1.body.quote.author).toBe('PG App Daily');
    expect(res1.body.quote.quote).toBe(res2.body.quote.quote);
    expect(res1.body.quote.quote).not.toBe(res3.body.quote.quote);
    expect(getQuoteForDate('2026-12-09').index).toBe(res1.body.quote.index);
  });

  test('User registration validates 10-digit phone and conditional Studying fields', async () => {
    const badPhoneRes = await request(app)
      .post('/api/auth/register/user')
      .send({
        name: 'Test Student',
        dateOfBirth: '2003-04-10',
        email: 'student1@example.com',
        password: 'Password@123',
        address: 'Velachery, Chennai',
        phone: '12345',
        gender: 'Female',
        occupation: 'Studying',
        educationDetails: {
          institution: 'Anna University',
          course: 'B.E. CSE',
          yearOfStudy: '3rd Year',
        },
      });
    expect(badPhoneRes.status).toBe(400);

    const missingEduRes = await request(app)
      .post('/api/auth/register/user')
      .send({
        name: 'Test Student',
        dateOfBirth: '2003-04-10',
        email: 'student1@example.com',
        password: 'Password@123',
        address: 'Velachery, Chennai',
        phone: '9876543210',
        gender: 'Female',
        occupation: 'Studying',
      });
    expect(missingEduRes.status).toBe(400);

    const validRes = await request(app)
      .post('/api/auth/register/user')
      .send({
        name: 'Priya Dharshini',
        dateOfBirth: '2003-04-10',
        email: 'priya.student@example.com',
        password: 'Password@123',
        address: '10, Velachery Main Rd, Chennai',
        phone: '9876543210',
        gender: 'Female',
        occupation: 'Studying',
        educationDetails: {
          institution: 'Anna University',
          course: 'B.E. CSE',
          yearOfStudy: '3rd Year',
        },
      });

    expect(validRes.status).toBe(201);
    expect(validRes.body.token).toBeTruthy();
    expect(validRes.body.user.role).toBe('user');
    expect(validRes.body.user.passwordHash).toBeUndefined();
    userToken = validRes.body.token;
  });

  test('Owner registration creates owner account and initial PG listing', async () => {
    const res = await request(app)
      .post('/api/auth/register/owner')
      .send({
        ownerName: 'Suresh Kumar',
        pgName: 'Velachery Sunrise PG',
        contactNumber: '9876500111',
        email: 'owner.sunrise@example.com',
        password: 'Password@123',
        pgAddress: '22, Tansi Nagar, Velachery, Chennai 600042',
        locality: 'Velachery',
        latitude: 12.9759,
        longitude: 80.2206,
        minRent: 8000,
        maxRent: 13000,
        genderCategory: 'Girls',
        sharingTypes: ['Single', 'Double'],
        roomTypes: ['AC', 'Non-AC'],
        foodAvailable: true,
        amenities: { wifi: true, washingMachine: true, parking: true },
        photos: ['https://images.unsplash.com/photo-1522771739844-6a9f6d5f14af?w=800'],
      });

    expect(res.status).toBe(201);
    expect(res.body.user.role).toBe('owner');
    expect(res.body.pg.pgName).toBe('Velachery Sunrise PG');
    ownerToken = res.body.token;
    createdPgId = res.body.pg.id;

    // Register a second owner + PG in Sholinganallur for comparison and ownership isolation tests
    const res2 = await request(app)
      .post('/api/auth/register/owner')
      .send({
        ownerName: 'Ramesh Babu',
        pgName: 'Sholinganallur Tech Stay',
        contactNumber: '9876500222',
        email: 'owner.tech@example.com',
        password: 'Password@123',
        pgAddress: '45, OMR Road, Sholinganallur, Chennai 600119',
        locality: 'Sholinganallur',
        latitude: 12.901,
        longitude: 80.2279,
        minRent: 9500,
        maxRent: 15500,
        genderCategory: 'Unisex',
        sharingTypes: ['Single'],
        roomTypes: ['AC'],
        foodAvailable: false,
        amenities: { wifi: true, parking: true },
      });
    expect(res2.status).toBe(201);
    secondOwnerToken = res2.body.token;
    secondPgId = res2.body.pg.id;
  });

  test('Login rejects wrong role and invalid credentials', async () => {
    const wrongRole = await request(app).post('/api/auth/login').send({
      email: 'priya.student@example.com',
      password: 'Password@123',
      role: 'owner',
    });
    expect(wrongRole.status).toBe(403);

    const wrongPass = await request(app).post('/api/auth/login').send({
      email: 'priya.student@example.com',
      password: 'WrongPassword',
      role: 'user',
    });
    expect(wrongPass.status).toBe(401);

    const okLogin = await request(app).post('/api/auth/login').send({
      email: 'priya.student@example.com',
      password: 'Password@123',
      role: 'user',
    });
    expect(okLogin.status).toBe(200);
    expect(okLogin.body.token).toBeTruthy();
  });

  test('Nearby geospatial search returns PGs within 5 km and empty message when none match', async () => {
    const nearVelachery = await request(app).get(
      '/api/pgs/nearby?lat=12.9765&lng=80.2210&radiusKm=5&includeExternal=false'
    );
    expect(nearVelachery.status).toBe(200);
    expect(nearVelachery.body.count).toBe(1);
    expect(nearVelachery.body.pgs[0].pgName).toBe('Velachery Sunrise PG');

    const farAway = await request(app).get(
      '/api/pgs/nearby?lat=11.0168&lng=76.9558&radiusKm=5&includeExternal=false'
    );
    expect(farAway.status).toBe(200);
    expect(farAway.body.count).toBe(0);
    expect(farAway.body.emptyMessage).toBe('No PGs available near your location');
  });

  test('Combined PG search and filtering returns exact matches', async () => {
    const res = await request(app).get(
      '/api/pgs?location=Velachery&gender=Girls&roomType=AC&foodAvailable=true&maxRent=10000'
    );
    expect(res.status).toBe(200);
    expect(res.body.pgs.length).toBe(1);
    expect(res.body.pgs[0].id).toBe(createdPgId);
  });

  test('Favourites prevent duplicates, update count atomically, and protect user privacy from owner', async () => {
    const add1 = await request(app)
      .post(`/api/favourites/${createdPgId}`)
      .set('Authorization', `Bearer ${userToken}`);
    expect(add1.status).toBe(201);
    expect(add1.body.favouriteCount).toBe(1);

    // Duplicate add should NOT increment favouriteCount again
    const addDup = await request(app)
      .post(`/api/favourites/${createdPgId}`)
      .set('Authorization', `Bearer ${userToken}`);
    expect(addDup.status).toBe(200);
    expect(addDup.body.alreadyFavourited).toBe(true);
    expect(addDup.body.favouriteCount).toBe(1);

    // Owner checks favourite count: strictly count only, ZERO user PII
    const ownerFavRes = await request(app)
      .get(`/api/owners/pgs/${createdPgId}/favourite-count`)
      .set('Authorization', `Bearer ${ownerToken}`);
    expect(ownerFavRes.status).toBe(200);
    expect(ownerFavRes.body.favouriteCount).toBe(1);
    expect(ownerFavRes.body.users).toBeUndefined();
    expect(JSON.stringify(ownerFavRes.body)).not.toContain('priya.student@example.com');

    // Remove favourite decrements count
    const delRes = await request(app)
      .delete(`/api/favourites/${createdPgId}`)
      .set('Authorization', `Bearer ${userToken}`);
    expect(delRes.status).toBe(200);
    expect(delRes.body.favouriteCount).toBe(0);
  });

  test('Owner ownership isolation prevents editing another owner property and editing does not send duplicate notification', async () => {
    const forbiddenEdit = await request(app)
      .patch(`/api/pgs/${createdPgId}`)
      .set('Authorization', `Bearer ${secondOwnerToken}`)
      .send({ minRent: 7000 });
    expect(forbiddenEdit.status).toBe(403);

    const beforeNotifs = await Notification.countDocuments({ 'data.pgId': createdPgId });

    const validEdit = await request(app)
      .patch(`/api/pgs/${createdPgId}`)
      .set('Authorization', `Bearer ${ownerToken}`)
      .send({ minRent: 8200 });
    expect(validEdit.status).toBe(200);
    expect(validEdit.body.pg.minRent).toBe(8200);

    const afterNotifs = await Notification.countDocuments({ 'data.pgId': createdPgId });
    expect(afterNotifs).toBe(beforeNotifs);
  });

  test('Compare endpoint and Smart PG Match compute accurate results', async () => {
    const compareRes = await request(app)
      .post('/api/pgs/compare')
      .send({ pgIds: [createdPgId, secondPgId], lat: 12.9759, lng: 80.2206 });
    expect(compareRes.status).toBe(200);
    expect(compareRes.body.comparison.length).toBe(2);

    const matchRes = await request(app)
      .post('/api/recommendations/match')
      .set('Authorization', `Bearer ${userToken}`)
      .send({
        budgetMin: 7500,
        budgetMax: 12000,
        preferredLocation: 'Velachery',
        preferredRoomType: 'AC',
        preferredFood: true,
        preferredSharing: ['Double'],
        preferredAmenities: ['Wi-Fi', 'Washing Machine', 'Parking'],
      });
    expect(matchRes.status).toBe(200);
    expect(matchRes.body.recommendations.length).toBe(2);
    expect(matchRes.body.recommendations[0].id).toBe(createdPgId);
    expect(matchRes.body.recommendations[0].smartMatch.score).toBe(100);
    expect(matchRes.body.recommendations[0].smartMatch.label).toBe('Excellent Match');
  });

  test('Profile edit persists changes and rejects invalid file upload', async () => {
    const patchRes = await request(app)
      .patch('/api/users/profile')
      .set('Authorization', `Bearer ${userToken}`)
      .send({ address: '99, Updated Velachery Address, Chennai' });
    expect(patchRes.status).toBe(200);
    expect(patchRes.body.profile.address).toBe('99, Updated Velachery Address, Chennai');

    const badUpload = await request(app)
      .post('/api/uploads/images')
      .attach('images', Buffer.from('not-an-image'), {
        filename: 'test.txt',
        contentType: 'text/plain',
      });
    expect(badUpload.status).toBe(400);

    // Minimal valid 1x1 PNG buffer
    const png1x1 = Buffer.from(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      'base64'
    );
    const goodUpload = await request(app)
      .post('/api/uploads/images')
      .attach('images', png1x1, {
        filename: 'room.png',
        contentType: 'image/png',
      });
    expect(goodUpload.status).toBe(201);
    expect(goodUpload.body.photos.length).toBe(1);
    expect(goodUpload.body.photos[0].url).toContain('/uploads/');
  });

  test('Real email registration normalises case/spaces, accepts standard domains, and rejects duplicates', async () => {
    const gmailReg = await request(app)
      .post('/api/auth/register/user')
      .send({
        name: 'Kavin Kumar',
        dateOfBirth: '2002-08-15',
        email: '  Kavin.Kumar+pg@Gmail.COM  ',
        password: 'Password@123',
        address: '45, Five Roads, Salem',
        phone: '9876541230',
        gender: 'Male',
        occupation: 'Employee',
        employmentDetails: { companyName: 'Zoho Corp', yearsOfExperience: 2 },
      });

    expect(gmailReg.status).toBe(201);
    expect(gmailReg.body.user.email).toBe('kavin.kumar+pg@gmail.com');
    expect(gmailReg.body.user.emailVerified).toBeUndefined();

    // Duplicate email with different case/whitespace must be rejected
    const dupReg = await request(app)
      .post('/api/auth/register/user')
      .send({
        name: 'Duplicate User',
        dateOfBirth: '2002-08-15',
        email: 'kavin.kumar+pg@gmail.com',
        password: 'Password@123',
        address: 'Salem, Tamil Nadu',
        phone: '9876541231',
        gender: 'Male',
        occupation: 'Employee',
        employmentDetails: { companyName: 'Zoho Corp', yearsOfExperience: 1 },
      });
    expect(dupReg.status).toBe(409);

    // Sign in with registered standard email
    const loginRes = await request(app).post('/api/auth/login').send({
      email: ' KAVIN.KUMAR+PG@GMAIL.COM ',
      password: 'Password@123',
      role: 'user',
    });
    expect(loginRes.status).toBe(200);
    expect(loginRes.body.token).toBeTruthy();
  });

  test('Tamil Nadu 38-district coverage, PIN/city search, reverse geocoding, and multi-district geospatial discovery', async () => {
    const distRes = await request(app).get('/api/locations/districts');
    expect(distRes.status).toBe(200);
    expect(distRes.body.count).toBe(38);
    expect(distRes.body.districts).toContain('Coimbatore');
    expect(distRes.body.districts).toContain('Kanniyakumari');

    const pinRes = await request(app).get('/api/locations/search?q=636016');
    expect(pinRes.status).toBe(200);
    expect(pinRes.body.locations.some((l) => l.name === 'Fairlands' && l.district === 'Salem')).toBe(true);

    const revRes = await request(app).get('/api/locations/reverse?lat=11.6643&lng=78.1460');
    expect(revRes.status).toBe(200);
    expect(revRes.body.location.district).toBe('Salem');

    // Owner creates properties in Salem and Coimbatore
    const salemPgRes = await request(app)
      .post('/api/pgs')
      .set('Authorization', `Bearer ${ownerToken}`)
      .send({
        pgName: 'Fairlands Residency Salem',
        contactNumber: '9876500333',
        line1: '18, Fairlands Main Road',
        locality: 'Fairlands',
        city: 'Salem',
        district: 'Salem',
        pincode: '636016',
        latitude: 11.6761,
        longitude: 78.1465,
        minRent: 6000,
        maxRent: 9500,
        genderCategory: 'Boys',
        sharingTypes: ['Double', 'Triple'],
        roomTypes: ['AC', 'Non-AC'],
        foodAvailable: true,
      });
    expect(salemPgRes.status).toBe(201);
    expect(salemPgRes.body.pg.address.district).toBe('Salem');
    expect(salemPgRes.body.pg.listingSource).toBe('owner');

    const cbePgRes = await request(app)
      .post('/api/pgs')
      .set('Authorization', `Bearer ${ownerToken}`)
      .send({
        pgName: 'Peelamedu Scholars PG',
        contactNumber: '9876500444',
        line1: '5, Avinashi Road, Peelamedu',
        locality: 'Peelamedu',
        city: 'Coimbatore',
        district: 'Coimbatore',
        pincode: '641004',
        latitude: 11.0285,
        longitude: 77.0028,
        minRent: 7000,
        maxRent: 11000,
        genderCategory: 'Girls',
        sharingTypes: ['Single', 'Double'],
        roomTypes: ['AC'],
        foodAvailable: true,
      });
    expect(cbePgRes.status).toBe(201);

    // Search near Salem within 20km: must return ONLY Salem PG, never Chennai or Coimbatore
    const nearSalem = await request(app).get('/api/pgs/nearby?lat=11.6643&lng=78.1460&radiusKm=20&includeExternal=false');
    expect(nearSalem.status).toBe(200);
    expect(nearSalem.body.count).toBe(1);
    expect(nearSalem.body.pgs[0].pgName).toBe('Fairlands Residency Salem');
    expect(nearSalem.body.pgs[0].distanceKm).toBeLessThan(5);

    // Search near Madurai within 100km: must return 0 PGs and empty message (never Chennai)
    const nearMadurai = await request(app).get('/api/pgs/nearby?lat=9.9252&lng=78.1198&radiusKm=100&includeExternal=false');
    expect(nearMadurai.status).toBe(200);
    expect(nearMadurai.body.count).toBe(0);
    expect(nearMadurai.body.emptyMessage).toBe('No PGs available near your location');
  });

  test('External places deduplication preserves unique public listings and removes registered duplicates', () => {
    const registered = [
      {
        pgName: 'Fairlands Residency Salem',
        location: { coordinates: [78.1465, 11.6761] },
      },
    ];
    const external = [
      {
        id: 'ext_osm_node_1',
        pgName: 'Fairlands Residency',
        location: { coordinates: [78.1466, 11.6762] },
      },
      {
        id: 'ext_osm_node_2',
        pgName: 'Sri Murugan Ladies Hostel',
        location: { coordinates: [78.1510, 11.6680] },
      },
      {
        id: 'ext_osm_way_2',
        pgName: 'Sri Murugan Ladies Hostel',
        location: { coordinates: [78.1511, 11.6681] },
      },
    ];
    const deduped = deduplicateWithRegistered(registered, external);
    expect(deduped.length).toBe(1);
    expect(deduped[0].id).toBe('ext_osm_node_2');
  });

  test('Google OAuth endpoints are removed while email/password auth and roles remain intact', async () => {
    const googleAuthRes = await request(app).post('/api/auth/google').send({
      idToken: 'removed.google.token.payload',
      role: 'user',
    });
    expect(googleAuthRes.status).toBe(404);

    const googleLinkRes = await request(app)
      .post('/api/auth/google/link')
      .set('Authorization', `Bearer ${userToken}`)
      .send({ idToken: 'removed.google.token.payload' });
    expect(googleLinkRes.status).toBe(404);
  });

  test('Upload hardening, query resilience, and production security controls work properly', async () => {
    const spoofedPng = await request(app)
      .post('/api/uploads/images')
      .attach('images', Buffer.from('<html>not a png</html>'), {
        filename: 'fake.png',
        contentType: 'image/png',
      });
    expect(spoofedPng.status).toBe(400);

    const badPagination = await request(app).get('/api/pgs?page=abc&limit=xyz&q[]=bad');
    expect(badPagination.status).toBe(200);
    expect(badPagination.body.success).toBe(true);

    const badCoords = await request(app).get('/api/pgs?lat=999&lng=999');
    expect(badCoords.status).toBe(400);

    expect(() =>
      validateProductionConfig({
        jwtSecret: 'short',
        mongodbUri: 'mongodb+srv://user:pass@cluster0.mongodb.net/pg_finder',
      })
    ).toThrow(/32 characters/i);
  });

  test('PG Owner room availability status toggle and property deletion enforce ownership and clean up favourites', async () => {
    // Another owner must NOT be able to pause or delete createdPgId
    const secondOwnerReg = await request(app)
      .post('/api/auth/register/owner')
      .send({
        ownerName: 'Other Owner',
        pgName: 'Other Owner Stay',
        contactNumber: '9876500888',
        email: 'other.owner@gmail.com',
        password: 'Password@123',
        pgAddress: '10, Anna Nagar, Chennai 600040',
        locality: 'Anna Nagar',
        city: 'Chennai',
        district: 'Chennai',
        pincode: '600040',
        latitude: 13.085,
        longitude: 80.2101,
        minRent: 6000,
        maxRent: 9000,
        genderCategory: 'Boys',
        sharingTypes: ['Double'],
        roomTypes: ['Non-AC'],
        foodAvailable: false,
      });
    expect(secondOwnerReg.status).toBe(201);
    const otherOwnerToken = secondOwnerReg.body.token;

    const forbiddenDelete = await request(app)
      .delete(`/api/pgs/${createdPgId}`)
      .set('Authorization', `Bearer ${otherOwnerToken}`);
    expect(forbiddenDelete.status).toBe(403);

    // Owner marks property as paused (Full / no rooms available)
    const pauseRes = await request(app)
      .patch(`/api/pgs/${createdPgId}`)
      .set('Authorization', `Bearer ${ownerToken}`)
      .send({ status: 'paused' });
    expect(pauseRes.status).toBe(200);
    expect(pauseRes.body.pg.status).toBe('paused');

    // Public listing query must hide paused property while owner can still inspect it
    const publicHidden = await request(app).get(`/api/pgs/${createdPgId}`);
    expect(publicHidden.status).toBe(404);

    const ownerVisible = await request(app)
      .get(`/api/pgs/${createdPgId}`)
      .set('Authorization', `Bearer ${ownerToken}`);
    expect(ownerVisible.status).toBe(200);

    // Re-publish then favourite the property as a normal user, then verify cascade deletion
    const invalidCapacityRes = await request(app)
      .patch(`/api/pgs/${createdPgId}`)
      .set('Authorization', `Bearer ${ownerToken}`)
      .send({ totalRooms: 5, availableRooms: 8 });
    expect(invalidCapacityRes.status).toBe(400);

    const republishRes = await request(app)
      .patch(`/api/pgs/${createdPgId}`)
      .set('Authorization', `Bearer ${ownerToken}`)
      .send({
        status: 'published',
        securityDeposit: 12000,
        totalRooms: 20,
        availableRooms: 6,
        houseRules: 'Gate closes at 10:30 PM',
      });
    expect(republishRes.status).toBe(200);
    expect(republishRes.body.pg.status).toBe('published');
    expect(republishRes.body.pg.securityDeposit).toBe(12000);
    expect(republishRes.body.pg.totalRooms).toBe(20);
    expect(republishRes.body.pg.availableRooms).toBe(6);
    expect(republishRes.body.pg.houseRules).toBe('Gate closes at 10:30 PM');

    const favAdd = await request(app)
      .post(`/api/favourites/${createdPgId}`)
      .set('Authorization', `Bearer ${userToken}`);
    expect([200, 201]).toContain(favAdd.status);

    // Delete by rightful owner
    const delRes = await request(app)
      .delete(`/api/pgs/${createdPgId}`)
      .set('Authorization', `Bearer ${ownerToken}`);
    expect(delRes.status).toBe(200);
    expect(delRes.body.success).toBe(true);
    expect(delRes.body.deletedId).toBe(createdPgId);

    // Subsequent fetch returns 404 and user's favourites no longer include deleted PG
    const afterDeleteGet = await request(app)
      .get(`/api/pgs/${createdPgId}`)
      .set('Authorization', `Bearer ${ownerToken}`);
    expect(afterDeleteGet.status).toBe(404);

    const favsAfterDelete = await request(app)
      .get('/api/favourites')
      .set('Authorization', `Bearer ${userToken}`);
    expect(favsAfterDelete.status).toBe(200);
    expect(favsAfterDelete.body.favourites.some((p) => p.id === createdPgId)).toBe(false);
  });

  test('Production blocks ephemeral disk uploads without Cloudinary and account deletion cascades data', async () => {
    const prevIsProd = env.isProd;
    env.isProd = true;
    try {
      const png1x1 = Buffer.from(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        'base64'
      );
      const blockedUpload = await request(app)
        .post('/api/uploads/images')
        .set('Authorization', `Bearer ${ownerToken}`)
        .attach('images', png1x1, {
          filename: 'room.png',
          contentType: 'image/png',
        });
      expect(blockedUpload.status).toBe(503);
      expect(blockedUpload.body.code).toBe('CLOUD_STORAGE_UNCONFIGURED');
    } finally {
      env.isProd = prevIsProd;
    }

    // Create disposable owner + PG + user favouriting it, then test account deletion cascade
    const dispOwner = await request(app)
      .post('/api/auth/register/owner')
      .send({
        ownerName: 'Disposable Owner',
        pgName: 'Disposable Stay PG',
        contactNumber: '9876500777',
        email: 'disp.owner@gmail.com',
        password: 'Password@123',
        pgAddress: '5, Race Course, Coimbatore 641018',
        locality: 'Race Course',
        city: 'Coimbatore',
        district: 'Coimbatore',
        pincode: '641018',
        latitude: 11.001,
        longitude: 76.968,
        minRent: 7000,
        maxRent: 10000,
        genderCategory: 'Boys',
        sharingTypes: ['Single'],
        roomTypes: ['AC'],
        foodAvailable: true,
      });
    expect(dispOwner.status).toBe(201);
    const dispOwnerToken = dispOwner.body.token;
    const dispPgId = dispOwner.body.pg.id;

    const dispUser = await request(app)
      .post('/api/auth/register/user')
      .send({
        name: 'Disposable User',
        dateOfBirth: '2001-09-10',
        email: 'disp.user@gmail.com',
        password: 'Password@123',
        address: 'Coimbatore, TN',
        phone: '9876543999',
        gender: 'Male',
        occupation: 'Employee',
        employmentDetails: { companyName: 'TestCo', yearsOfExperience: 2 },
      });
    expect(dispUser.status).toBe(201);
    const dispUserToken = dispUser.body.token;

    await request(app)
      .post(`/api/favourites/${dispPgId}`)
      .set('Authorization', `Bearer ${dispUserToken}`);

    // Delete user account -> decrements favouriteCount and blocks token reuse
    const delUserRes = await request(app)
      .delete('/api/auth/account')
      .set('Authorization', `Bearer ${dispUserToken}`);
    expect(delUserRes.status).toBe(200);

    const userAfterDel = await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${dispUserToken}`);
    expect(userAfterDel.status).toBe(401);

    // Delete owner account -> removes owned PG too
    const delOwnerRes = await request(app)
      .delete('/api/owners/profile')
      .set('Authorization', `Bearer ${dispOwnerToken}`);
    expect(delOwnerRes.status).toBe(200);

    const pgAfterOwnerDel = await request(app).get(`/api/pgs/${dispPgId}`);
    expect(pgAfterOwnerDel.status).toBe(404);
  });

  test('Forgot password, anti-enumeration, attempt lockout, token revocation, and legacy passwordless recovery work securely', async () => {
    // 1. Without SMTP configured, /forgot-password safely returns 503 instead of simulating success
    const unconfRes = await request(app)
      .post('/api/auth/forgot-password')
      .send({ email: 'priya.student@example.com' });
    expect(unconfRes.status).toBe(503);
    expect(unconfRes.body.code).toBe('RECOVERY_EMAIL_UNCONFIGURED');

    const sentEmails = [];
    setEmailTransportForTest(async (msg) => {
      sentEmails.push(msg);
    });

    try {
      // 2. Anti-enumeration: unknown email returns generic 200 and sends zero emails
      const unknownRes = await request(app)
        .post('/api/auth/forgot-password')
        .send({ email: 'nobody.unknown@example.com' });
      expect(unknownRes.status).toBe(200);
      expect(sentEmails.length).toBe(0);

      // 3. Existing user recovery + resend cooldown + 5-attempt lockout + revocation
      const preResetMe = await request(app)
        .get('/api/auth/me')
        .set('Authorization', `Bearer ${userToken}`);
      expect(preResetMe.status).toBe(200);

      const reqCodeRes = await request(app)
        .post('/api/auth/forgot-password')
        .send({ email: 'priya.student@example.com' });
      expect(reqCodeRes.status).toBe(200);
      expect(reqCodeRes.body.message).toBe(unknownRes.body.message);
      expect(sentEmails.length).toBe(1);
      const firstOtp = sentEmails[0].otp;
      expect(firstOtp).toMatch(/^\d{6}$/);

      // Rapid resend within cooldown does not spam email
      const cooldownRes = await request(app)
        .post('/api/auth/forgot-password')
        .send({ email: 'priya.student@example.com' });
      expect(cooldownRes.status).toBe(200);
      expect(sentEmails.length).toBe(1);

      // Brute-force lockout after 5 wrong attempts
      const wrongOtp = firstOtp === '111111' ? '222222' : '111111';
      for (let i = 0; i < 5; i += 1) {
        const badVerify = await request(app)
          .post('/api/auth/verify-recovery-code')
          .send({ email: 'priya.student@example.com', code: wrongOtp });
        expect(badVerify.status).toBe(400);
      }

      // Even the previously valid OTP is now invalidated after 5 failed attempts
      const lockedOut = await request(app)
        .post('/api/auth/verify-recovery-code')
        .send({ email: 'priya.student@example.com', code: firstOtp });
      expect(lockedOut.status).toBe(400);

      // Clear cooldown timestamp for test and request fresh code
      await User.updateOne(
        { email: 'priya.student@example.com' },
        { $set: { 'passwordRecovery.lastRequestedAt': new Date(Date.now() - 120000) } }
      );
      await request(app)
        .post('/api/auth/forgot-password')
        .send({ email: 'priya.student@example.com' });
      expect(sentEmails.length).toBe(2);
      const freshOtp = sentEmails[1].otp;
      expect(freshOtp).toMatch(/^\d{6}$/);

      const verifyOk = await request(app)
        .post('/api/auth/verify-recovery-code')
        .send({ email: 'priya.student@example.com', code: freshOtp });
      expect(verifyOk.status).toBe(200);

      const resetRes = await request(app).post('/api/auth/reset-password').send({
        email: 'priya.student@example.com',
        code: freshOtp,
        newPassword: 'NewStrongPassword@2026',
      });
      expect(resetRes.status).toBe(200);

      // Single-use prevention: cannot reuse the same OTP
      const reuseRes = await request(app).post('/api/auth/reset-password').send({
        email: 'priya.student@example.com',
        code: freshOtp,
        newPassword: 'AnotherPassword@2026',
      });
      expect(reuseRes.status).toBe(400);

      // Existing JWT before password reset is immediately revoked (401)
      const revokedMe = await request(app)
        .get('/api/auth/me')
        .set('Authorization', `Bearer ${userToken}`);
      expect(revokedMe.status).toBe(401);

      // Login succeeds with the new password and updates userToken
      const reloginRes = await request(app).post('/api/auth/login').send({
        email: 'priya.student@example.com',
        password: 'NewStrongPassword@2026',
        role: 'user',
      });
      expect(reloginRes.status).toBe(200);
      userToken = reloginRes.body.token;

      // 4. Legacy passwordless PG Owner account recovery preserves ID, role, and owned PG listing
      const legacyInsert = await User.collection.insertOne({
        role: 'owner',
        name: 'Legacy Cloud Owner',
        email: 'legacy.owner@gmail.com',
        phone: '9876543000',
        address: 'Trichy, Tamil Nadu',
        profileCompleted: true,
        isDemo: false,
        tokenVersion: 0,
        createdAt: new Date(),
        updatedAt: new Date(),
      });
      const legacyOwnerId = legacyInsert.insertedId;
      const legacyPg = await PgListing.create({
        ownerId: legacyOwnerId,
        pgName: 'Legacy Trichy Stay',
        businessContact: { phone: '9876543000', email: 'legacy.owner@gmail.com' },
        address: {
          line1: '20, Thillai Nagar',
          locality: 'Thillai Nagar',
          city: 'Tiruchirappalli',
          district: 'Tiruchirappalli',
          state: 'Tamil Nadu',
          pincode: '620018',
          fullAddress: '20, Thillai Nagar, Tiruchirappalli 620018',
        },
        location: { type: 'Point', coordinates: [78.6856, 10.8245] },
        minRent: 6000,
        maxRent: 9500,
        genderCategory: 'Boys',
        sharingTypes: ['Single', 'Double'],
        roomTypes: ['AC'],
        status: 'published',
      });

      const legacyLoginBefore = await request(app).post('/api/auth/login').send({
        email: 'legacy.owner@gmail.com',
        password: 'AnyPassword@123',
        role: 'owner',
      });
      expect(legacyLoginBefore.status).toBe(401);
      expect(legacyLoginBefore.body.code).toBe('PASSWORD_SETUP_REQUIRED');

      await request(app)
        .post('/api/auth/forgot-password')
        .send({ email: 'legacy.owner@gmail.com' });
      const legacyMail = sentEmails.find((m) => m.to === 'legacy.owner@gmail.com');
      expect(legacyMail).toBeTruthy();
      expect(legacyMail.isLegacySetup).toBe(true);

      const legacyResetRes = await request(app).post('/api/auth/reset-password').send({
        email: 'legacy.owner@gmail.com',
        code: legacyMail.otp,
        newPassword: 'LegacyRecovered@2026',
      });
      expect(legacyResetRes.status).toBe(200);
      expect(legacyResetRes.body.accountRecovered).toBe(true);

      const legacyLoginAfter = await request(app).post('/api/auth/login').send({
        email: 'legacy.owner@gmail.com',
        password: 'LegacyRecovered@2026',
        role: 'owner',
      });
      expect(legacyLoginAfter.status).toBe(200);
      expect(legacyLoginAfter.body.user.id).toBe(legacyOwnerId.toString());
      expect(legacyLoginAfter.body.user.role).toBe('owner');
      expect(legacyLoginAfter.body.requiresOwnerSetup).toBe(false);

      const ownerPgsRes = await request(app)
        .get('/api/owners/pgs')
        .set('Authorization', `Bearer ${legacyLoginAfter.body.token}`);
      expect(ownerPgsRes.status).toBe(200);
      expect(ownerPgsRes.body.pgs.some((p) => p.id === legacyPg.id)).toBe(true);
    } finally {
      resetEmailTransportForTest();
    }
  });

  test('Uploaded image deletion enforces owner isolation and minor privacy safeguard blocks enquiry phone exposure', async () => {
    const png1x1 = Buffer.from(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      'base64'
    );
    const upRes = await request(app)
      .post('/api/uploads/images')
      .set('Authorization', `Bearer ${secondOwnerToken}`)
      .attach('images', png1x1, { filename: 'owner-room.png', contentType: 'image/png' });
    expect(upRes.status).toBe(201);
    const uploadedPhoto = upRes.body.photos[0];
    expect(uploadedPhoto.publicId).toMatch(/^local\//);
    expect(uploadedPhoto.thumbnailUrl).toBeTruthy();

    // User role cannot delete uploaded images
    const userDelImg = await request(app)
      .delete('/api/uploads/images')
      .set('Authorization', `Bearer ${userToken}`)
      .send({ publicId: uploadedPhoto.publicId });
    expect(userDelImg.status).toBe(403);

    // Owner deletes their uploaded image cleanly
    const ownerDelImg = await request(app)
      .delete('/api/uploads/images')
      .set('Authorization', `Bearer ${secondOwnerToken}`)
      .send({ publicId: uploadedPhoto.publicId });
    expect(ownerDelImg.status).toBe(200);
    expect(ownerDelImg.body.deleted).toBe(true);

    // Youth safety safeguard: under-13 rejected; 15-year-old cannot expose contact on enquiry
    const under13Res = await request(app).post('/api/auth/register/user').send({
      name: 'Too Young',
      dateOfBirth: new Date(new Date().getFullYear() - 10, 1, 1).toISOString(),
      email: 'tooyoung@example.com',
      password: 'Password@123',
      address: 'Chennai, TN',
      phone: '9876543111',
      gender: 'Other',
      occupation: 'Studying',
      educationDetails: { institution: 'School', course: 'Grade 5', yearOfStudy: '5' },
    });
    expect(under13Res.status).toBe(400);

    const teenRes = await request(app).post('/api/auth/register/user').send({
      name: 'Teen Student',
      dateOfBirth: new Date(new Date().getFullYear() - 15, 4, 10).toISOString(),
      email: 'teen.student@example.com',
      password: 'Password@123',
      address: 'Adyar, Chennai',
      phone: '9876543222',
      gender: 'Female',
      occupation: 'Studying',
      educationDetails: { institution: 'Govt High School', course: '10th', yearOfStudy: '10' },
    });
    expect(teenRes.status).toBe(201);
    const teenPatch = await request(app)
      .patch('/api/users/profile')
      .set('Authorization', `Bearer ${teenRes.body.token}`)
      .send({ privacySettings: { showContactOnEnquiry: true } });
    expect(teenPatch.status).toBe(200);
    expect(teenPatch.body.profile.privacySettings.showContactOnEnquiry).toBe(false);
  });

  test('listPgs pagination stays bounded by limit and SmartMatch formats missing locality cleanly', async () => {
    const page1Res = await request(app).get('/api/pgs?page=1&limit=2&includeExternal=false');
    expect(page1Res.status).toBe(200);
    expect(page1Res.body.pgs.length).toBeLessThanOrEqual(2);
    expect(page1Res.body.pagination.limit).toBe(2);
    if (page1Res.body.pagination.total > 2) {
      expect(page1Res.body.pagination.hasMore).toBe(true);
      const page2Res = await request(app).get('/api/pgs?page=2&limit=2&includeExternal=false');
      expect(page2Res.status).toBe(200);
      expect(page2Res.body.pgs.length).toBeLessThanOrEqual(2);
    }

    const matchNoLocality = calculateSmartMatch(
      {
        minRent: 7000,
        maxRent: 9000,
        address: { locality: '', city: '', district: 'Madurai' },
        roomTypes: ['AC'],
        foodAvailable: true,
        sharingTypes: ['Single'],
        amenityTags: ['Wi-Fi'],
      },
      { preferredLocation: 'Chennai' }
    );
    expect(matchNoLocality.breakdown.location.explanation).not.toContain('In ,');
    expect(matchNoLocality.breakdown.location.explanation).toContain('Madurai');
  });
});
