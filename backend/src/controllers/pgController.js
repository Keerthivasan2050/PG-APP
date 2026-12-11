const fs = require('fs');
const path = require('path');
const env = require('../config/env');
const PgListing = require('../models/PgListing');
const User = require('../models/User');
const Favourite = require('../models/Favourite');
const PgReport = require('../models/PgReport');
const { cloudinary, isCloudinaryConfigured } = require('../config/cloudinary');
const { uploadDir } = require('../middleware/upload');
const { AppError } = require('../utils/errors');
const { calculateSmartMatch, haversineKm } = require('../services/smartMatchService');
const { notifyUsersOfNewPg } = require('../services/notificationService');
const {
  normalizeRoomTypes,
  normalizeAmenities,
  normalizePhotosInput,
} = require('./authController');
const {
  fetchExternalNearbyPgs,
  getExternalProviderStatus,
  deduplicateWithRegistered,
} = require('../services/externalPlacesService');
const {
  findNearestTamilNaduLocation,
  normalizeDistrictName,
} = require('../data/tamilNaduLocations');

function escapeRegex(value) {
  return String(value).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function isPlainObject(value) {
  return Boolean(value && typeof value === 'object' && !Array.isArray(value));
}

function isValidCoordPair(lat, lng) {
  return (
    typeof lat === 'number' &&
    typeof lng === 'number' &&
    Number.isFinite(lat) &&
    Number.isFinite(lng) &&
    lat >= -90 &&
    lat <= 90 &&
    lng >= -180 &&
    lng <= 180
  );
}

function hasUserPreferences(user) {
  if (!user || user.role !== 'user' || !user.preferences) return false;
  const p = user.preferences;
  return Boolean(
    p.preferredLocation ||
      (p.preferredSharing && p.preferredSharing.length > 0) ||
      (p.preferredAmenities && p.preferredAmenities.length > 0) ||
      p.preferredRoomType !== 'Any' ||
      p.preferredFood !== null
  );
}

async function enrichListings(listings, user, coords) {
  let favSet = new Set();
  if (user && user.role === 'user' && listings.length > 0) {
    const ids = listings.map((l) => l._id || l.id);
    const favs = await Favourite.find({
      userId: user._id,
      pgId: { $in: ids },
    }).select('pgId');
    favSet = new Set(favs.map((f) => f.pgId.toString()));
  }

  const attachMatch = hasUserPreferences(user);

  return listings.map((raw) => {
    const item = typeof raw.toJSON === 'function' ? raw.toJSON() : { ...raw, id: raw._id?.toString() || raw.id };
    delete item._id;
    delete item.__v;
    item.isFavourited = favSet.has(item.id);

    if (
      coords &&
      typeof coords.lat === 'number' &&
      typeof coords.lng === 'number' &&
      Array.isArray(item.location?.coordinates) &&
      item.location.coordinates.length === 2
    ) {
      const [pgLng, pgLat] = item.location.coordinates;
      item.distanceKm =
        typeof raw.distanceMeters === 'number'
          ? Number((raw.distanceMeters / 1000).toFixed(2))
          : Number(haversineKm(coords.lat, coords.lng, pgLat, pgLng).toFixed(2));
    } else if (typeof raw.distanceMeters === 'number') {
      item.distanceKm = Number((raw.distanceMeters / 1000).toFixed(2));
    }

    if (attachMatch) {
      item.smartMatch = calculateSmartMatch(item, user.preferences);
    }

    return item;
  });
}

function buildFilterQuery(query) {
  const filter = { status: 'published' };
  if (env.isProd) {
    filter.isDemo = false;
  }

  if (typeof query.q === 'string' && query.q.trim()) {
    const regex = new RegExp(escapeRegex(query.q.trim().slice(0, 120)), 'i');
    filter.$or = [
      { pgName: regex },
      { 'address.locality': regex },
      { 'address.city': regex },
      { 'address.district': regex },
      { 'address.pincode': regex },
      { 'address.fullAddress': regex },
      { description: regex },
      { amenityTags: regex },
    ];
  }

  if (typeof query.location === 'string' && query.location.trim()) {
    const locRegex = new RegExp(escapeRegex(query.location.trim().slice(0, 120)), 'i');
    filter.$and = filter.$and || [];
    filter.$and.push({
      $or: [
        { 'address.locality': locRegex },
        { 'address.city': locRegex },
        { 'address.district': locRegex },
        { 'address.pincode': locRegex },
        { 'address.fullAddress': locRegex },
      ],
    });
  }

  if (typeof query.district === 'string' && query.district.trim()) {
    const normalized =
      normalizeDistrictName(query.district.trim().slice(0, 80)) ||
      query.district.trim().slice(0, 80);
    const distRegex = new RegExp(escapeRegex(normalized), 'i');
    filter.$and = filter.$and || [];
    filter.$and.push({
      $or: [
        { 'address.district': distRegex },
        { 'address.city': distRegex },
        { 'address.fullAddress': distRegex },
      ],
    });
  }

  if (!env.isProd) {
    if (query.source === 'owner') {
      filter.isDemo = false;
    } else if (query.source === 'demo') {
      filter.isDemo = true;
    }
  }

  if (query.gender && ['Boys', 'Girls', 'Unisex'].includes(query.gender)) {
    filter.genderCategory = query.gender;
  }

  if (query.roomType && ['AC', 'Non-AC'].includes(query.roomType)) {
    filter.roomTypes = query.roomType;
  }

  if (query.foodAvailable === 'true' || query.foodAvailable === true) {
    filter.foodAvailable = true;
  } else if (query.foodAvailable === 'false' || query.foodAvailable === false) {
    filter.foodAvailable = false;
  }

  if (typeof query.sharingType === 'string' && query.sharingType.trim()) {
    const sharingList = query.sharingType
      .slice(0, 120)
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean);
    if (sharingList.length > 0) {
      filter.sharingTypes = { $in: sharingList };
    }
  }

  if (typeof query.amenities === 'string' && query.amenities.trim()) {
    const amenityList = query.amenities
      .slice(0, 200)
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean);
    if (amenityList.length > 0) {
      filter.amenityTags = { $all: amenityList };
    }
  }

  if (query.minRent !== undefined && query.minRent !== '') {
    const minVal = Number(query.minRent);
    if (Number.isFinite(minVal)) {
      filter.maxRent = { $gte: minVal };
    }
  }

  if (query.maxRent !== undefined && query.maxRent !== '') {
    const maxVal = Number(query.maxRent);
    if (Number.isFinite(maxVal)) {
      filter.minRent = { $lte: maxVal };
    }
  }

  return filter;
}

