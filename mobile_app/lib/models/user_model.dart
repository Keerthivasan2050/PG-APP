class EducationDetails {
  final String institution;
  final String course;
  final String yearOfStudy;

  const EducationDetails({
    this.institution = '',
    this.course = '',
    this.yearOfStudy = '',
  });

  factory EducationDetails.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const EducationDetails();
    return EducationDetails(
      institution: json['institution'] as String? ?? '',
      course: json['course'] as String? ?? '',
      yearOfStudy: json['yearOfStudy'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'institution': institution,
        'course': course,
        'yearOfStudy': yearOfStudy,
      };
}

class EmploymentDetails {
  final String companyName;
  final double yearsOfExperience;

  const EmploymentDetails({
    this.companyName = '',
    this.yearsOfExperience = 0,
  });

  factory EmploymentDetails.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const EmploymentDetails();
    return EmploymentDetails(
      companyName: json['companyName'] as String? ?? '',
      yearsOfExperience: (json['yearsOfExperience'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'companyName': companyName,
        'yearsOfExperience': yearsOfExperience,
      };
}

class UserPreferences {
  final int budgetMin;
  final int budgetMax;
  final String preferredLocation;
  final double? preferredLatitude;
  final double? preferredLongitude;
  final String preferredRoomType;
  final bool? preferredFood;
  final List<String> preferredSharing;
  final List<String> preferredAmenities;
  final bool notificationsEnabled;
  final bool dailyQuoteEnabled;
  final bool newPgAlertsEnabled;
  final String themeMode;
  final String language;

  const UserPreferences({
    this.budgetMin = 5000,
    this.budgetMax = 15000,
    this.preferredLocation = '',
    this.preferredLatitude,
    this.preferredLongitude,
    this.preferredRoomType = 'Any',
    this.preferredFood,
    this.preferredSharing = const [],
    this.preferredAmenities = const [],
    this.notificationsEnabled = true,
    this.dailyQuoteEnabled = true,
    this.newPgAlertsEnabled = true,
    this.themeMode = 'system',
    this.language = 'en',
  });

  factory UserPreferences.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const UserPreferences();
    return UserPreferences(
      budgetMin: (json['budgetMin'] as num?)?.toInt() ?? 5000,
      budgetMax: (json['budgetMax'] as num?)?.toInt() ?? 15000,
      preferredLocation: json['preferredLocation'] as String? ?? '',
      preferredLatitude: (json['preferredLatitude'] as num?)?.toDouble(),
      preferredLongitude: (json['preferredLongitude'] as num?)?.toDouble(),
      preferredRoomType: json['preferredRoomType'] as String? ?? 'Any',
      preferredFood: json['preferredFood'] as bool?,
      preferredSharing: (json['preferredSharing'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      preferredAmenities: (json['preferredAmenities'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
      dailyQuoteEnabled: json['dailyQuoteEnabled'] as bool? ?? true,
      newPgAlertsEnabled: json['newPgAlertsEnabled'] as bool? ?? true,
      themeMode: json['themeMode'] as String? ?? 'system',
      language: json['language'] as String? ?? 'en',
    );
  }

  Map<String, dynamic> toJson() => {
        'budgetMin': budgetMin,
        'budgetMax': budgetMax,
        'preferredLocation': preferredLocation,
        'preferredLatitude': preferredLatitude,
        'preferredLongitude': preferredLongitude,
        'preferredRoomType': preferredRoomType,
        'preferredFood': preferredFood,
        'preferredSharing': preferredSharing,
        'preferredAmenities': preferredAmenities,
        'notificationsEnabled': notificationsEnabled,
        'dailyQuoteEnabled': dailyQuoteEnabled,
        'newPgAlertsEnabled': newPgAlertsEnabled,
        'themeMode': themeMode,
        'language': language,
      };
}

class AppUser {
  final String id;
  final String role;
  final String name;
  final String email;
  final DateTime? dateOfBirth;
  final String phone;
  final String address;
  final String gender;
  final String occupation;
  final EducationDetails educationDetails;
  final EmploymentDetails employmentDetails;
  final UserPreferences preferences;
  final bool showContactOnEnquiry;
  final bool allowLocationPersonalisation;
  final bool isDemo;
  final bool profileCompleted;

  const AppUser({
    required this.id,
    required this.role,
    required this.name,
    required this.email,
    this.dateOfBirth,
    required this.phone,
    this.address = '',
    this.gender = '',
    this.occupation = '',
    this.educationDetails = const EducationDetails(),
    this.employmentDetails = const EmploymentDetails(),
    this.preferences = const UserPreferences(),
    this.showContactOnEnquiry = false,
    this.allowLocationPersonalisation = true,
    this.isDemo = false,
    this.profileCompleted = true,
  });

  bool get isOwner => role == 'owner';
  bool get isUser => role == 'user';

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final privacy = json['privacySettings'] as Map<String, dynamic>? ?? {};
    return AppUser(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      role: json['role'] as String? ?? 'user',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.tryParse(json['dateOfBirth'].toString())
          : null,
      phone: json['phone'] as String? ?? '',
      address: json['address'] as String? ?? '',
      gender: json['gender'] as String? ?? '',
      occupation: json['occupation'] as String? ?? '',
      educationDetails: EducationDetails.fromJson(
        json['educationDetails'] as Map<String, dynamic>?,
      ),
      employmentDetails: EmploymentDetails.fromJson(
        json['employmentDetails'] as Map<String, dynamic>?,
      ),
      preferences: UserPreferences.fromJson(
        json['preferences'] as Map<String, dynamic>?,
      ),
      showContactOnEnquiry: privacy['showContactOnEnquiry'] as bool? ?? false,
      allowLocationPersonalisation:
          privacy['allowLocationPersonalisation'] as bool? ?? true,
      isDemo: json['isDemo'] as bool? ?? false,
      profileCompleted: json['profileCompleted'] as bool? ?? true,
    );
  }
}
