/**
 * Rule-based Smart PG Match compatibility scoring service.
 * Total 100 points:
 * - Budget match: 30 points
 * - Location match: 25 points
 * - Room type match: 15 points
 * - Food match: 10 points
 * - Sharing match: 10 points
 * - Amenities match: 10 points
 */

function haversineKm(lat1, lon1, lat2, lon2) {
  const toRad = (deg) => (deg * Math.PI) / 180;
  const R = 6371;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return R * c;
}

function classifyScore(score) {
  if (score >= 90) return 'Excellent Match';
  if (score >= 75) return 'Great Match';
  if (score >= 60) return 'Good Match';
  return 'Limited Match';
}

function normalizeText(value) {
  return String(value || '').trim().toLowerCase();
}

function computeBudgetScore(pg, prefs) {
  const maxPoints = 30;
  const prefMin = Number(prefs.budgetMin ?? 0);
  const prefMax = Number(prefs.budgetMax ?? 0);

  if (!prefMax && !prefMin) {
    return {
      points: 20,
      maxPoints,
      matched: true,
      explanation: 'No strict budget cap provided; priced fairly.',
    };
  }

  const effectiveMin = prefMin || 0;
  const effectiveMax = prefMax || Number.MAX_SAFE_INTEGER;
  const pgMin = Number(pg.minRent);
  const pgMax = Number(pg.maxRent);

  // Full overlap between user budget range and PG rent range
  if (pgMin <= effectiveMax && pgMax >= effectiveMin) {
    const insideMin = pgMin >= effectiveMin && pgMin <= effectiveMax;
    if (insideMin) {
      return {
        points: maxPoints,
        maxPoints,
        matched: true,
        explanation: `Starting rent ₹${pgMin} fits comfortably within your ₹${effectiveMin}–₹${effectiveMax} budget.`,
      };
    }
    return {
      points: 25,
      maxPoints,
      matched: true,
      explanation: `Rent range ₹${pgMin}–₹${pgMax} overlaps your target budget.`,
    };
  }

  // Slightly above budget (within 20%)
  const gap = pgMin > effectiveMax ? pgMin - effectiveMax : effectiveMin - pgMax;
  const tolerance = Math.max(effectiveMax * 0.25, 1500);
  if (gap <= tolerance) {
    const partial = Math.max(8, Math.round(maxPoints * (1 - gap / (tolerance * 1.4))));
    return {
      points: partial,
      maxPoints,
      matched: false,
      explanation: `Slightly outside budget by ₹${Math.round(gap)}.`,
    };
  }

  return {
    points: 0,
    maxPoints,
    matched: false,
    explanation: `Rent ₹${pgMin}–₹${pgMax} exceeds your ₹${effectiveMax} budget.`,
  };
}