function filterExternalListings(listings, query) {
  const hasRentFilter =
    (query.minRent !== undefined && query.minRent !== '') ||
    (query.maxRent !== undefined && query.maxRent !== '');
  const hasFoodFilter =
    query.foodAvailable === 'true' ||
    query.foodAvailable === true ||
    query.foodAvailable === 'false' ||
    query.foodAvailable === false;
  const hasRoomTypeFilter = Boolean(typeof query.roomType === 'string' && query.roomType.trim());
  const hasSharingFilter = Boolean(typeof query.sharingType === 'string' && query.sharingType.trim());

  // External OSM data never fabricates prices, meal plans, AC rooms, or sharing types
  if (hasRentFilter || hasFoodFilter || hasRoomTypeFilter || hasSharingFilter) {
    return [];
  }

  return listings.filter((item) => {
    if (query.gender && ['Boys', 'Girls', 'Unisex'].includes(query.gender)) {
      if (item.genderCategory !== query.gender) return false;
    }
    if (typeof query.amenities === 'string' && query.amenities.trim()) {
      const reqAmenities = query.amenities
        .slice(0, 200)
        .split(',')
        .map((s) => s.trim().toLowerCase())
        .filter(Boolean);
      const itemTags = (item.amenityTags || []).map((t) => t.toLowerCase());
      if (!reqAmenities.every((a) => itemTags.includes(a))) return false;
    }
    if (typeof query.q === 'string' && query.q.trim()) {
      const qLower = query.q.trim().slice(0, 120).toLowerCase();
      const hay = [
        item.pgName,
        item.address?.locality,
        item.address?.city,
        item.address?.district,
        item.address?.pincode,
        item.address?.fullAddress,
        ...(item.amenityTags || []),
      ]
        .join(' ')
        .toLowerCase();
      if (!hay.includes(qLower)) return false;
    }
    if (typeof query.location === 'string' && query.location.trim()) {
      const locLower = query.location.trim().slice(0, 120).toLowerCase();
      const hay = [
        item.address?.locality,
        item.address?.city,
        item.address?.district,
        item.address?.pincode,
        item.address?.fullAddress,
      ]
        .join(' ')
        .toLowerCase();
      if (!hay.includes(locLower)) return false;
    }
    if (typeof query.district === 'string' && query.district.trim()) {
      const distNorm = (
        normalizeDistrictName(query.district.trim().slice(0, 80)) ||
        query.district.trim().slice(0, 80)
      ).toLowerCase();
      const hay = [
        item.address?.district,
        item.address?.city,
        item.address?.fullAddress,
      ]
        .join(' ')
        .toLowerCase();
      if (!hay.includes(distNorm)) return false;
    }
    return true;
  });
}

