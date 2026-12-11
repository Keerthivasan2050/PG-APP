import 'dart:math' as math;

const List<String> tamilNaduDistricts = [
  'Ariyalur',
  'Chengalpattu',
  'Chennai',
  'Coimbatore',
  'Cuddalore',
  'Dharmapuri',
  'Dindigul',
  'Erode',
  'Kallakurichi',
  'Kanchipuram',
  'Karur',
  'Krishnagiri',
  'Madurai',
  'Mayiladuthurai',
  'Nagapattinam',
  'Namakkal',
  'Nilgiris',
  'Perambalur',
  'Pudukkottai',
  'Ramanathapuram',
  'Ranipet',
  'Salem',
  'Sivaganga',
  'Tenkasi',
  'Thanjavur',
  'Theni',
  'Thoothukudi',
  'Tiruchirappalli',
  'Tirunelveli',
  'Tirupathur',
  'Tiruppur',
  'Tiruvallur',
  'Tiruvannamalai',
  'Tiruvarur',
  'Vellore',
  'Viluppuram',
  'Virudhunagar',
  'Kanniyakumari',
];

class TamilNaduLocation {
  final String name;
  final String city;
  final String district;
  final String state;
  final String pincode;
  final double latitude;
  final double longitude;
  final bool isDistrictHQ;
  final List<String> aliases;

  const TamilNaduLocation({
    required this.name,
    required this.city,
    required this.district,
    this.state = 'Tamil Nadu',
    required this.pincode,
    required this.latitude,
    required this.longitude,
    this.isDistrictHQ = false,
    this.aliases = const [],
  });

  String get displayLabel {
    if (name.toLowerCase() == city.toLowerCase() &&
        city.toLowerCase() == district.toLowerCase()) {
      return '$name, Tamil Nadu';
    }
    if (name.toLowerCase() == city.toLowerCase()) {
      return '$name, $district';
    }
    return '$name, $city';
  }

  String get fullSubtitle => '$city • $district District • PIN $pincode';
}