function computeLocationScore(pg, prefs) {
  const maxPoints = 25;
  const prefLoc = normalizeText(prefs.preferredLocation);
  const pgLocality = normalizeText(pg.address?.locality);
  const pgCity = normalizeText(pg.address?.city);
  const pgDistrict = normalizeText(pg.address?.district);
  const pgAddress = normalizeText(pg.address?.fullAddress);

  if (
    typeof prefs.preferredLatitude === 'number' &&
    typeof prefs.preferredLongitude === 'number' &&
    Array.isArray(pg.location?.coordinates) &&
    pg.location.coordinates.length === 2
  ) {
    const [pgLng, pgLat] = pg.location.coordinates;
    const distKm = haversineKm(
      prefs.preferredLatitude,
      prefs.preferredLongitude,
      pgLat,
      pgLng
    );
    if (distKm <= 2) {
      return {
        points: maxPoints,
        maxPoints,
        matched: true,
        distanceKm: Number(distKm.toFixed(2)),
        explanation: `Very close (${distKm.toFixed(1)} km) to your preferred location.`,
      };
    }
    if (distKm <= 5) {
      return {
        points: 20,
        maxPoints,
        matched: true,
        distanceKm: Number(distKm.toFixed(2)),
        explanation: `Within ${distKm.toFixed(1)} km of your preferred location.`,
      };
    }
    if (distKm <= 10) {
      return {
        points: 12,
        maxPoints,
        matched: false,
        distanceKm: Number(distKm.toFixed(2)),
        explanation: `${distKm.toFixed(1)} km away from your preferred location.`,
      };
    }
  }

  if (!prefLoc) {
    return {
      points: 15,
      maxPoints,
      matched: true,
      explanation: `Located in ${pg.address?.locality || pg.address?.city || pg.address?.district || 'Tamil Nadu'}.`,
    };
  }

  if (
    pgLocality === prefLoc ||
    pgCity === prefLoc ||
    pgDistrict === prefLoc ||
    pgLocality.includes(prefLoc) ||
    pgCity.includes(prefLoc) ||
    pgDistrict.includes(prefLoc) ||
    pgAddress.includes(prefLoc)
  ) {
    return {
      points: maxPoints,
      maxPoints,
      matched: true,
      explanation: `Located in ${pg.address?.locality || pg.address?.city || pg.address?.district}.`,
    };
  }

  // Neighbouring IT/South Chennai corridor partial match
  const omrCluster = ['velachery', 'thoraipakkam', 'perungudi', 'sholinganallur', 'omr', 'guindy'];
  const southCluster = ['tambaram', 'pallavaram', 'guindy', 'velachery'];
  const inSameCluster =
    (omrCluster.some((c) => prefLoc.includes(c)) &&
      omrCluster.some((c) => pgLocality.includes(c))) ||
    (southCluster.some((c) => prefLoc.includes(c)) &&
      southCluster.some((c) => pgLocality.includes(c)));

  if (inSameCluster) {
    return {
      points: 15,
      maxPoints,
      matched: true,
      explanation: `${pg.address?.locality} is near your preferred ${prefs.preferredLocation} corridor.`,
    };
  }

  const areaLabel =
    pg.address?.locality ||
    pg.address?.city ||
    pg.address?.district ||
    'another area';
  return {
    points: 5,
    maxPoints,
    matched: false,
    explanation: `In ${areaLabel}, outside ${prefs.preferredLocation}.`,
  };
}

function computeRoomTypeScore(pg, prefs) {
  const maxPoints = 15;
  const prefRoom = normalizeText(prefs.preferredRoomType);
  const pgRooms = (pg.roomTypes || []).map(normalizeText);

  if (!prefRoom || prefRoom === 'any') {
    return {
      points: maxPoints,
      maxPoints,
      matched: true,
      explanation: `Offers ${(pg.roomTypes || []).join(' & ')} rooms.`,
    };
  }

  if (pgRooms.includes(prefRoom)) {
    return {
      points: maxPoints,
      maxPoints,
      matched: true,
      explanation: `${prefs.preferredRoomType} rooms are available.`,
    };
  }

  return {
    points: 0,
    maxPoints,
    matched: false,
    explanation: `Only ${(pg.roomTypes || []).join('/')} rooms available (preferred ${prefs.preferredRoomType}).`,
  };
}

function computeFoodScore(pg, prefs) {
  const maxPoints = 10;
  if (prefs.preferredFood === null || prefs.preferredFood === undefined) {
    return {
      points: maxPoints,
      maxPoints,
      matched: true,
      explanation: pg.foodAvailable ? 'Home-style meals included.' : 'Self-catering accommodation.',
    };
  }

  if (Boolean(pg.foodAvailable) === Boolean(prefs.preferredFood)) {
    return {
      points: maxPoints,
      maxPoints,
      matched: true,
      explanation: pg.foodAvailable
        ? 'Matches your preference for food availability.'
        : 'Matches your preference for room without mandatory food.',
    };
  }

  return {
    points: 2,
    maxPoints,
    matched: false,
    explanation: pg.foodAvailable
      ? 'Includes food (you preferred without food).'
      : 'Food is not provided.',
  };
}