async function listPgs(req, res, next) {
  try {
    const parsedPage = parseInt(req.query.page || '1', 10);
    const parsedLimit = parseInt(req.query.limit || '15', 10);
    const page = Math.max(1, Number.isFinite(parsedPage) ? parsedPage : 1);
    const limit = Math.min(50, Math.max(1, Number.isFinite(parsedLimit) ? parsedLimit : 15));
    const skip = (page - 1) * limit;

    const filter = buildFilterQuery(req.query);

    const hasLatParam = req.query.lat !== undefined && req.query.lat !== '';
    const hasLngParam = req.query.lng !== undefined && req.query.lng !== '';
    const lat = hasLatParam ? Number(req.query.lat) : null;
    const lng = hasLngParam ? Number(req.query.lng) : null;

    if (hasLatParam !== hasLngParam) {
      return next(new AppError('Both lat and lng query parameters must be provided together', 400));
    }
    if (hasLatParam && !isValidCoordPair(lat, lng)) {
      return next(new AppError('Valid latitude and longitude coordinates are required', 400));
    }

    const hasRadiusParam = req.query.radiusKm !== undefined && req.query.radiusKm !== '';
    const radiusKm = hasRadiusParam ? Number(req.query.radiusKm) : null;
    if (hasRadiusParam && (!Number.isFinite(radiusKm) || radiusKm < 0.5 || radiusKm > 100)) {
      return next(new AppError('radiusKm must be between 0.5 and 100', 400));
    }

    const hasCoords = hasLatParam && hasLngParam && isValidCoordPair(lat, lng);
    const isDistanceSort = hasCoords && req.query.sort === 'distance';

    if (hasCoords && radiusKm && !isDistanceSort) {
      filter.location = {
        $geoWithin: {
          $centerSphere: [[lng, lat], radiusKm / 6378.1],
        },
      };
    }

    let sortObj = { createdAt: -1 };
    if (req.query.sort === 'rent_asc') sortObj = { minRent: 1, createdAt: -1 };
    else if (req.query.sort === 'rent_desc') sortObj = { minRent: -1, createdAt: -1 };
    else if (req.query.sort === 'popular') sortObj = { favouriteCount: -1, createdAt: -1 };

    let total = 0;
    let rawDocs = [];

    if (isDistanceSort) {
      const geoStage = {
        $geoNear: {
          near: { type: 'Point', coordinates: [lng, lat] },
          distanceField: 'distanceMeters',
          spherical: true,
          query: filter,
          ...(radiusKm ? { maxDistance: radiusKm * 1000 } : {}),
        },
      };
      const [items, countRes] = await Promise.all([
        PgListing.aggregate([geoStage, { $skip: skip }, { $limit: limit }]),
        PgListing.aggregate([geoStage, { $count: 'total' }]),
      ]);
      rawDocs = items;
      total = countRes[0]?.total || 0;
    } else {
      const [items, count] = await Promise.all([
        PgListing.find(filter).sort(sortObj).skip(skip).limit(limit),
        PgListing.countDocuments(filter),
      ]);
      rawDocs = items;
      total = count;
    }

    let registeredPgs = await enrichListings(
      rawDocs,
      req.user,
      hasCoords ? { lat, lng } : null
    );

    let externalListings = [];
    let externalProvider = getExternalProviderStatus();
    const allowExternal =
      hasCoords &&
      req.query.includeExternal !== 'false' &&
      !['owner', 'demo'].includes(req.query.source);

    let prefetchedDistancePgs = null;
    if (allowExternal) {
      const extRes = await fetchExternalNearbyPgs({
        lat,
        lng,
        radiusKm: radiusKm || 15,
        limit: 15,
        cacheOnly: page > 1,
      });
      externalProvider = extRes.status;
      const filteredExt = filterExternalListings(extRes.listings, req.query);
      if (filteredExt.length > 0) {
        let dedupBase = registeredPgs;
        if (isDistanceSort && total > registeredPgs.length && total <= 200) {
          const fullGeoDocs = await PgListing.aggregate([
            {
              $geoNear: {
                near: { type: 'Point', coordinates: [lng, lat] },
                distanceField: 'distanceMeters',
                spherical: true,
                query: filter,
                ...(radiusKm ? { maxDistance: radiusKm * 1000 } : {}),
              },
            },
            { $limit: 200 },
          ]);
          prefetchedDistancePgs = await enrichListings(
            fullGeoDocs,
            req.user,
            { lat, lng }
          );
          dedupBase = prefetchedDistancePgs;
        } else if (total > registeredPgs.length && total <= 500) {
          dedupBase = await PgListing.find(filter)
            .select('pgName location')
            .lean();
        }
        externalListings = deduplicateWithRegistered(dedupBase, filteredExt);
      }
    }

    let combined = [];
    if (isDistanceSort && externalListings.length > 0 && total <= 200) {
      const allRegistered = prefetchedDistancePgs || registeredPgs;
      const mergedSorted = [...allRegistered, ...externalListings].sort(
        (a, b) => (a.distanceKm ?? 9999) - (b.distanceKm ?? 9999)
      );
      combined = mergedSorted.slice(skip, skip + limit);
      registeredPgs = combined.filter((item) => item.listingSource !== 'external');
    } else {
      const extStart = Math.max(0, skip - total);
      const extNeed = Math.max(0, limit - registeredPgs.length);
      const pagedExternal = externalListings.slice(extStart, extStart + extNeed);
      combined = [...registeredPgs, ...pagedExternal];
      if (isDistanceSort && pagedExternal.length > 0) {
        combined.sort((a, b) => (a.distanceKm ?? 9999) - (b.distanceKm ?? 9999));
      }
    }

    const returnedExternalCount = combined.filter(
      (item) => item.listingSource === 'external'
    ).length;
    const totalWithExternal = total + externalListings.length;

    return res.status(200).json({
      success: true,
      pgs: combined,
      registeredCount: registeredPgs.length,
      externalCount: returnedExternalCount,
      externalProvider,
      pagination: {
        page,
        limit,
        total: totalWithExternal,
        totalPages: Math.ceil(totalWithExternal / limit) || 1,
        hasMore: skip + combined.length < totalWithExternal,
      },
      emptyMessage: combined.length === 0 ? 'No PGs available near your location' : null,
    });
  } catch (err) {
    return next(err);
  }
}

