import '../config/app_config.dart';
import 'smart_match_model.dart';

class PgPhoto {
  final String url;
  final String thumbnailUrl;
  final String publicId;
  final String caption;
  final int order;

  const PgPhoto({
    required this.url,
    this.thumbnailUrl = '',
    this.publicId = '',
    this.caption = '',
    this.order = 0,
  });

  String get displayThumbnailUrl => thumbnailUrl.isNotEmpty ? thumbnailUrl : url;

  factory PgPhoto.fromJson(dynamic json) {
    if (json is String) {
      return PgPhoto(url: AppConfig.resolveMediaUrl(json));
    }
    final map = json as Map<String, dynamic>;
    return PgPhoto(
      url: AppConfig.resolveMediaUrl(map['url'] as String? ?? ''),
      thumbnailUrl:
          AppConfig.resolveMediaUrl(map['thumbnailUrl'] as String? ?? ''),
      publicId: map['publicId'] as String? ?? '',
      caption: map['caption'] as String? ?? '',
      order: (map['order'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'url': url,
        'thumbnailUrl': thumbnailUrl,
        'publicId': publicId,
        'caption': caption,
        'order': order,
      };
}

class PgAmenities {
  final bool wifi;
  final bool washingMachine;
  final bool parking;
  final bool powerBackup;
  final bool cctv;
  final bool housekeeping;
  final bool waterPurifier;
  final bool attachedBathroom;
  final bool gym;
  final bool studyRoom;
  final List<String> others;

  const PgAmenities({
    this.wifi = false,
    this.washingMachine = false,
    this.parking = false,
    this.powerBackup = false,
    this.cctv = false,
    this.housekeeping = false,
    this.waterPurifier = false,
    this.attachedBathroom = false,
    this.gym = false,
    this.studyRoom = false,
    this.others = const [],
  });

  factory PgAmenities.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PgAmenities();
    return PgAmenities(
      wifi: json['wifi'] as bool? ?? false,
      washingMachine: json['washingMachine'] as bool? ?? false,
      parking: json['parking'] as bool? ?? false,
      powerBackup: json['powerBackup'] as bool? ?? false,
      cctv: json['cctv'] as bool? ?? false,
      housekeeping: json['housekeeping'] as bool? ?? false,
      waterPurifier: json['waterPurifier'] as bool? ?? false,
      attachedBathroom: json['attachedBathroom'] as bool? ?? false,
      gym: json['gym'] as bool? ?? false,
      studyRoom: json['studyRoom'] as bool? ?? false,
      others: (json['others'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'wifi': wifi,
        'washingMachine': washingMachine,
        'parking': parking,
        'powerBackup': powerBackup,
        'cctv': cctv,
        'housekeeping': housekeeping,
        'waterPurifier': waterPurifier,
        'attachedBathroom': attachedBathroom,
        'gym': gym,
        'studyRoom': studyRoom,
        'others': others,
      };
}

class PgListing {
  final String id;
  final String ownerId;
  final String pgName;
  final String description;
  final String businessPhone;
  final String businessEmail;
  final String enquiryHours;
  final String line1;
  final String locality;
  final String city;
  final String district;
  final String state;
  final String pincode;
  final String fullAddress;
  final double latitude;
  final double longitude;
  final int minRent;
  final int maxRent;
  final int? securityDeposit;
  final int? totalRooms;
  final int? availableRooms;
  final String houseRules;
  final String genderCategory;
  final List<String> sharingTypes;
  final List<String> roomTypes;
  final bool foodAvailable;
  final String foodDetails;
  final PgAmenities amenities;
  final List<String> amenityTags;
  final List<PgPhoto> photos;
  final int favouriteCount;
  final String status;
  final bool isDemo;
  final String listingSource;
  final String externalProvider;
  final String externalSourceUrl;
  final String externalWebsite;
  final String externalAttributionText;
  final bool isFavourited;
  final double? distanceKm;
  final SmartMatchResult? smartMatch;

  const PgListing({
    required this.id,
    required this.ownerId,
    required this.pgName,
    this.description = '',
    this.businessPhone = '',
    this.businessEmail = '',
    this.enquiryHours = '9:00 AM – 8:00 PM',
    this.line1 = '',
    required this.locality,
    this.city = '',
    this.district = '',
    this.state = 'Tamil Nadu',
    this.pincode = '',
    required this.fullAddress,
    required this.latitude,
    required this.longitude,
    required this.minRent,
    required this.maxRent,
    this.securityDeposit,
    this.totalRooms,
    this.availableRooms,
    this.houseRules = '',
    required this.genderCategory,
    required this.sharingTypes,
    required this.roomTypes,
    required this.foodAvailable,
    this.foodDetails = '',
    this.amenities = const PgAmenities(),
    this.amenityTags = const [],
    this.photos = const [],
    this.favouriteCount = 0,
    this.status = 'published',
    this.isDemo = false,
    this.listingSource = 'owner',
    this.externalProvider = '',
    this.externalSourceUrl = '',
    this.externalWebsite = '',
    this.externalAttributionText = '',
    this.isFavourited = false,
    this.distanceKm,
    this.smartMatch,
  });

  bool get isExternal => listingSource == 'external';

  String get locationSubtitle {
    final parts = <String>[];
    if (locality.isNotEmpty) parts.add(locality);
    if (city.isNotEmpty && city.toLowerCase() != locality.toLowerCase()) {
      parts.add(city);
    }
    if (district.isNotEmpty &&
        district.toLowerCase() != city.toLowerCase() &&
        district.toLowerCase() != locality.toLowerCase()) {
      parts.add(district);
    }
    return parts.isNotEmpty ? parts.join(', ') : 'Tamil Nadu';
  }

  String get rentRangeFormatted {
    if (isExternal && minRent <= 0 && maxRent <= 0) {
      return 'Rent not listed';
    }
    return '₹${_formatInr(minRent)} – ₹${_formatInr(maxRent)}/mo';
  }

  String get startingRentFormatted {
    if (isExternal && minRent <= 0) {
      return 'Contact property';
    }
    return '₹${_formatInr(minRent)}/mo';
  }

  String get roomTypeLabel {
    if (roomTypes.contains('AC') && roomTypes.contains('Non-AC')) {
      return 'AC & Non-AC';
    }
    return roomTypes.isNotEmpty ? roomTypes.first : 'Non-AC';
  }

  String get primaryPhotoUrl => photos.isNotEmpty ? photos.first.url : '';

  static String _formatInr(int amount) {
    final s = amount.toString();
    if (s.length <= 3) return s;
    final lastThree = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final reg = RegExp(r'\B(?=(\d{2})+(?!\d))');
    return '${rest.replaceAll(reg, ',')},$lastThree';
  }

  PgListing copyWith({
    bool? isFavourited,
    int? favouriteCount,
    SmartMatchResult? smartMatch,
  }) {
    return PgListing(
      id: id,
      ownerId: ownerId,
      pgName: pgName,
      description: description,
      businessPhone: businessPhone,
      businessEmail: businessEmail,
      enquiryHours: enquiryHours,
      line1: line1,
      locality: locality,
      city: city,
      district: district,
      state: state,
      pincode: pincode,
      fullAddress: fullAddress,
      latitude: latitude,
      longitude: longitude,
      minRent: minRent,
      maxRent: maxRent,
      securityDeposit: securityDeposit,
      totalRooms: totalRooms,
      availableRooms: availableRooms,
      houseRules: houseRules,
      genderCategory: genderCategory,
      sharingTypes: sharingTypes,
      roomTypes: roomTypes,
      foodAvailable: foodAvailable,
      foodDetails: foodDetails,
      amenities: amenities,
      amenityTags: amenityTags,
      photos: photos,
      favouriteCount: favouriteCount ?? this.favouriteCount,
      status: status,
      isDemo: isDemo,
      listingSource: listingSource,
      externalProvider: externalProvider,
      externalSourceUrl: externalSourceUrl,
      externalWebsite: externalWebsite,
      externalAttributionText: externalAttributionText,
      isFavourited: isFavourited ?? this.isFavourited,
      distanceKm: distanceKm,
      smartMatch: smartMatch ?? this.smartMatch,
    );
  }

  factory PgListing.fromJson(Map<String, dynamic> json) {
    final address = json['address'] as Map<String, dynamic>? ?? {};
    final contact = json['businessContact'] as Map<String, dynamic>? ?? {};
    final location = json['location'] as Map<String, dynamic>? ?? {};
    final externalAttr = json['externalAttribution'] as Map<String, dynamic>? ?? {};
    final coords = location['coordinates'] as List<dynamic>? ?? const [];
    final lng = coords.isNotEmpty ? (coords[0] as num).toDouble() : 0.0;
    final lat = coords.length > 1 ? (coords[1] as num).toDouble() : 0.0;
    final isDemoVal = json['isDemo'] as bool? ?? false;
    final sourceVal = json['listingSource'] as String? ?? (isDemoVal ? 'demo' : 'owner');

    return PgListing(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      ownerId: (json['ownerId'] ?? '').toString(),
      pgName: json['pgName'] as String? ?? 'PG Hostel',
      description: json['description'] as String? ?? '',
      businessPhone: contact['phone'] as String? ?? '',
      businessEmail: contact['email'] as String? ?? '',
      enquiryHours: contact['enquiryHours'] as String? ?? '9:00 AM – 8:00 PM',
      line1: address['line1'] as String? ?? '',
      locality: address['locality'] as String? ?? '',
      city: address['city'] as String? ?? '',
      district: address['district'] as String? ?? '',
      state: address['state'] as String? ?? 'Tamil Nadu',
      pincode: address['pincode'] as String? ?? '',
      fullAddress: address['fullAddress'] as String? ?? '',
      latitude: lat,
      longitude: lng,
      minRent: (json['minRent'] as num?)?.toInt() ?? 0,
      maxRent: (json['maxRent'] as num?)?.toInt() ?? 0,
      securityDeposit: (json['securityDeposit'] as num?)?.toInt(),
      totalRooms: (json['totalRooms'] as num?)?.toInt(),
      availableRooms: (json['availableRooms'] as num?)?.toInt(),
      houseRules: json['houseRules'] as String? ?? '',
      genderCategory: json['genderCategory'] as String? ?? 'Unisex',
      sharingTypes: (json['sharingTypes'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const ['Double'],
      roomTypes: (json['roomTypes'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const ['Non-AC'],
      foodAvailable: json['foodAvailable'] as bool? ?? false,
      foodDetails: json['foodDetails'] as String? ?? '',
      amenities: PgAmenities.fromJson(json['amenities'] as Map<String, dynamic>?),
      amenityTags: (json['amenityTags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      photos: (json['photos'] as List<dynamic>?)
              ?.map(PgPhoto.fromJson)
              .toList() ??
          const [],
      favouriteCount: (json['favouriteCount'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'published',
      isDemo: isDemoVal,
      listingSource: sourceVal,
      externalProvider: externalAttr['provider'] as String? ?? '',
      externalSourceUrl: externalAttr['sourceUrl'] as String? ?? '',
      externalWebsite: externalAttr['website'] as String? ?? '',
      externalAttributionText: externalAttr['attribution'] as String? ?? '',
      isFavourited: json['isFavourited'] as bool? ?? false,
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      smartMatch: json['smartMatch'] != null
          ? SmartMatchResult.fromJson(json['smartMatch'] as Map<String, dynamic>)
          : null,
    );
  }
}