function computeSharingScore(pg, prefs) {
  const maxPoints = 10;
  const prefSharing = Array.isArray(prefs.preferredSharing)
    ? prefs.preferredSharing.map(normalizeText).filter(Boolean)
    : prefs.preferredSharing
    ? [normalizeText(prefs.preferredSharing)]
    : [];

  if (prefSharing.length === 0) {
    return {
      points: maxPoints,
      maxPoints,
      matched: true,
      explanation: `Supports ${(pg.sharingTypes || []).join(', ')} sharing.`,
    };
  }

  const pgSharing = (pg.sharingTypes || []).map(normalizeText);
  const matchedTypes = prefSharing.filter((s) =>
    pgSharing.some((ps) => ps === s || ps.includes(s) || s.includes(ps))
  );

  if (matchedTypes.length > 0) {
    return {
      points: maxPoints,
      maxPoints,
      matched: true,
      explanation: `Preferred sharing option available (${(pg.sharingTypes || []).join(', ')}).`,
    };
  }

  return {
    points: 0,
    maxPoints,
    matched: false,
    explanation: `Available sharing: ${(pg.sharingTypes || []).join(', ')}.`,
  };
}

function computeAmenitiesScore(pg, prefs) {
  const maxPoints = 10;
  const prefAmenities = Array.isArray(prefs.preferredAmenities)
    ? prefs.preferredAmenities.map(normalizeText).filter(Boolean)
    : [];

  if (prefAmenities.length === 0) {
    const count = (pg.amenityTags || []).length;
    return {
      points: count >= 3 ? maxPoints : 6,
      maxPoints,
      matched: count >= 3,
      explanation: `Includes ${count} key amenities.`,
    };
  }

  const pgTags = (pg.amenityTags || []).map(normalizeText);
  const matched = [];
  const missing = [];

  for (const item of prefAmenities) {
    const found = pgTags.some((tag) => tag.includes(item) || item.includes(tag));
    if (found) matched.push(item);
    else missing.push(item);
  }

  const ratio = matched.length / prefAmenities.length;
  const points = Math.round(ratio * maxPoints);

  return {
    points,
    maxPoints,
    matched: ratio >= 0.7,
    matchedAmenities: matched,
    missingAmenities: missing,
    explanation:
      matched.length > 0
        ? `Matched ${matched.length}/${prefAmenities.length} requested amenities.`
        : 'Requested amenities are unavailable.',
  };
}

function calculateSmartMatch(pg, preferences = {}) {
  const budget = computeBudgetScore(pg, preferences);
  const location = computeLocationScore(pg, preferences);
  const roomType = computeRoomTypeScore(pg, preferences);
  const food = computeFoodScore(pg, preferences);
  const sharing = computeSharingScore(pg, preferences);
  const amenities = computeAmenitiesScore(pg, preferences);

  const totalScore = Math.min(
    100,
    Math.max(
      0,
      budget.points +
        location.points +
        roomType.points +
        food.points +
        sharing.points +
        amenities.points
    )
  );

  const matchedReasons = [];
  if (budget.matched) matchedReasons.push(budget.explanation);
  if (location.matched) matchedReasons.push(location.explanation);
  if (roomType.matched) matchedReasons.push(roomType.explanation);
  if (food.matched) matchedReasons.push(food.explanation);
  if (sharing.matched) matchedReasons.push(sharing.explanation);
  if (amenities.matched) matchedReasons.push(amenities.explanation);

  return {
    score: totalScore,
    label: classifyScore(totalScore),
    algorithm: 'rule-based-weighted-v1',
    breakdown: {
      budget,
      location,
      roomType,
      food,
      sharing,
      amenities,
    },
    matchedReasons,
  };
}

module.exports = {
  calculateSmartMatch,
  classifyScore,
  haversineKm,
};