async function getNearbyPgs(req, res, next) {
  try {
    const lat = Number(req.query.lat);
    const lng = Number(req.query.lng);
    const radiusKm = Number(req.query.radiusKm || 5);
    const parsedLimit = parseInt(req.query.limit || '20', 10);
    const limit = Math.min(50, Math.max(1, Number.isFinite(parsedLimit) ? parsedLimit : 20));

    const matchQuery = buildFilterQuery(req.query);

    const [results, externalRes] = await Promise.all([
      PgListing.aggregate([
        {
          $geoNear: {
            near: { type: 'Point', coordinates: [lng, lat] },
            distanceField: 'distanceMeters',
            maxDistance: radiusKm * 1000,
            spherical: true,
            query: matchQuery,
          },
        },
        { $limit: limit },
      ]),
      req.query.includeExternal === 'false'
        ? Promise.resolve({ listings: [], status: getExternalProviderStatus() })
        : fetchExternalNearbyPgs({ lat, lng, radiusKm, limit: 20 }),
    ]);

    const registeredPgs = await enrichListings(results, req.user, { lat, lng });
    const filteredExternal = filterExternalListings(externalRes.listings, req.query);
    const uniqueExternal = deduplicateWithRegistered(registeredPgs, filteredExternal);
    const combined = [...registeredPgs, ...uniqueExternal].sort(
      (a, b) => (a.distanceKm ?? 9999) - (b.distanceKm ?? 9999)
    );

    return res.status(200).json({
      success: true,
      radiusKm,
      center: { lat, lng },
      count: combined.length,
      registeredCount: registeredPgs.length,
      externalCount: uniqueExternal.length,
      externalProvider: externalRes.status,
      pgs: combined,
      emptyMessage:
        combined.length === 0 ? 'No PGs available near your location' : null,
    });
  } catch (err) {
    return next(err);
  }
}