const List<TamilNaduLocation> tamilNaduLocations = [
  // Ariyalur
  TamilNaduLocation(name: 'Ariyalur', city: 'Ariyalur', district: 'Ariyalur', pincode: '621704', latitude: 11.1401, longitude: 79.0786, isDistrictHQ: true),
  TamilNaduLocation(name: 'Jayankondam', city: 'Jayankondam', district: 'Ariyalur', pincode: '621802', latitude: 11.2131, longitude: 79.3578),
  TamilNaduLocation(name: 'Sendurai', city: 'Sendurai', district: 'Ariyalur', pincode: '621714', latitude: 11.2535, longitude: 79.1726),

  // Chengalpattu
  TamilNaduLocation(name: 'Chengalpattu', city: 'Chengalpattu', district: 'Chengalpattu', pincode: '603001', latitude: 12.6918, longitude: 79.9756, isDistrictHQ: true, aliases: ['Chingleput']),
  TamilNaduLocation(name: 'Tambaram', city: 'Tambaram', district: 'Chengalpattu', pincode: '600059', latitude: 12.9249, longitude: 80.1164, aliases: ['East Tambaram', 'West Tambaram', 'Chennai']),
  TamilNaduLocation(name: 'Pallavaram', city: 'Pallavaram', district: 'Chengalpattu', pincode: '600043', latitude: 12.9675, longitude: 80.1491, aliases: ['Zamin Pallavaram', 'Chennai']),
  TamilNaduLocation(name: 'Chromepet', city: 'Chromepet', district: 'Chengalpattu', pincode: '600044', latitude: 12.9516, longitude: 80.1462, aliases: ['MIT Chromepet', 'Chennai']),
  TamilNaduLocation(name: 'Kelambakkam', city: 'Kelambakkam', district: 'Chengalpattu', pincode: '603103', latitude: 12.7897, longitude: 80.2202, aliases: ['OMR Kelambakkam']),
  TamilNaduLocation(name: 'Navalur', city: 'Navalur', district: 'Chengalpattu', pincode: '600130', latitude: 12.8458, longitude: 80.2268, aliases: ['SIPCOT OMR', 'OMR']),
  TamilNaduLocation(name: 'Guduvancheri', city: 'Guduvancheri', district: 'Chengalpattu', pincode: '603202', latitude: 12.8439, longitude: 80.0604, aliases: ['Potheri', 'SRM']),
  TamilNaduLocation(name: 'Maraimalai Nagar', city: 'Maraimalai Nagar', district: 'Chengalpattu', pincode: '603209', latitude: 12.7927, longitude: 80.0252),
  TamilNaduLocation(name: 'Mahabalipuram', city: 'Mahabalipuram', district: 'Chengalpattu', pincode: '603104', latitude: 12.6208, longitude: 80.1945, aliases: ['Mamallapuram']),

  // Chennai
  TamilNaduLocation(name: 'Chennai Central', city: 'Chennai', district: 'Chennai', pincode: '600001', latitude: 13.0827, longitude: 80.2707, isDistrictHQ: true, aliases: ['Chennai', 'Egmore', 'Parrys']),
  TamilNaduLocation(name: 'Velachery', city: 'Chennai', district: 'Chennai', pincode: '600042', latitude: 12.9759, longitude: 80.2206, aliases: ['Vijaya Nagar', 'Tansi Nagar']),
  TamilNaduLocation(name: 'Guindy', city: 'Chennai', district: 'Chennai', pincode: '600032', latitude: 13.0067, longitude: 80.2209, aliases: ['Guindy Industrial Estate']),
  TamilNaduLocation(name: 'T. Nagar', city: 'Chennai', district: 'Chennai', pincode: '600017', latitude: 13.0418, longitude: 80.2341, aliases: ['Thyagaraya Nagar', 'Pondy Bazaar']),
  TamilNaduLocation(name: 'Anna Nagar', city: 'Chennai', district: 'Chennai', pincode: '600040', latitude: 13.0850, longitude: 80.2090, aliases: ['Anna Nagar East', 'Anna Nagar West']),
  TamilNaduLocation(name: 'Porur', city: 'Chennai', district: 'Chennai', pincode: '600116', latitude: 13.0382, longitude: 80.1588, aliases: ['DLF IT Park']),
  TamilNaduLocation(name: 'Adyar', city: 'Chennai', district: 'Chennai', pincode: '600020', latitude: 13.0012, longitude: 80.2565, aliases: ['Gandhi Nagar', 'IIT Madras']),
  TamilNaduLocation(name: 'Sholinganallur', city: 'Chennai', district: 'Chennai', pincode: '600119', latitude: 12.9010, longitude: 80.2279, aliases: ['OMR Sholinganallur']),
  TamilNaduLocation(name: 'Thoraipakkam', city: 'Chennai', district: 'Chennai', pincode: '600097', latitude: 12.9389, longitude: 80.2358, aliases: ['OMR Thoraipakkam']),
  TamilNaduLocation(name: 'Perungudi', city: 'Chennai', district: 'Chennai', pincode: '600096', latitude: 12.9654, longitude: 80.2415, aliases: ['WTC Perungudi']),
  TamilNaduLocation(name: 'OMR', city: 'Chennai', district: 'Chennai', pincode: '600097', latitude: 12.9156, longitude: 80.2286, aliases: ['Karapakkam', 'Old Mahabalipuram Road']),
  TamilNaduLocation(name: 'Nungambakkam', city: 'Chennai', district: 'Chennai', pincode: '600034', latitude: 13.0569, longitude: 80.2425),
  TamilNaduLocation(name: 'Vadapalani', city: 'Chennai', district: 'Chennai', pincode: '600026', latitude: 13.0500, longitude: 80.2121),
  TamilNaduLocation(name: 'Mylapore', city: 'Chennai', district: 'Chennai', pincode: '600004', latitude: 13.0368, longitude: 80.2676),
  TamilNaduLocation(name: 'Thiruvanmiyur', city: 'Chennai', district: 'Chennai', pincode: '600041', latitude: 12.9830, longitude: 80.2594, aliases: ['Tidel Park']),

  // Coimbatore
  TamilNaduLocation(name: 'Coimbatore', city: 'Coimbatore', district: 'Coimbatore', pincode: '641001', latitude: 11.0168, longitude: 76.9558, isDistrictHQ: true, aliases: ['Kovai', 'Town Hall']),
  TamilNaduLocation(name: 'RS Puram', city: 'Coimbatore', district: 'Coimbatore', pincode: '641002', latitude: 11.0086, longitude: 76.9502, aliases: ['R.S. Puram']),
  TamilNaduLocation(name: 'Gandhipuram', city: 'Coimbatore', district: 'Coimbatore', pincode: '641012', latitude: 11.0183, longitude: 76.9674),
  TamilNaduLocation(name: 'Peelamedu', city: 'Coimbatore', district: 'Coimbatore', pincode: '641004', latitude: 11.0285, longitude: 77.0028, aliases: ['PSG Tech', 'Hopes College']),
  TamilNaduLocation(name: 'Saravanampatti', city: 'Coimbatore', district: 'Coimbatore', pincode: '641035', latitude: 11.0797, longitude: 76.9997, aliases: ['CHIL SEZ IT Park', 'KGISL']),
  TamilNaduLocation(name: 'Singanallur', city: 'Coimbatore', district: 'Coimbatore', pincode: '641005', latitude: 11.0005, longitude: 77.0281),
  TamilNaduLocation(name: 'Saibaba Colony', city: 'Coimbatore', district: 'Coimbatore', pincode: '641011', latitude: 11.0268, longitude: 76.9438),
  TamilNaduLocation(name: 'Pollachi', city: 'Pollachi', district: 'Coimbatore', pincode: '642001', latitude: 10.6583, longitude: 77.0085),
  TamilNaduLocation(name: 'Mettupalayam', city: 'Mettupalayam', district: 'Coimbatore', pincode: '641301', latitude: 11.2997, longitude: 76.9355),

  // Cuddalore
  TamilNaduLocation(name: 'Cuddalore', city: 'Cuddalore', district: 'Cuddalore', pincode: '607001', latitude: 11.7480, longitude: 79.7714, isDistrictHQ: true, aliases: ['Manjakuppam']),
  TamilNaduLocation(name: 'Chidambaram', city: 'Chidambaram', district: 'Cuddalore', pincode: '608001', latitude: 11.3982, longitude: 79.6954, aliases: ['Annamalai Nagar']),
  TamilNaduLocation(name: 'Neyveli', city: 'Neyveli', district: 'Cuddalore', pincode: '607801', latitude: 11.5390, longitude: 79.4793, aliases: ['Neyveli Township']),
  TamilNaduLocation(name: 'Panruti', city: 'Panruti', district: 'Cuddalore', pincode: '607106', latitude: 11.7736, longitude: 79.5529),
  TamilNaduLocation(name: 'Vriddhachalam', city: 'Vriddhachalam', district: 'Cuddalore', pincode: '606001', latitude: 11.5197, longitude: 79.3257),

  // Dharmapuri
  TamilNaduLocation(name: 'Dharmapuri', city: 'Dharmapuri', district: 'Dharmapuri', pincode: '636701', latitude: 12.1211, longitude: 78.1582, isDistrictHQ: true),
  TamilNaduLocation(name: 'Harur', city: 'Harur', district: 'Dharmapuri', pincode: '636903', latitude: 12.0545, longitude: 78.4836),
  TamilNaduLocation(name: 'Palacode', city: 'Palacode', district: 'Dharmapuri', pincode: '636808', latitude: 12.3075, longitude: 78.0819),

  // Dindigul
  TamilNaduLocation(name: 'Dindigul', city: 'Dindigul', district: 'Dindigul', pincode: '624001', latitude: 10.3624, longitude: 77.9695, isDistrictHQ: true, aliases: ['Gandhigram']),
  TamilNaduLocation(name: 'Kodaikanal', city: 'Kodaikanal', district: 'Dindigul', pincode: '624101', latitude: 10.2381, longitude: 77.4892),
  TamilNaduLocation(name: 'Palani', city: 'Palani', district: 'Dindigul', pincode: '624601', latitude: 10.4489, longitude: 77.5209),
  TamilNaduLocation(name: 'Oddanchatram', city: 'Oddanchatram', district: 'Dindigul', pincode: '624619', latitude: 10.4882, longitude: 77.7521),

  // Erode
  TamilNaduLocation(name: 'Erode', city: 'Erode', district: 'Erode', pincode: '638001', latitude: 11.3410, longitude: 77.7172, isDistrictHQ: true, aliases: ['Sampath Nagar']),
  TamilNaduLocation(name: 'Perundurai', city: 'Perundurai', district: 'Erode', pincode: '638052', latitude: 11.2756, longitude: 77.5871, aliases: ['SIPCOT Perundurai']),
  TamilNaduLocation(name: 'Gobichettipalayam', city: 'Gobichettipalayam', district: 'Erode', pincode: '638452', latitude: 11.4547, longitude: 77.4384, aliases: ['Gobi']),
  TamilNaduLocation(name: 'Bhavani', city: 'Bhavani', district: 'Erode', pincode: '638301', latitude: 11.4488, longitude: 77.6844),
  TamilNaduLocation(name: 'Sathyamangalam', city: 'Sathyamangalam', district: 'Erode', pincode: '638401', latitude: 11.5050, longitude: 77.2398),

  // Kallakurichi
  TamilNaduLocation(name: 'Kallakurichi', city: 'Kallakurichi', district: 'Kallakurichi', pincode: '606202', latitude: 11.7384, longitude: 78.9639, isDistrictHQ: true),
  TamilNaduLocation(name: 'Ulundurpet', city: 'Ulundurpet', district: 'Kallakurichi', pincode: '606107', latitude: 11.6904, longitude: 79.2903),
  TamilNaduLocation(name: 'Tirukoilur', city: 'Tirukoilur', district: 'Kallakurichi', pincode: '605757', latitude: 11.9669, longitude: 79.2025),

  // Kanchipuram
  TamilNaduLocation(name: 'Kanchipuram', city: 'Kanchipuram', district: 'Kanchipuram', pincode: '631501', latitude: 12.8342, longitude: 79.7036, isDistrictHQ: true, aliases: ['Kancheepuram']),
  TamilNaduLocation(name: 'Sriperumbudur', city: 'Sriperumbudur', district: 'Kanchipuram', pincode: '602105', latitude: 12.9674, longitude: 79.9419),
  TamilNaduLocation(name: 'Oragadam', city: 'Oragadam', district: 'Kanchipuram', pincode: '602105', latitude: 12.8337, longitude: 79.9510, aliases: ['SIPCOT Oragadam']),
  TamilNaduLocation(name: 'Walajabad', city: 'Walajabad', district: 'Kanchipuram', pincode: '631605', latitude: 12.7931, longitude: 79.8214),

  // Karur
  TamilNaduLocation(name: 'Karur', city: 'Karur', district: 'Karur', pincode: '639001', latitude: 10.9601, longitude: 78.0766, isDistrictHQ: true, aliases: ['Vengamedu']),
  TamilNaduLocation(name: 'Thanthonimalai', city: 'Karur', district: 'Karur', pincode: '639005', latitude: 10.9355, longitude: 78.0938),
  TamilNaduLocation(name: 'Kulithalai', city: 'Kulithalai', district: 'Karur', pincode: '639104', latitude: 10.9333, longitude: 78.4167),

  // Krishnagiri
  TamilNaduLocation(name: 'Krishnagiri', city: 'Krishnagiri', district: 'Krishnagiri', pincode: '635001', latitude: 12.5186, longitude: 78.2137, isDistrictHQ: true),
  TamilNaduLocation(name: 'Hosur', city: 'Hosur', district: 'Krishnagiri', pincode: '635109', latitude: 12.7409, longitude: 77.8253, aliases: ['Bagalur Road']),
  TamilNaduLocation(name: 'SIPCOT Hosur', city: 'Hosur', district: 'Krishnagiri', pincode: '635126', latitude: 12.7580, longitude: 77.8015, aliases: ['Mookandapalli']),
  TamilNaduLocation(name: 'Denkanikottai', city: 'Denkanikottai', district: 'Krishnagiri', pincode: '635107', latitude: 12.5276, longitude: 77.7867),

  // Madurai
  TamilNaduLocation(name: 'Madurai', city: 'Madurai', district: 'Madurai', pincode: '625001', latitude: 9.9252, longitude: 78.1198, isDistrictHQ: true, aliases: ['Periyar Bus Stand', 'Simmakkal']),
  TamilNaduLocation(name: 'Anna Nagar Madurai', city: 'Madurai', district: 'Madurai', pincode: '625020', latitude: 9.9219, longitude: 78.1492, aliases: ['Anna Nagar']),
  TamilNaduLocation(name: 'KK Nagar Madurai', city: 'Madurai', district: 'Madurai', pincode: '625020', latitude: 9.9352, longitude: 78.1449, aliases: ['K.K. Nagar']),
  TamilNaduLocation(name: 'Mattuthavani', city: 'Madurai', district: 'Madurai', pincode: '625007', latitude: 9.9441, longitude: 78.1583, aliases: ['MGR Bus Stand']),
  TamilNaduLocation(name: 'SS Colony', city: 'Madurai', district: 'Madurai', pincode: '625016', latitude: 9.9182, longitude: 78.1008, aliases: ['Kalavasal']),
  TamilNaduLocation(name: 'Thiruparankundram', city: 'Madurai', district: 'Madurai', pincode: '625005', latitude: 9.8820, longitude: 78.0715, aliases: ['TCE Madurai']),
  TamilNaduLocation(name: 'Thirumangalam', city: 'Thirumangalam', district: 'Madurai', pincode: '625706', latitude: 9.8240, longitude: 77.9866),

  // Mayiladuthurai
  TamilNaduLocation(name: 'Mayiladuthurai', city: 'Mayiladuthurai', district: 'Mayiladuthurai', pincode: '609001', latitude: 11.1018, longitude: 79.6524, isDistrictHQ: true, aliases: ['Mayavaram']),
  TamilNaduLocation(name: 'Sirkazhi', city: 'Sirkazhi', district: 'Mayiladuthurai', pincode: '609110', latitude: 11.2400, longitude: 79.7336),
  TamilNaduLocation(name: 'Tarangambadi', city: 'Tarangambadi', district: 'Mayiladuthurai', pincode: '609313', latitude: 11.0285, longitude: 79.8529, aliases: ['Tranquebar']),

  // Nagapattinam
  TamilNaduLocation(name: 'Nagapattinam', city: 'Nagapattinam', district: 'Nagapattinam', pincode: '611001', latitude: 10.7672, longitude: 79.8449, isDistrictHQ: true),
  TamilNaduLocation(name: 'Velankanni', city: 'Velankanni', district: 'Nagapattinam', pincode: '611111', latitude: 10.6819, longitude: 79.8437),
  TamilNaduLocation(name: 'Vedaranyam', city: 'Vedaranyam', district: 'Nagapattinam', pincode: '614810', latitude: 10.3712, longitude: 79.8510),

  // Namakkal
  TamilNaduLocation(name: 'Namakkal', city: 'Namakkal', district: 'Namakkal', pincode: '637001', latitude: 11.2189, longitude: 78.1674, isDistrictHQ: true),
  TamilNaduLocation(name: 'Tiruchengode', city: 'Tiruchengode', district: 'Namakkal', pincode: '637211', latitude: 11.3788, longitude: 77.8932),
  TamilNaduLocation(name: 'Rasipuram', city: 'Rasipuram', district: 'Namakkal', pincode: '637408', latitude: 11.4628, longitude: 78.1856),
  TamilNaduLocation(name: 'Kumarapalayam', city: 'Kumarapalayam', district: 'Namakkal', pincode: '638183', latitude: 11.4443, longitude: 77.7056),

  // Nilgiris
  TamilNaduLocation(name: 'Ooty', city: 'Udhagamandalam', district: 'Nilgiris', pincode: '643001', latitude: 11.4102, longitude: 76.6950, isDistrictHQ: true, aliases: ['Udhagamandalam', 'Nilgiris']),
  TamilNaduLocation(name: 'Coonoor', city: 'Coonoor', district: 'Nilgiris', pincode: '643101', latitude: 11.3530, longitude: 76.7959),
  TamilNaduLocation(name: 'Kotagiri', city: 'Kotagiri', district: 'Nilgiris', pincode: '643217', latitude: 11.4216, longitude: 76.8606),
  TamilNaduLocation(name: 'Gudalur', city: 'Gudalur', district: 'Nilgiris', pincode: '643212', latitude: 11.5030, longitude: 76.4917),

  // Perambalur
  TamilNaduLocation(name: 'Perambalur', city: 'Perambalur', district: 'Perambalur', pincode: '621212', latitude: 11.2342, longitude: 78.8807, isDistrictHQ: true),
  TamilNaduLocation(name: 'Veppanthattai', city: 'Veppanthattai', district: 'Perambalur', pincode: '621116', latitude: 11.3444, longitude: 78.7972),

  // Pudukkottai
  TamilNaduLocation(name: 'Pudukkottai', city: 'Pudukkottai', district: 'Pudukkottai', pincode: '622001', latitude: 10.3797, longitude: 78.8208, isDistrictHQ: true, aliases: ['Pudukottai']),
  TamilNaduLocation(name: 'Aranthangi', city: 'Aranthangi', district: 'Pudukkottai', pincode: '614616', latitude: 10.1714, longitude: 78.9967),

  // Ramanathapuram
  TamilNaduLocation(name: 'Ramanathapuram', city: 'Ramanathapuram', district: 'Ramanathapuram', pincode: '623501', latitude: 9.3639, longitude: 78.8395, isDistrictHQ: true, aliases: ['Ramnad']),
  TamilNaduLocation(name: 'Rameswaram', city: 'Rameswaram', district: 'Ramanathapuram', pincode: '623526', latitude: 9.2876, longitude: 79.3129),
  TamilNaduLocation(name: 'Paramakudi', city: 'Paramakudi', district: 'Ramanathapuram', pincode: '623707', latitude: 9.5469, longitude: 78.5900),

  // Ranipet
  TamilNaduLocation(name: 'Ranipet', city: 'Ranipet', district: 'Ranipet', pincode: '632401', latitude: 12.9277, longitude: 79.3330, isDistrictHQ: true, aliases: ['SIPCOT Ranipet']),
  TamilNaduLocation(name: 'Arcot', city: 'Arcot', district: 'Ranipet', pincode: '632503', latitude: 12.9056, longitude: 79.3190),
  TamilNaduLocation(name: 'Walajapet', city: 'Walajapet', district: 'Ranipet', pincode: '632513', latitude: 12.9283, longitude: 79.3688),
  TamilNaduLocation(name: 'Arakkonam', city: 'Arakkonam', district: 'Ranipet', pincode: '631001', latitude: 13.0816, longitude: 79.6705),

  // Salem
  TamilNaduLocation(name: 'Salem', city: 'Salem', district: 'Salem', pincode: '636001', latitude: 11.6643, longitude: 78.1460, isDistrictHQ: true, aliases: ['Five Roads', 'New Bus Stand']),
  TamilNaduLocation(name: 'Fairlands', city: 'Salem', district: 'Salem', pincode: '636016', latitude: 11.6761, longitude: 78.1465, aliases: ['Alagapuram']),
  TamilNaduLocation(name: 'Hasthampatti', city: 'Salem', district: 'Salem', pincode: '636007', latitude: 11.6788, longitude: 78.1636),
  TamilNaduLocation(name: 'Suramangalam', city: 'Salem', district: 'Salem', pincode: '636005', latitude: 11.6699, longitude: 78.1173, aliases: ['Salem Junction']),
  TamilNaduLocation(name: 'Ammapet', city: 'Salem', district: 'Salem', pincode: '636003', latitude: 11.6531, longitude: 78.1870),
  TamilNaduLocation(name: 'Attur', city: 'Attur', district: 'Salem', pincode: '636102', latitude: 11.5944, longitude: 78.6003),
  TamilNaduLocation(name: 'Mettur', city: 'Mettur', district: 'Salem', pincode: '636401', latitude: 11.7863, longitude: 77.8007),
  TamilNaduLocation(name: 'Yercaud', city: 'Yercaud', district: 'Salem', pincode: '636601', latitude: 11.7748, longitude: 78.2097),

  // Sivaganga
  TamilNaduLocation(name: 'Sivaganga', city: 'Sivaganga', district: 'Sivaganga', pincode: '630561', latitude: 9.8433, longitude: 78.4809, isDistrictHQ: true, aliases: ['Sivagangai']),
  TamilNaduLocation(name: 'Karaikudi', city: 'Karaikudi', district: 'Sivaganga', pincode: '630001', latitude: 10.0735, longitude: 78.7732, aliases: ['Alagappa University']),
  TamilNaduLocation(name: 'Devakottai', city: 'Devakottai', district: 'Sivaganga', pincode: '630302', latitude: 9.9469, longitude: 78.8207),

  // Tenkasi
  TamilNaduLocation(name: 'Tenkasi', city: 'Tenkasi', district: 'Tenkasi', pincode: '627811', latitude: 8.9590, longitude: 77.3152, isDistrictHQ: true),
  TamilNaduLocation(name: 'Courtallam', city: 'Courtallam', district: 'Tenkasi', pincode: '627802', latitude: 8.9341, longitude: 77.2778, aliases: ['Kutralam']),
  TamilNaduLocation(name: 'Sankarankovil', city: 'Sankarankovil', district: 'Tenkasi', pincode: '627756', latitude: 9.1726, longitude: 77.5419),

  // Thanjavur
  TamilNaduLocation(name: 'Thanjavur', city: 'Thanjavur', district: 'Thanjavur', pincode: '613001', latitude: 10.7870, longitude: 79.1378, isDistrictHQ: true, aliases: ['Tanjore', 'Medical College Road']),
  TamilNaduLocation(name: 'Kumbakonam', city: 'Kumbakonam', district: 'Thanjavur', pincode: '612001', latitude: 10.9602, longitude: 79.3845),
  TamilNaduLocation(name: 'Vallam', city: 'Vallam', district: 'Thanjavur', pincode: '613403', latitude: 10.7224, longitude: 79.0641, aliases: ['SASTRA']),
  TamilNaduLocation(name: 'Pattukkottai', city: 'Pattukkottai', district: 'Thanjavur', pincode: '614601', latitude: 10.4271, longitude: 79.3193),

  // Theni
  TamilNaduLocation(name: 'Theni', city: 'Theni', district: 'Theni', pincode: '625531', latitude: 10.0104, longitude: 77.4768, isDistrictHQ: true, aliases: ['Allinagaram']),
  TamilNaduLocation(name: 'Bodinayakanur', city: 'Bodinayakanur', district: 'Theni', pincode: '625513', latitude: 10.0108, longitude: 77.3497, aliases: ['Bodi']),
  TamilNaduLocation(name: 'Periyakulam', city: 'Periyakulam', district: 'Theni', pincode: '625601', latitude: 10.1235, longitude: 77.5477),
  TamilNaduLocation(name: 'Cumbum', city: 'Cumbum', district: 'Theni', pincode: '625516', latitude: 9.7393, longitude: 77.2848),

  // Thoothukudi
  TamilNaduLocation(name: 'Thoothukudi', city: 'Thoothukudi', district: 'Thoothukudi', pincode: '628001', latitude: 8.7642, longitude: 78.1348, isDistrictHQ: true, aliases: ['Tuticorin']),
  TamilNaduLocation(name: 'Kovilpatti', city: 'Kovilpatti', district: 'Thoothukudi', pincode: '628501', latitude: 9.1723, longitude: 77.8696),
  TamilNaduLocation(name: 'Tiruchendur', city: 'Tiruchendur', district: 'Thoothukudi', pincode: '628215', latitude: 8.4945, longitude: 78.1180),

  // Tiruchirappalli
  TamilNaduLocation(name: 'Tiruchirappalli', city: 'Tiruchirappalli', district: 'Tiruchirappalli', pincode: '620001', latitude: 10.7905, longitude: 78.7047, isDistrictHQ: true, aliases: ['Trichy', 'Central Bus Stand']),
  TamilNaduLocation(name: 'Thillai Nagar', city: 'Tiruchirappalli', district: 'Tiruchirappalli', pincode: '620018', latitude: 10.8241, longitude: 78.6838, aliases: ['Trichy Thillai Nagar']),
  TamilNaduLocation(name: 'Srirangam', city: 'Tiruchirappalli', district: 'Tiruchirappalli', pincode: '620006', latitude: 10.8626, longitude: 78.6932),
  TamilNaduLocation(name: 'KK Nagar Trichy', city: 'Tiruchirappalli', district: 'Tiruchirappalli', pincode: '620021', latitude: 10.7689, longitude: 78.6780, aliases: ['K.K. Nagar']),
  TamilNaduLocation(name: 'Thuvakudi', city: 'Tiruchirappalli', district: 'Tiruchirappalli', pincode: '620015', latitude: 10.7589, longitude: 78.8132, aliases: ['NIT Trichy', 'BHEL']),
  TamilNaduLocation(name: 'Cantonment Trichy', city: 'Tiruchirappalli', district: 'Tiruchirappalli', pincode: '620001', latitude: 10.8050, longitude: 78.6856),

  // Tirunelveli
  TamilNaduLocation(name: 'Tirunelveli', city: 'Tirunelveli', district: 'Tirunelveli', pincode: '627001', latitude: 8.7139, longitude: 77.7567, isDistrictHQ: true, aliases: ['Nellai']),
  TamilNaduLocation(name: 'Palayamkottai', city: 'Tirunelveli', district: 'Tirunelveli', pincode: '627002', latitude: 8.7240, longitude: 77.7376),
  TamilNaduLocation(name: 'Vannarpettai', city: 'Tirunelveli', district: 'Tirunelveli', pincode: '627003', latitude: 8.7294, longitude: 77.7212),
  TamilNaduLocation(name: 'Ambasamudram', city: 'Ambasamudram', district: 'Tirunelveli', pincode: '627401', latitude: 8.7073, longitude: 77.4549),

  // Tirupathur
  TamilNaduLocation(name: 'Tirupathur', city: 'Tirupathur', district: 'Tirupathur', pincode: '635601', latitude: 12.4950, longitude: 78.5678, isDistrictHQ: true, aliases: ['Tiruppattur']),
  TamilNaduLocation(name: 'Ambur', city: 'Ambur', district: 'Tirupathur', pincode: '635802', latitude: 12.7903, longitude: 78.7167),
  TamilNaduLocation(name: 'Vaniyambadi', city: 'Vaniyambadi', district: 'Tirupathur', pincode: '635751', latitude: 12.6819, longitude: 78.6203),

  // Tiruppur
  TamilNaduLocation(name: 'Tiruppur', city: 'Tiruppur', district: 'Tiruppur', pincode: '641601', latitude: 11.1085, longitude: 77.3411, isDistrictHQ: true, aliases: ['Tirupur']),
  TamilNaduLocation(name: 'Avinashi', city: 'Avinashi', district: 'Tiruppur', pincode: '641654', latitude: 11.1924, longitude: 77.2686),
  TamilNaduLocation(name: 'Palladam', city: 'Palladam', district: 'Tiruppur', pincode: '641664', latitude: 10.9912, longitude: 77.2865),
  TamilNaduLocation(name: 'Udumalaipettai', city: 'Udumalaipettai', district: 'Tiruppur', pincode: '642126', latitude: 10.5880, longitude: 77.2478, aliases: ['Udumalpet']),

  // Tiruvallur
  TamilNaduLocation(name: 'Tiruvallur', city: 'Tiruvallur', district: 'Tiruvallur', pincode: '602001', latitude: 13.1431, longitude: 79.9089, isDistrictHQ: true, aliases: ['Thiruvallur']),
  TamilNaduLocation(name: 'Avadi', city: 'Avadi', district: 'Tiruvallur', pincode: '600054', latitude: 13.1067, longitude: 80.0970),
  TamilNaduLocation(name: 'Ambattur', city: 'Chennai', district: 'Tiruvallur', pincode: '600053', latitude: 13.1143, longitude: 80.1548, aliases: ['Ambattur Industrial Estate']),
  TamilNaduLocation(name: 'Poonamallee', city: 'Chennai', district: 'Tiruvallur', pincode: '600056', latitude: 13.0473, longitude: 80.0945),
  TamilNaduLocation(name: 'Red Hills', city: 'Red Hills', district: 'Tiruvallur', pincode: '600052', latitude: 13.1904, longitude: 80.1846),

  // Tiruvannamalai
  TamilNaduLocation(name: 'Tiruvannamalai', city: 'Tiruvannamalai', district: 'Tiruvannamalai', pincode: '606601', latitude: 12.2253, longitude: 79.0747, isDistrictHQ: true, aliases: ['Thiruvannamalai']),
  TamilNaduLocation(name: 'Arni', city: 'Arni', district: 'Tiruvannamalai', pincode: '632301', latitude: 12.6699, longitude: 79.2856, aliases: ['Arani']),
  TamilNaduLocation(name: 'Polur', city: 'Polur', district: 'Tiruvannamalai', pincode: '606803', latitude: 12.5122, longitude: 79.1243),

  // Tiruvarur
  TamilNaduLocation(name: 'Tiruvarur', city: 'Tiruvarur', district: 'Tiruvarur', pincode: '610001', latitude: 10.7726, longitude: 79.6368, isDistrictHQ: true, aliases: ['Thiruvarur']),
  TamilNaduLocation(name: 'Mannargudi', city: 'Mannargudi', district: 'Tiruvarur', pincode: '614001', latitude: 10.6656, longitude: 79.4508),
  TamilNaduLocation(name: 'Thiruthuraipoondi', city: 'Thiruthuraipoondi', district: 'Tiruvarur', pincode: '614713', latitude: 10.5262, longitude: 79.6365),

  // Vellore
  TamilNaduLocation(name: 'Vellore', city: 'Vellore', district: 'Vellore', pincode: '632001', latitude: 12.9165, longitude: 79.1325, isDistrictHQ: true, aliases: ['CMC Vellore']),
  TamilNaduLocation(name: 'Katpadi', city: 'Vellore', district: 'Vellore', pincode: '632014', latitude: 12.9692, longitude: 79.1559, aliases: ['VIT Vellore']),
  TamilNaduLocation(name: 'Sathuvachari', city: 'Vellore', district: 'Vellore', pincode: '632009', latitude: 12.9317, longitude: 79.1642),
  TamilNaduLocation(name: 'Gudiyatham', city: 'Gudiyatham', district: 'Vellore', pincode: '632602', latitude: 12.9446, longitude: 78.8732),

  // Viluppuram
  TamilNaduLocation(name: 'Viluppuram', city: 'Viluppuram', district: 'Viluppuram', pincode: '605602', latitude: 11.9401, longitude: 79.4861, isDistrictHQ: true, aliases: ['Villupuram']),
  TamilNaduLocation(name: 'Tindivanam', city: 'Tindivanam', district: 'Viluppuram', pincode: '604001', latitude: 12.2353, longitude: 79.6531),
  TamilNaduLocation(name: 'Gingee', city: 'Gingee', district: 'Viluppuram', pincode: '604202', latitude: 12.2535, longitude: 79.4173),

  // Virudhunagar
  TamilNaduLocation(name: 'Virudhunagar', city: 'Virudhunagar', district: 'Virudhunagar', pincode: '626001', latitude: 9.5872, longitude: 77.9514, isDistrictHQ: true),
  TamilNaduLocation(name: 'Sivakasi', city: 'Sivakasi', district: 'Virudhunagar', pincode: '626123', latitude: 9.4533, longitude: 77.8024),
  TamilNaduLocation(name: 'Rajapalayam', city: 'Rajapalayam', district: 'Virudhunagar', pincode: '626117', latitude: 9.4515, longitude: 77.5543),
  TamilNaduLocation(name: 'Aruppukkottai', city: 'Aruppukkottai', district: 'Virudhunagar', pincode: '626101', latitude: 9.5097, longitude: 78.0968),

  // Kanniyakumari
  TamilNaduLocation(name: 'Nagercoil', city: 'Nagercoil', district: 'Kanniyakumari', pincode: '629001', latitude: 8.1833, longitude: 77.4119, isDistrictHQ: true, aliases: ['Kanyakumari HQ', 'Vadasery']),
  TamilNaduLocation(name: 'Kanniyakumari', city: 'Kanniyakumari', district: 'Kanniyakumari', pincode: '629702', latitude: 8.0883, longitude: 77.5385, aliases: ['Kanyakumari', 'Cape Comorin']),
  TamilNaduLocation(name: 'Marthandam', city: 'Marthandam', district: 'Kanniyakumari', pincode: '629165', latitude: 8.3081, longitude: 77.2248),
  TamilNaduLocation(name: 'Colachel', city: 'Colachel', district: 'Kanniyakumari', pincode: '629251', latitude: 8.1779, longitude: 77.2564),
];

