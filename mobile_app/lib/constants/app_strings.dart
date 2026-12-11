class AppStrings {
  static String tr(String key, String lang) {
    final map = lang == 'ta' ? _ta : _en;
    return map[key] ?? _en[key] ?? key;
  }

  static const Map<String, String> _en = {
    'home': 'Home',
    'all_pg': 'All PG',
    'favourites': 'Favourites',
    'profile': 'Profile',
    'discover_nearby': 'Nearby PG Hostels',
    'recommended': 'Recommended PGs',
    'smart_match': 'Smart PG Match',
    'recently_viewed': 'Recently Viewed',
    'search_hint': 'Search PG name, district, locality, facilities...',
    'change_location': 'Change',
    'refresh_location': 'Refresh GPS',
    'no_pg_location': 'No PGs available near your location',
    'increase_radius': 'Increase Search Radius',
    'compare': 'Compare',
    'view_details': 'View Details',
    'rent_calculator': 'Budget Calculator',
    'notifications': 'Notifications',
    'edit_profile': 'Edit Profile',
    'logout': 'Logout',
    'dark_mode': 'Appearance',
    'language': 'Language',
  };

  static const Map<String, String> _ta = {
    'home': 'முகப்பு',
    'all_pg': 'அனைத்து PG',
    'favourites': 'பிடித்தவை',
    'profile': 'சுயவிவரம்',
    'discover_nearby': 'அருகிலுள்ள PG விடுதிகள்',
    'recommended': 'பரிந்துரைக்கப்பட்ட PG',
    'smart_match': 'ஸ்மார்ட் PG பொருத்தம்',
    'recently_viewed': 'சமீபத்தில் பார்த்தவை',
    'search_hint': 'PG பெயர், மாவட்டம், இடம் தேடுங்கள்...',
    'change_location': 'மாற்று',
    'refresh_location': 'GPS புதுப்பி',
    'no_pg_location': 'உங்கள் இருப்பிடத்திற்கு அருகில் PG விடுதிகள் இல்லை',
    'increase_radius': 'தேடல் தூரத்தை அதிகரி',
    'compare': 'ஒப்பிடு',
    'view_details': 'விவரங்கள்',
    'rent_calculator': 'வாடகை கணிப்பான்',
    'notifications': 'அறிவிப்புகள்',
    'edit_profile': 'சுயவிவரம் திருத்து',
    'logout': 'வெளியேறு',
    'dark_mode': 'தோற்றம்',
    'language': 'மொழி',
  };
}