async function getPgById(req, res, next) {
  try {
    const pg = await PgListing.findById(req.params.id);
    if (!pg || (env.isProd && pg.isDemo)) {
      return next(new AppError('PG listing not found', 404));
    }

    const isOwner =
      req.user &&
      req.user.role === 'owner' &&
      pg.ownerId.toString() === req.user._id.toString();

    if (pg.status !== 'published' && !isOwner) {
      return next(new AppError('PG listing is not currently available', 404));
    }

    const lat = req.query.lat !== undefined && req.query.lat !== '' ? Number(req.query.lat) : null;
    const lng = req.query.lng !== undefined && req.query.lng !== '' ? Number(req.query.lng) : null;
    const coords = isValidCoordPair(lat, lng) ? { lat, lng } : null;

    const [enriched] = await enrichListings([pg], req.user, coords);

    return res.status(200).json({
      success: true,
      pg: enriched,
    });
  } catch (err) {
    return next(err);
  }
}

async function createPg(req, res, next) {
  try {
    const {
      pgName,
      description,
      businessContact,
      contactNumber,
      address,
      pgAddress,
      line1,
      streetAddress,
      locality,
      city,
      district,
      state,
      pincode,
      latitude,
      longitude,
      minRent,
      maxRent,
      securityDeposit,
      totalRooms,
      availableRooms,
      houseRules,
      genderCategory,
      sharingTypes,
      roomType,
      roomTypes,
      foodAvailable,
      foodDetails,
      amenities,
      photos,
      status,
    } = req.body;

    if (!pgName || minRent === undefined || maxRent === undefined || !genderCategory) {
      return next(
        new AppError(
          'pgName, minRent, maxRent, and genderCategory are required',
          400
        )
      );
    }

    const rawCoords =
      Array.isArray(req.body.location?.coordinates)
        ? [Number(req.body.location.coordinates[0]), Number(req.body.location.coordinates[1])]
        : longitude !== undefined && latitude !== undefined
        ? [Number(longitude), Number(latitude)]
        : null;

    if (!rawCoords || !isValidCoordPair(rawCoords[1], rawCoords[0])) {
      return next(new AppError('Valid map coordinates (latitude, longitude) are required', 400));
    }

    const [coordLng, coordLat] = rawCoords;
    const nearestTn = findNearestTamilNaduLocation(coordLat, coordLng, 60);

    const addressObj = isPlainObject(address) ? address : {};
    const contactObj = isPlainObject(businessContact) ? businessContact : {};

    const resolvedLine1 = String(line1 || streetAddress || addressObj.line1 || '').trim();
    const resolvedLocality = String(locality || addressObj.locality || nearestTn?.name || '').trim();
    const resolvedCity = String(city || addressObj.city || nearestTn?.city || resolvedLocality).trim();
    const resolvedDistrict =
      normalizeDistrictName(district || addressObj.district) ||
      String(district || addressObj.district || nearestTn?.district || '').trim();
    const resolvedState = String(state || addressObj.state || 'Tamil Nadu').trim();
    const resolvedPincode = String(pincode || addressObj.pincode || '').trim();
    const resolvedFullAddress =
      (typeof addressObj.fullAddress === 'string' && addressObj.fullAddress.trim()) ||
      (typeof pgAddress === 'string' && pgAddress.trim()) ||
      (typeof address === 'string' && address.trim()) ||
      [resolvedLine1, resolvedLocality, resolvedCity, resolvedDistrict, resolvedState, resolvedPincode]
        .filter(Boolean)
        .join(', ');

    if (!resolvedLocality || !resolvedFullAddress) {
      return next(new AppError('Locality and address are required', 400));
    }

    const resolvedAddress = {
      line1: resolvedLine1,
      locality: resolvedLocality,
      city: resolvedCity,
      district: resolvedDistrict,
      state: resolvedState,
      pincode: resolvedPincode,
      fullAddress: resolvedFullAddress,
    };

    const parsedTotalRooms =
      totalRooms !== undefined && totalRooms !== null && totalRooms !== ''
        ? Number(totalRooms)
        : null;
    const parsedAvailableRooms =
      availableRooms !== undefined && availableRooms !== null && availableRooms !== ''
        ? Number(availableRooms)
        : null;
    if (
      parsedTotalRooms !== null &&
      parsedAvailableRooms !== null &&
      parsedAvailableRooms > parsedTotalRooms
    ) {
      return next(new AppError('Available rooms cannot exceed total rooms', 400));
    }

    const pg = await PgListing.create({
      ownerId: req.user._id,
      pgName,
      description: typeof description === 'string' ? description : '',
      businessContact: {
        phone: contactObj.phone || contactNumber || req.user.phone,
        email: contactObj.email || req.user.email,
        enquiryHours: contactObj.enquiryHours || '9:00 AM – 8:00 PM',
      },
      address: resolvedAddress,
      location: {
        type: 'Point',
        coordinates: [coordLng, coordLat],
      },
      minRent: Number(minRent),
      maxRent: Number(maxRent),
      securityDeposit:
        securityDeposit !== undefined && securityDeposit !== null && securityDeposit !== ''
          ? Number(securityDeposit)
          : null,
      totalRooms: parsedTotalRooms,
      availableRooms: parsedAvailableRooms,
      houseRules: typeof houseRules === 'string' ? houseRules.trim() : '',
      genderCategory,
      sharingTypes: sharingTypes || ['Double'],
      roomTypes: normalizeRoomTypes(roomType, roomTypes),
      foodAvailable: Boolean(foodAvailable),
      foodDetails: typeof foodDetails === 'string' ? foodDetails : '',
      amenities: normalizeAmenities(amenities),
      photos: normalizePhotosInput(photos),
      status: status || 'published',
      isDemo: false,
      listingSource: 'owner',
    });

    if (!req.user.phone || !req.user.profileCompleted) {
      await User.findByIdAndUpdate(req.user._id, {
        $set: {
          phone: req.user.phone || pg.businessContact?.phone || '',
          address: req.user.address || resolvedFullAddress,
          profileCompleted: true,
        },
      });
    }

    if (pg.status === 'published') {
      notifyUsersOfNewPg(pg).catch((err) => {
        console.error('[Notify New PG Error]', err.message);
      });
    }

    return res.status(201).json({
      success: true,
      message: 'PG listing created successfully',
      pg: pg.toJSON(),
    });
  } catch (err) {
    return next(err);
  }
}