class TamilNaduLocations {
  TamilNaduLocations._();

  static const List<TamilNaduLocation> popularHubs = [
    TamilNaduLocation(name: 'Chennai Central', city: 'Chennai', district: 'Chennai', pincode: '600001', latitude: 13.0827, longitude: 80.2707, isDistrictHQ: true),
    TamilNaduLocation(name: 'Coimbatore', city: 'Coimbatore', district: 'Coimbatore', pincode: '641001', latitude: 11.0168, longitude: 76.9558, isDistrictHQ: true),
    TamilNaduLocation(name: 'Madurai', city: 'Madurai', district: 'Madurai', pincode: '625001', latitude: 9.9252, longitude: 78.1198, isDistrictHQ: true),
    TamilNaduLocation(name: 'Tiruchirappalli', city: 'Tiruchirappalli', district: 'Tiruchirappalli', pincode: '620001', latitude: 10.7905, longitude: 78.7047, isDistrictHQ: true),
    TamilNaduLocation(name: 'Salem', city: 'Salem', district: 'Salem', pincode: '636001', latitude: 11.6643, longitude: 78.1460, isDistrictHQ: true),
    TamilNaduLocation(name: 'Vellore', city: 'Vellore', district: 'Vellore', pincode: '632001', latitude: 12.9165, longitude: 79.1325, isDistrictHQ: true),
    TamilNaduLocation(name: 'Erode', city: 'Erode', district: 'Erode', pincode: '638001', latitude: 11.3410, longitude: 77.7172, isDistrictHQ: true),
    TamilNaduLocation(name: 'Tirunelveli', city: 'Tirunelveli', district: 'Tirunelveli', pincode: '627001', latitude: 8.7139, longitude: 77.7567, isDistrictHQ: true),
    TamilNaduLocation(name: 'Thanjavur', city: 'Thanjavur', district: 'Thanjavur', pincode: '613001', latitude: 10.7870, longitude: 79.1378, isDistrictHQ: true),
    TamilNaduLocation(name: 'Hosur', city: 'Hosur', district: 'Krishnagiri', pincode: '635109', latitude: 12.7409, longitude: 77.8253),
    TamilNaduLocation(name: 'Nagercoil', city: 'Nagercoil', district: 'Kanniyakumari', pincode: '629001', latitude: 8.1833, longitude: 77.4119, isDistrictHQ: true),
    TamilNaduLocation(name: 'Velachery', city: 'Chennai', district: 'Chennai', pincode: '600042', latitude: 12.9759, longitude: 80.2206),
  ];