async function updatePg(req, res, next) {
  try {
    const pg = await PgListing.findById(req.params.id);
    if (!pg) {
      return next(new AppError('PG listing not found', 404));
    }

    if (pg.ownerId.toString() !== req.user._id.toString()) {
      return next(
        new AppError('Forbidden: you can only edit PG properties owned by your account', 403)
      );
    }

    const wasDraft = pg.status !== 'published';

    if (req.body.pgName !== undefined) pg.pgName = req.body.pgName;
    if (req.body.description !== undefined) pg.description = req.body.description;
    if (req.body.minRent !== undefined) pg.minRent = Number(req.body.minRent);
    if (req.body.maxRent !== undefined) pg.maxRent = Number(req.body.maxRent);
    if (req.body.securityDeposit !== undefined) {
      pg.securityDeposit =
        req.body.securityDeposit === null || req.body.securityDeposit === ''
          ? null
          : Number(req.body.securityDeposit);
    }
    if (req.body.totalRooms !== undefined) {
      pg.totalRooms =
        req.body.totalRooms === null || req.body.totalRooms === ''
          ? null
          : Number(req.body.totalRooms);
    }
    if (req.body.availableRooms !== undefined) {
      pg.availableRooms =
        req.body.availableRooms === null || req.body.availableRooms === ''
          ? null
          : Number(req.body.availableRooms);
    }
    if (
      pg.totalRooms !== null &&
      pg.availableRooms !== null &&
      pg.availableRooms > pg.totalRooms
    ) {
      return next(new AppError('Available rooms cannot exceed total rooms', 400));
    }
    if (req.body.houseRules !== undefined && typeof req.body.houseRules === 'string') {
      pg.houseRules = req.body.houseRules.trim();
    }
    if (req.body.genderCategory !== undefined) pg.genderCategory = req.body.genderCategory;
    if (req.body.sharingTypes !== undefined) pg.sharingTypes = req.body.sharingTypes;
    if (req.body.roomTypes !== undefined || req.body.roomType !== undefined) {
      pg.roomTypes = normalizeRoomTypes(req.body.roomType, req.body.roomTypes);
    }
    if (req.body.foodAvailable !== undefined) pg.foodAvailable = Boolean(req.body.foodAvailable);
    if (req.body.foodDetails !== undefined) pg.foodDetails = req.body.foodDetails;
    if (req.body.status !== undefined) pg.status = req.body.status;
    let removedPhotos = [];
    if (req.body.photos !== undefined && Array.isArray(req.body.photos)) {
      const previousPhotos = Array.isArray(pg.photos) ? pg.photos.slice() : [];
      const nextPhotos = normalizePhotosInput(req.body.photos);
      const nextIds = new Set(
        nextPhotos.map((p) => String(p.publicId || '').trim()).filter(Boolean)
      );
      removedPhotos = previousPhotos.filter((p) => {
        const id = String(p?.publicId || '').trim();
        return id && !nextIds.has(id);
      });
      pg.photos = nextPhotos;
    }
    if (req.body.amenities !== undefined) {
      pg.amenities = normalizeAmenities(req.body.amenities);
    }
    if (req.body.businessContact !== undefined) {
      if (!isPlainObject(req.body.businessContact)) {
        return next(new AppError('Invalid businessContact format', 400));
      }
      const nextContact = { ...pg.businessContact.toObject() };
      if (req.body.businessContact.phone !== undefined) nextContact.phone = req.body.businessContact.phone;
      if (req.body.businessContact.email !== undefined) nextContact.email = req.body.businessContact.email;
      if (req.body.businessContact.enquiryHours !== undefined) nextContact.enquiryHours = req.body.businessContact.enquiryHours;
      pg.businessContact = nextContact;
    }
    if (req.body.address !== undefined) {
      if (typeof req.body.address === 'string') {
        pg.address.fullAddress = req.body.address;
      } else if (isPlainObject(req.body.address)) {
        const nextAddr = { ...pg.address.toObject() };
        for (const key of ['line1', 'locality', 'city', 'district', 'state', 'pincode', 'fullAddress']) {
          if (req.body.address[key] !== undefined) {
            nextAddr[key] = req.body.address[key];
          }
        }
        pg.address = nextAddr;
      } else {
        return next(new AppError('Invalid address format', 400));
      }
    }
    if (req.body.pgAddress !== undefined) {
      pg.address.fullAddress = req.body.pgAddress;
    }
    if (req.body.line1 !== undefined || req.body.streetAddress !== undefined) {
      pg.address.line1 = req.body.line1 ?? req.body.streetAddress;
    }
    if (req.body.locality !== undefined) {
      pg.address.locality = req.body.locality;
    }
    if (req.body.city !== undefined) {
      pg.address.city = req.body.city;
    }
    if (req.body.district !== undefined) {
      pg.address.district =
        normalizeDistrictName(req.body.district) || req.body.district;
    }
    if (req.body.pincode !== undefined) {
      pg.address.pincode = req.body.pincode;
    }
    if (req.body.state !== undefined) {
      pg.address.state = req.body.state;
    }
    if (req.body.latitude !== undefined && req.body.longitude !== undefined) {
      const nextLat = Number(req.body.latitude);
      const nextLng = Number(req.body.longitude);
      if (!isValidCoordPair(nextLat, nextLng)) {
        return next(new AppError('Valid latitude and longitude coordinates are required', 400));
      }
      pg.location = {
        type: 'Point',
        coordinates: [nextLng, nextLat],
      };
    } else if (Array.isArray(req.body.location?.coordinates) && req.body.location.coordinates.length === 2) {
      const nextLng = Number(req.body.location.coordinates[0]);
      const nextLat = Number(req.body.location.coordinates[1]);
      if (!isValidCoordPair(nextLat, nextLng)) {
        return next(new AppError('Valid location coordinates are required', 400));
      }
      pg.location = {
        type: 'Point',
        coordinates: [nextLng, nextLat],
      };
    }

    await pg.save();
    if (removedPhotos.length > 0) {
      cleanupPgPhotos(removedPhotos).catch((err) => {
        console.error('[Photo Cleanup Error]', err.message);
      });
    }

    if (wasDraft && pg.status === 'published' && !pg.newPgNotificationSent) {
      notifyUsersOfNewPg(pg).catch((err) => {
        console.error('[Notify New PG Error]', err.message);
      });
    }

    return res.status(200).json({
      success: true,
      message: 'PG listing updated successfully',
      pg: pg.toJSON(),
    });
  } catch (err) {
    return next(err);
  }
}

async function cleanupPgPhotos(photos) {
  if (!Array.isArray(photos) || photos.length === 0) return;
  for (const photo of photos) {
    const publicId = String(photo?.publicId || '').trim();
    if (!publicId) continue;
    const refCount = await PgListing.countDocuments({ 'photos.publicId': publicId });
    if (refCount > 0) continue;

    if (publicId.startsWith('local/')) {
      const filename = path.basename(publicId.slice('local/'.length));
      if (filename) {
        const targetPath = path.join(uploadDir, filename);
        if (targetPath.startsWith(uploadDir + path.sep) && fs.existsSync(targetPath)) {
          await fs.promises.unlink(targetPath).catch(() => {});
        }
      }
    } else if (isCloudinaryConfigured()) {
      await cloudinary.uploader.destroy(publicId).catch((err) => {
        console.error('[Cloudinary Cleanup Error]', err.message);
      });
    }
  }
}

async function deletePg(req, res, next) {
  try {
    const pg = await PgListing.findById(req.params.id);
    if (!pg) {
      return next(new AppError('PG listing not found', 404));
    }

    if (pg.ownerId.toString() !== req.user._id.toString()) {
      return next(
        new AppError('Forbidden: you can only delete PG properties owned by your account', 403)
      );
    }

    const photosToClean = Array.isArray(pg.photos) ? pg.photos.slice() : [];
    await Promise.all([
      Favourite.deleteMany({ pgId: pg._id }),
      PgReport.deleteMany({ pgId: pg._id }),
      pg.deleteOne(),
    ]);
    await cleanupPgPhotos(photosToClean);

    return res.status(200).json({
      success: true,
      message: 'PG listing deleted successfully',
      deletedId: pg._id.toString(),
    });
  } catch (err) {
    return next(err);
  }
}