  static double haversineKm(double lat1, double lon1, double lat2, double lon2) {
    double toRad(double deg) => deg * math.pi / 180.0;
    const r = 6371.0;
    final dLat = toRad(lat2 - lat1);
    final dLon = toRad(lon2 - lon1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(toRad(lat1)) *
            math.cos(toRad(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }

  static List<TamilNaduLocation> forDistrict(String district) {
    final norm = normalizeDistrict(district) ?? district;
    return tamilNaduLocations
        .where((l) => l.district.toLowerCase() == norm.toLowerCase())
        .toList();
  }

  static List<TamilNaduLocation> search(String query, {String? district}) {
    final q = query.trim().toLowerCase();
    final distNorm = district != null && district.trim().isNotEmpty
        ? (normalizeDistrict(district) ?? district).toLowerCase()
        : '';

    Iterable<TamilNaduLocation> pool = tamilNaduLocations;
    if (distNorm.isNotEmpty) {
      pool = pool.where((l) => l.district.toLowerCase() == distNorm);
    }

    if (q.isEmpty) {
      final list = pool.toList();
      list.sort((a, b) {
        if (a.isDistrictHQ != b.isDistrictHQ) {
          return a.isDistrictHQ ? -1 : 1;
        }
        return a.name.compareTo(b.name);
      });
      return list;
    }

    final scored = <({TamilNaduLocation loc, int score})>[];
    for (final loc in pool) {
      final n = loc.name.toLowerCase();
      final c = loc.city.toLowerCase();
      final d = loc.district.toLowerCase();
      final p = loc.pincode.toLowerCase();
      final aliases = loc.aliases.map((a) => a.toLowerCase()).toList();

      int score = 0;
      if (p == q) {
        score = 100;
      } else if (p.startsWith(q)) {
        score = 92;
      } else if (n == q || c == q || d == q) {
        score = 95;
      } else if (n.startsWith(q)) {
        score = 88;
      } else if (c.startsWith(q) || d.startsWith(q)) {
        score = 82;
      } else if (aliases.any((a) => a.startsWith(q))) {
        score = 78;
      } else if (n.contains(q) ||
          c.contains(q) ||
          d.contains(q) ||
          aliases.any((a) => a.contains(q))) {
        score = 60;
      }
      if (score > 0) {
        scored.add((loc: loc, score: score));
      }
    }

    scored.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      if (cmp != 0) return cmp;
      if (a.loc.isDistrictHQ != b.loc.isDistrictHQ) {
        return a.loc.isDistrictHQ ? -1 : 1;
      }
      return a.loc.name.compareTo(b.loc.name);
    });

    return scored.map((s) => s.loc).toList();
  }

  static TamilNaduLocation? nearestLocation(
    double lat,
    double lng, {
    double maxDistanceKm = 60.0,
  }) {
    TamilNaduLocation? best;
    double bestDist = double.infinity;
    for (final loc in tamilNaduLocations) {
      final d = haversineKm(lat, lng, loc.latitude, loc.longitude);
      if (d < bestDist) {
        bestDist = d;
        best = loc;
      }
    }
    if (best == null || bestDist > maxDistanceKm) return null;
    return best;
  }

  static String? normalizeDistrict(String? raw) {
    final clean = (raw ?? '').trim().toLowerCase();
    if (clean.isEmpty) return null;

    for (final d in tamilNaduDistricts) {
      if (d.toLowerCase() == clean) return d;
    }

    const aliases = {
      'trichy': 'Tiruchirappalli',
      'tiruchy': 'Tiruchirappalli',
      'tuticorin': 'Thoothukudi',
      'kanyakumari': 'Kanniyakumari',
      'kancheepuram': 'Kanchipuram',
      'villupuram': 'Viluppuram',
      'sivagangai': 'Sivaganga',
      'thiruvannamalai': 'Tiruvannamalai',
      'thiruvallur': 'Tiruvallur',
      'thiruvarur': 'Tiruvarur',
      'tiruppattur': 'Tirupathur',
      'tirupur': 'Tiruppur',
      'ooty': 'Nilgiris',
      'udhagamandalam': 'Nilgiris',
      'the nilgiris': 'Nilgiris',
      'nilgiri': 'Nilgiris',
    };
    if (aliases.containsKey(clean)) return aliases[clean];

    for (final d in tamilNaduDistricts) {
      if (clean.contains(d.toLowerCase()) || d.toLowerCase().contains(clean)) {
        return d;
      }
    }
    return null;
  }
}