async function getOwnerPgs(req, res, next) {
  try {
    const pgs = await PgListing.find({ ownerId: req.user._id }).sort({ createdAt: -1 });
    return res.status(200).json({
      success: true,
      count: pgs.length,
      pgs: pgs.map((p) => p.toJSON()),
    });
  } catch (err) {
    return next(err);
  }
}

async function comparePgs(req, res, next) {
  try {
    const { pgIds, lat, lng } = req.body;
    const filter = {
      _id: { $in: pgIds },
      status: 'published',
    };
    if (env.isProd) {
      filter.isDemo = false;
    }
    const pgs = await PgListing.find(filter);

    if (pgs.length < 2) {
      return next(new AppError('At least 2 published PGs are required to compare', 400));
    }

    const latNum = lat !== undefined ? Number(lat) : null;
    const lngNum = lng !== undefined ? Number(lng) : null;
    const coords = isValidCoordPair(latNum, lngNum) ? { lat: latNum, lng: lngNum } : null;

    const enriched = await enrichListings(pgs, req.user, coords);
    const ordered = pgIds
      .map((id) => enriched.find((item) => item.id === id))
      .filter(Boolean);

    return res.status(200).json({
      success: true,
      count: ordered.length,
      comparison: ordered.map((pg) => ({
        id: pg.id,
        pgName: pg.pgName,
        photoUrl: pg.photos?.[0]?.url || null,
        locality: pg.address?.locality,
        fullAddress: pg.address?.fullAddress,
        minRent: pg.minRent,
        maxRent: pg.maxRent,
        genderCategory: pg.genderCategory,
        sharingTypes: pg.sharingTypes,
        roomTypes: pg.roomTypes,
        foodAvailable: pg.foodAvailable,
        amenities: pg.amenities,
        amenityTags: pg.amenityTags,
        distanceKm: pg.distanceKm ?? null,
        smartMatch: pg.smartMatch ?? null,
        isFavourited: pg.isFavourited,
      })),
    });
  } catch (err) {
    return next(err);
  }
}

async function reportPg(req, res, next) {
  try {
    const pg = await PgListing.findById(req.params.id);
    if (!pg || (env.isProd && pg.isDemo)) {
      return next(new AppError('PG listing not found', 404));
    }
    const { reason, details } = req.body || {};
    if (typeof reason !== 'string' || !reason.trim()) {
      return next(new AppError('Report reason is required', 400));
    }
    const report = await PgReport.create({
      pgId: pg._id,
      reporterId: req.user._id,
      reason: reason.trim(),
      details: typeof details === 'string' ? details : '',
    });
    return res.status(201).json({
      success: true,
      message: 'Thank you. Your report has been recorded for review.',
      report: report.toJSON(),
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  listPgs,
  getNearbyPgs,
  getPgById,
  createPg,
  updatePg,
  deletePg,
  cleanupPgPhotos,
  getOwnerPgs,
  comparePgs,
  reportPg,
};
