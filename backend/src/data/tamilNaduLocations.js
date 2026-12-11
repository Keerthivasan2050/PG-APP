const TAMIL_NADU_DISTRICTS = [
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

const TAMIL_NADU_LOCATIONS = [
  // Ariyalur
  { name: 'Ariyalur', city: 'Ariyalur', district: 'Ariyalur', pincode: '621704', latitude: 11.1401, longitude: 79.0786, isDistrictHQ: true, aliases: [] },
  { name: 'Jayankondam', city: 'Jayankondam', district: 'Ariyalur', pincode: '621802', latitude: 11.2131, longitude: 79.3578, isDistrictHQ: false, aliases: [] },
  { name: 'Sendurai', city: 'Sendurai', district: 'Ariyalur', pincode: '621714', latitude: 11.2535, longitude: 79.1726, isDistrictHQ: false, aliases: [] },

  // Chengalpattu
  { name: 'Chengalpattu', city: 'Chengalpattu', district: 'Chengalpattu', pincode: '603001', latitude: 12.6918, longitude: 79.9756, isDistrictHQ: true, aliases: ['Chingleput'] },
  { name: 'Tambaram', city: 'Tambaram', district: 'Chengalpattu', pincode: '600059', latitude: 12.9249, longitude: 80.1164, isDistrictHQ: false, aliases: ['East Tambaram', 'West Tambaram', 'Chennai'] },
  { name: 'Pallavaram', city: 'Pallavaram', district: 'Chengalpattu', pincode: '600043', latitude: 12.9675, longitude: 80.1491, isDistrictHQ: false, aliases: ['Zamin Pallavaram', 'Chennai'] },
  { name: 'Chromepet', city: 'Chromepet', district: 'Chengalpattu', pincode: '600044', latitude: 12.9516, longitude: 80.1462, isDistrictHQ: false, aliases: ['MIT Chromepet', 'Chennai'] },
  { name: 'Kelambakkam', city: 'Kelambakkam', district: 'Chengalpattu', pincode: '603103', latitude: 12.7897, longitude: 80.2202, isDistrictHQ: false, aliases: ['OMR Kelambakkam'] },
  { name: 'Navalur', city: 'Navalur', district: 'Chengalpattu', pincode: '600130', latitude: 12.8458, longitude: 80.2268, isDistrictHQ: false, aliases: ['SIPCOT OMR', 'OMR'] },
  { name: 'Guduvancheri', city: 'Guduvancheri', district: 'Chengalpattu', pincode: '603202', latitude: 12.8439, longitude: 80.0604, isDistrictHQ: false, aliases: ['Potheri', 'SRM'] },
  { name: 'Maraimalai Nagar', city: 'Maraimalai Nagar', district: 'Chengalpattu', pincode: '603209', latitude: 12.7927, longitude: 80.0252, isDistrictHQ: false, aliases: [] },
  { name: 'Mahabalipuram', city: 'Mahabalipuram', district: 'Chengalpattu', pincode: '603104', latitude: 12.6208, longitude: 80.1945, isDistrictHQ: false, aliases: ['Mamallapuram'] },

  // Chennai
  { name: 'Chennai Central', city: 'Chennai', district: 'Chennai', pincode: '600001', latitude: 13.0827, longitude: 80.2707, isDistrictHQ: true, aliases: ['Chennai', 'Egmore', 'Parrys'] },
  { name: 'Velachery', city: 'Chennai', district: 'Chennai', pincode: '600042', latitude: 12.9759, longitude: 80.2206, isDistrictHQ: false, aliases: ['Vijaya Nagar', 'Tansi Nagar'] },
  { name: 'Guindy', city: 'Chennai', district: 'Chennai', pincode: '600032', latitude: 13.0067, longitude: 80.2209, isDistrictHQ: false, aliases: ['Guindy Industrial Estate'] },
  { name: 'T. Nagar', city: 'Chennai', district: 'Chennai', pincode: '600017', latitude: 13.0418, longitude: 80.2341, isDistrictHQ: false, aliases: ['Thyagaraya Nagar', 'Pondy Bazaar'] },
  { name: 'Anna Nagar', city: 'Chennai', district: 'Chennai', pincode: '600040', latitude: 13.0850, longitude: 80.2090, isDistrictHQ: false, aliases: ['Anna Nagar East', 'Anna Nagar West'] },
  { name: 'Porur', city: 'Chennai', district: 'Chennai', pincode: '600116', latitude: 13.0382, longitude: 80.1588, isDistrictHQ: false, aliases: ['DLF IT Park'] },
  { name: 'Adyar', city: 'Chennai', district: 'Chennai', pincode: '600020', latitude: 13.0012, longitude: 80.2565, isDistrictHQ: false, aliases: ['Gandhi Nagar', 'IIT Madras'] },
  { name: 'Sholinganallur', city: 'Chennai', district: 'Chennai', pincode: '600119', latitude: 12.9010, longitude: 80.2279, isDistrictHQ: false, aliases: ['OMR Sholinganallur'] },
  { name: 'Thoraipakkam', city: 'Chennai', district: 'Chennai', pincode: '600097', latitude: 12.9389, longitude: 80.2358, isDistrictHQ: false, aliases: ['OMR Thoraipakkam'] },
  { name: 'Perungudi', city: 'Chennai', district: 'Chennai', pincode: '600096', latitude: 12.9654, longitude: 80.2415, isDistrictHQ: false, aliases: ['WTC Perungudi'] },
  { name: 'OMR', city: 'Chennai', district: 'Chennai', pincode: '600097', latitude: 12.9156, longitude: 80.2286, isDistrictHQ: false, aliases: ['Karapakkam', 'Old Mahabalipuram Road'] },
  { name: 'Nungambakkam', city: 'Chennai', district: 'Chennai', pincode: '600034', latitude: 13.0569, longitude: 80.2425, isDistrictHQ: false, aliases: [] },
  { name: 'Vadapalani', city: 'Chennai', district: 'Chennai', pincode: '600026', latitude: 13.0500, longitude: 80.2121, isDistrictHQ: false, aliases: [] },
  { name: 'Mylapore', city: 'Chennai', district: 'Chennai', pincode: '600004', latitude: 13.0368, longitude: 80.2676, isDistrictHQ: false, aliases: [] },
  { name: 'Thiruvanmiyur', city: 'Chennai', district: 'Chennai', pincode: '600041', latitude: 12.9830, longitude: 80.2594, isDistrictHQ: false, aliases: ['Tidel Park'] },

  // Coimbatore
  { name: 'Coimbatore', city: 'Coimbatore', district: 'Coimbatore', pincode: '641001', latitude: 11.0168, longitude: 76.9558, isDistrictHQ: true, aliases: ['Kovai', 'Town Hall'] },
  { name: 'RS Puram', city: 'Coimbatore', district: 'Coimbatore', pincode: '641002', latitude: 11.0086, longitude: 76.9502, isDistrictHQ: false, aliases: ['R.S. Puram'] },
  { name: 'Gandhipuram', city: 'Coimbatore', district: 'Coimbatore', pincode: '641012', latitude: 11.0183, longitude: 76.9674, isDistrictHQ: false, aliases: [] },
  { name: 'Peelamedu', city: 'Coimbatore', district: 'Coimbatore', pincode: '641004', latitude: 11.0285, longitude: 77.0028, isDistrictHQ: false, aliases: ['PSG Tech', 'Hopes College'] },
  { name: 'Saravanampatti', city: 'Coimbatore', district: 'Coimbatore', pincode: '641035', latitude: 11.0797, longitude: 76.9997, isDistrictHQ: false, aliases: ['CHIL SEZ IT Park', 'KGISL'] },
  { name: 'Singanallur', city: 'Coimbatore', district: 'Coimbatore', pincode: '641005', latitude: 11.0005, longitude: 77.0281, isDistrictHQ: false, aliases: [] },
  { name: 'Saibaba Colony', city: 'Coimbatore', district: 'Coimbatore', pincode: '641011', latitude: 11.0268, longitude: 76.9438, isDistrictHQ: false, aliases: [] },
  { name: 'Pollachi', city: 'Pollachi', district: 'Coimbatore', pincode: '642001', latitude: 10.6583, longitude: 77.0085, isDistrictHQ: false, aliases: [] },
  { name: 'Mettupalayam', city: 'Mettupalayam', district: 'Coimbatore', pincode: '641301', latitude: 11.2997, longitude: 76.9355, isDistrictHQ: false, aliases: [] },

  // Cuddalore
  { name: 'Cuddalore', city: 'Cuddalore', district: 'Cuddalore', pincode: '607001', latitude: 11.7480, longitude: 79.7714, isDistrictHQ: true, aliases: ['Manjakuppam'] },
  { name: 'Chidambaram', city: 'Chidambaram', district: 'Cuddalore', pincode: '608001', latitude: 11.3982, longitude: 79.6954, isDistrictHQ: false, aliases: ['Annamalai Nagar'] },
  { name: 'Neyveli', city: 'Neyveli', district: 'Cuddalore', pincode: '607801', latitude: 11.5390, longitude: 79.4793, isDistrictHQ: false, aliases: ['Neyveli Township'] },
  { name: 'Panruti', city: 'Panruti', district: 'Cuddalore', pincode: '607106', latitude: 11.7736, longitude: 79.5529, isDistrictHQ: false, aliases: [] },
  { name: 'Vriddhachalam', city: 'Vriddhachalam', district: 'Cuddalore', pincode: '606001', latitude: 11.5197, longitude: 79.3257, isDistrictHQ: false, aliases: [] },

  // Dharmapuri
  { name: 'Dharmapuri', city: 'Dharmapuri', district: 'Dharmapuri', pincode: '636701', latitude: 12.1211, longitude: 78.1582, isDistrictHQ: true, aliases: [] },
  { name: 'Harur', city: 'Harur', district: 'Dharmapuri', pincode: '636903', latitude: 12.0545, longitude: 78.4836, isDistrictHQ: false, aliases: [] },
  { name: 'Palacode', city: 'Palacode', district: 'Dharmapuri', pincode: '636808', latitude: 12.3075, longitude: 78.0819, isDistrictHQ: false, aliases: [] },

  // Dindigul
  { name: 'Dindigul', city: 'Dindigul', district: 'Dindigul', pincode: '624001', latitude: 10.3624, longitude: 77.9695, isDistrictHQ: true, aliases: ['Gandhigram'] },
  { name: 'Kodaikanal', city: 'Kodaikanal', district: 'Dindigul', pincode: '624101', latitude: 10.2381, longitude: 77.4892, isDistrictHQ: false, aliases: [] },
  { name: 'Palani', city: 'Palani', district: 'Dindigul', pincode: '624601', latitude: 10.4489, longitude: 77.5209, isDistrictHQ: false, aliases: [] },
  { name: 'Oddanchatram', city: 'Oddanchatram', district: 'Dindigul', pincode: '624619', latitude: 10.4882, longitude: 77.7521, isDistrictHQ: false, aliases: [] },

  // Erode
  { name: 'Erode', city: 'Erode', district: 'Erode', pincode: '638001', latitude: 11.3410, longitude: 77.7172, isDistrictHQ: true, aliases: ['Sampath Nagar'] },
  { name: 'Perundurai', city: 'Perundurai', district: 'Erode', pincode: '638052', latitude: 11.2756, longitude: 77.5871, isDistrictHQ: false, aliases: ['SIPCOT Perundurai'] },
  { name: 'Gobichettipalayam', city: 'Gobichettipalayam', district: 'Erode', pincode: '638452', latitude: 11.4547, longitude: 77.4384, isDistrictHQ: false, aliases: ['Gobi'] },
  { name: 'Bhavani', city: 'Bhavani', district: 'Erode', pincode: '638301', latitude: 11.4488, longitude: 77.6844, isDistrictHQ: false, aliases: [] },
  { name: 'Sathyamangalam', city: 'Sathyamangalam', district: 'Erode', pincode: '638401', latitude: 11.5050, longitude: 77.2398, isDistrictHQ: false, aliases: [] },

  // Kallakurichi
  { name: 'Kallakurichi', city: 'Kallakurichi', district: 'Kallakurichi', pincode: '606202', latitude: 11.7384, longitude: 78.9639, isDistrictHQ: true, aliases: [] },
  { name: 'Ulundurpet', city: 'Ulundurpet', district: 'Kallakurichi', pincode: '606107', latitude: 11.6904, longitude: 79.2903, isDistrictHQ: false, aliases: [] },
  { name: 'Tirukoilur', city: 'Tirukoilur', district: 'Kallakurichi', pincode: '605757', latitude: 11.9669, longitude: 79.2025, isDistrictHQ: false, aliases: [] },

  // Kanchipuram
  { name: 'Kanchipuram', city: 'Kanchipuram', district: 'Kanchipuram', pincode: '631501', latitude: 12.8342, longitude: 79.7036, isDistrictHQ: true, aliases: ['Kancheepuram'] },
  { name: 'Sriperumbudur', city: 'Sriperumbudur', district: 'Kanchipuram', pincode: '602105', latitude: 12.9674, longitude: 79.9419, isDistrictHQ: false, aliases: [] },
  { name: 'Oragadam', city: 'Oragadam', district: 'Kanchipuram', pincode: '602105', latitude: 12.8337, longitude: 79.9510, isDistrictHQ: false, aliases: ['SIPCOT Oragadam'] },
  { name: 'Walajabad', city: 'Walajabad', district: 'Kanchipuram', pincode: '631605', latitude: 12.7931, longitude: 79.8214, isDistrictHQ: false, aliases: [] },

  // Karur
  { name: 'Karur', city: 'Karur', district: 'Karur', pincode: '639001', latitude: 10.9601, longitude: 78.0766, isDistrictHQ: true, aliases: ['Vengamedu'] },
  { name: 'Thanthonimalai', city: 'Karur', district: 'Karur', pincode: '639005', latitude: 10.9355, longitude: 78.0938, isDistrictHQ: false, aliases: [] },
  { name: 'Kulithalai', city: 'Kulithalai', district: 'Karur', pincode: '639104', latitude: 10.9333, longitude: 78.4167, isDistrictHQ: false, aliases: [] },

  // Krishnagiri
  { name: 'Krishnagiri', city: 'Krishnagiri', district: 'Krishnagiri', pincode: '635001', latitude: 12.5186, longitude: 78.2137, isDistrictHQ: true, aliases: [] },
  { name: 'Hosur', city: 'Hosur', district: 'Krishnagiri', pincode: '635109', latitude: 12.7409, longitude: 77.8253, isDistrictHQ: false, aliases: ['Bagalur Road'] },
  { name: 'SIPCOT Hosur', city: 'Hosur', district: 'Krishnagiri', pincode: '635126', latitude: 12.7580, longitude: 77.8015, isDistrictHQ: false, aliases: ['Mookandapalli'] },
  { name: 'Denkanikottai', city: 'Denkanikottai', district: 'Krishnagiri', pincode: '635107', latitude: 12.5276, longitude: 77.7867, isDistrictHQ: false, aliases: [] },

  // Madurai
  { name: 'Madurai', city: 'Madurai', district: 'Madurai', pincode: '625001', latitude: 9.9252, longitude: 78.1198, isDistrictHQ: true, aliases: ['Periyar Bus Stand', 'Simmakkal'] },
  { name: 'Anna Nagar Madurai', city: 'Madurai', district: 'Madurai', pincode: '625020', latitude: 9.9219, longitude: 78.1492, isDistrictHQ: false, aliases: ['Anna Nagar'] },
  { name: 'KK Nagar Madurai', city: 'Madurai', district: 'Madurai', pincode: '625020', latitude: 9.9352, longitude: 78.1449, isDistrictHQ: false, aliases: ['K.K. Nagar'] },
  { name: 'Mattuthavani', city: 'Madurai', district: 'Madurai', pincode: '625007', latitude: 9.9441, longitude: 78.1583, isDistrictHQ: false, aliases: ['MGR Bus Stand'] },
  { name: 'SS Colony', city: 'Madurai', district: 'Madurai', pincode: '625016', latitude: 9.9182, longitude: 78.1008, isDistrictHQ: false, aliases: ['Kalavasal'] },
  { name: 'Thiruparankundram', city: 'Madurai', district: 'Madurai', pincode: '625005', latitude: 9.8820, longitude: 78.0715, isDistrictHQ: false, aliases: ['TCE Madurai'] },
  { name: 'Thirumangalam', city: 'Thirumangalam', district: 'Madurai', pincode: '625706', latitude: 9.8240, longitude: 77.9866, isDistrictHQ: false, aliases: [] },

  // Mayiladuthurai
  { name: 'Mayiladuthurai', city: 'Mayiladuthurai', district: 'Mayiladuthurai', pincode: '609001', latitude: 11.1018, longitude: 79.6524, isDistrictHQ: true, aliases: ['Mayavaram'] },
  { name: 'Sirkazhi', city: 'Sirkazhi', district: 'Mayiladuthurai', pincode: '609110', latitude: 11.2400, longitude: 79.7336, isDistrictHQ: false, aliases: [] },
  { name: 'Tarangambadi', city: 'Tarangambadi', district: 'Mayiladuthurai', pincode: '609313', latitude: 11.0285, longitude: 79.8529, isDistrictHQ: false, aliases: ['Tranquebar'] },

  // Nagapattinam
  { name: 'Nagapattinam', city: 'Nagapattinam', district: 'Nagapattinam', pincode: '611001', latitude: 10.7672, longitude: 79.8449, isDistrictHQ: true, aliases: [] },
  { name: 'Velankanni', city: 'Velankanni', district: 'Nagapattinam', pincode: '611111', latitude: 10.6819, longitude: 79.8437, isDistrictHQ: false, aliases: [] },
  { name: 'Vedaranyam', city: 'Vedaranyam', district: 'Nagapattinam', pincode: '614810', latitude: 10.3712, longitude: 79.8510, isDistrictHQ: false, aliases: [] },

  // Namakkal
  { name: 'Namakkal', city: 'Namakkal', district: 'Namakkal', pincode: '637001', latitude: 11.2189, longitude: 78.1674, isDistrictHQ: true, aliases: [] },
  { name: 'Tiruchengode', city: 'Tiruchengode', district: 'Namakkal', pincode: '637211', latitude: 11.3788, longitude: 77.8932, isDistrictHQ: false, aliases: [] },
  { name: 'Rasipuram', city: 'Rasipuram', district: 'Namakkal', pincode: '637408', latitude: 11.4628, longitude: 78.1856, isDistrictHQ: false, aliases: [] },
  { name: 'Kumarapalayam', city: 'Kumarapalayam', district: 'Namakkal', pincode: '638183', latitude: 11.4443, longitude: 77.7056, isDistrictHQ: false, aliases: [] },

  // Nilgiris
  { name: 'Ooty', city: 'Udhagamandalam', district: 'Nilgiris', pincode: '643001', latitude: 11.4102, longitude: 76.6950, isDistrictHQ: true, aliases: ['Udhagamandalam', 'Nilgiris'] },
  { name: 'Coonoor', city: 'Coonoor', district: 'Nilgiris', pincode: '643101', latitude: 11.3530, longitude: 76.7959, isDistrictHQ: false, aliases: [] },
  { name: 'Kotagiri', city: 'Kotagiri', district: 'Nilgiris', pincode: '643217', latitude: 11.4216, longitude: 76.8606, isDistrictHQ: false, aliases: [] },
  { name: 'Gudalur', city: 'Gudalur', district: 'Nilgiris', pincode: '643212', latitude: 11.5030, longitude: 76.4917, isDistrictHQ: false, aliases: [] },

  // Perambalur
  { name: 'Perambalur', city: 'Perambalur', district: 'Perambalur', pincode: '621212', latitude: 11.2342, longitude: 78.8807, isDistrictHQ: true, aliases: [] },
  { name: 'Veppanthattai', city: 'Veppanthattai', district: 'Perambalur', pincode: '621116', latitude: 11.3444, longitude: 78.7972, isDistrictHQ: false, aliases: [] },

  // Pudukkottai
  { name: 'Pudukkottai', city: 'Pudukkottai', district: 'Pudukkottai', pincode: '622001', latitude: 10.3797, longitude: 78.8208, isDistrictHQ: true, aliases: ['Pudukottai'] },
  { name: 'Aranthangi', city: 'Aranthangi', district: 'Pudukkottai', pincode: '614616', latitude: 10.1714, longitude: 78.9967, isDistrictHQ: false, aliases: [] },

  // Ramanathapuram
  { name: 'Ramanathapuram', city: 'Ramanathapuram', district: 'Ramanathapuram', pincode: '623501', latitude: 9.3639, longitude: 78.8395, isDistrictHQ: true, aliases: ['Ramnad'] },
  { name: 'Rameswaram', city: 'Rameswaram', district: 'Ramanathapuram', pincode: '623526', latitude: 9.2876, longitude: 79.3129, isDistrictHQ: false, aliases: [] },
  { name: 'Paramakudi', city: 'Paramakudi', district: 'Ramanathapuram', pincode: '623707', latitude: 9.5469, longitude: 78.5900, isDistrictHQ: false, aliases: [] },

  // Ranipet
  { name: 'Ranipet', city: 'Ranipet', district: 'Ranipet', pincode: '632401', latitude: 12.9277, longitude: 79.3330, isDistrictHQ: true, aliases: ['SIPCOT Ranipet'] },
  { name: 'Arcot', city: 'Arcot', district: 'Ranipet', pincode: '632503', latitude: 12.9056, longitude: 79.3190, isDistrictHQ: false, aliases: [] },
  { name: 'Walajapet', city: 'Walajapet', district: 'Ranipet', pincode: '632513', latitude: 12.9283, longitude: 79.3688, isDistrictHQ: false, aliases: [] },
  { name: 'Arakkonam', city: 'Arakkonam', district: 'Ranipet', pincode: '631001', latitude: 13.0816, longitude: 79.6705, isDistrictHQ: false, aliases: [] },

  // Salem
  { name: 'Salem', city: 'Salem', district: 'Salem', pincode: '636001', latitude: 11.6643, longitude: 78.1460, isDistrictHQ: true, aliases: ['Five Roads', 'New Bus Stand'] },
  { name: 'Fairlands', city: 'Salem', district: 'Salem', pincode: '636016', latitude: 11.6761, longitude: 78.1465, isDistrictHQ: false, aliases: ['Alagapuram'] },
  { name: 'Hasthampatti', city: 'Salem', district: 'Salem', pincode: '636007', latitude: 11.6788, longitude: 78.1636, isDistrictHQ: false, aliases: [] },
  { name: 'Suramangalam', city: 'Salem', district: 'Salem', pincode: '636005', latitude: 11.6699, longitude: 78.1173, isDistrictHQ: false, aliases: ['Salem Junction'] },
  { name: 'Ammapet', city: 'Salem', district: 'Salem', pincode: '636003', latitude: 11.6531, longitude: 78.1870, isDistrictHQ: false, aliases: [] },
  { name: 'Attur', city: 'Attur', district: 'Salem', pincode: '636102', latitude: 11.5944, longitude: 78.6003, isDistrictHQ: false, aliases: [] },
  { name: 'Mettur', city: 'Mettur', district: 'Salem', pincode: '636401', latitude: 11.7863, longitude: 77.8007, isDistrictHQ: false, aliases: [] },
  { name: 'Yercaud', city: 'Yercaud', district: 'Salem', pincode: '636601', latitude: 11.7748, longitude: 78.2097, isDistrictHQ: false, aliases: [] },

  // Sivaganga
  { name: 'Sivaganga', city: 'Sivaganga', district: 'Sivaganga', pincode: '630561', latitude: 9.8433, longitude: 78.4809, isDistrictHQ: true, aliases: ['Sivagangai'] },
  { name: 'Karaikudi', city: 'Karaikudi', district: 'Sivaganga', pincode: '630001', latitude: 10.0735, longitude: 78.7732, isDistrictHQ: false, aliases: ['Alagappa University'] },
  { name: 'Devakottai', city: 'Devakottai', district: 'Sivaganga', pincode: '630302', latitude: 9.9469, longitude: 78.8207, isDistrictHQ: false, aliases: [] },

  // Tenkasi
  { name: 'Tenkasi', city: 'Tenkasi', district: 'Tenkasi', pincode: '627811', latitude: 8.9590, longitude: 77.3152, isDistrictHQ: true, aliases: [] },
  { name: 'Courtallam', city: 'Courtallam', district: 'Tenkasi', pincode: '627802', latitude: 8.9341, longitude: 77.2778, isDistrictHQ: false, aliases: ['Kutralam'] },
  { name: 'Sankarankovil', city: 'Sankarankovil', district: 'Tenkasi', pincode: '627756', latitude: 9.1726, longitude: 77.5419, isDistrictHQ: false, aliases: [] },

  // Thanjavur
  { name: 'Thanjavur', city: 'Thanjavur', district: 'Thanjavur', pincode: '613001', latitude: 10.7870, longitude: 79.1378, isDistrictHQ: true, aliases: ['Tanjore', 'Medical College Road'] },
  { name: 'Kumbakonam', city: 'Kumbakonam', district: 'Thanjavur', pincode: '612001', latitude: 10.9602, longitude: 79.3845, isDistrictHQ: false, aliases: [] },
  { name: 'Vallam', city: 'Vallam', district: 'Thanjavur', pincode: '613403', latitude: 10.7224, longitude: 79.0641, isDistrictHQ: false, aliases: ['SASTRA'] },
  { name: 'Pattukkottai', city: 'Pattukkottai', district: 'Thanjavur', pincode: '614601', latitude: 10.4271, longitude: 79.3193, isDistrictHQ: false, aliases: [] },

  // Theni
  { name: 'Theni', city: 'Theni', district: 'Theni', pincode: '625531', latitude: 10.0104, longitude: 77.4768, isDistrictHQ: true, aliases: ['Allinagaram'] },
  { name: 'Bodinayakanur', city: 'Bodinayakanur', district: 'Theni', pincode: '625513', latitude: 10.0108, longitude: 77.3497, isDistrictHQ: false, aliases: ['Bodi'] },
  { name: 'Periyakulam', city: 'Periyakulam', district: 'Theni', pincode: '625601', latitude: 10.1235, longitude: 77.5477, isDistrictHQ: false, aliases: [] },
  { name: 'Cumbum', city: 'Cumbum', district: 'Theni', pincode: '625516', latitude: 9.7393, longitude: 77.2848, isDistrictHQ: false, aliases: [] },

  // Thoothukudi
  { name: 'Thoothukudi', city: 'Thoothukudi', district: 'Thoothukudi', pincode: '628001', latitude: 8.7642, longitude: 78.1348, isDistrictHQ: true, aliases: ['Tuticorin'] },
  { name: 'Kovilpatti', city: 'Kovilpatti', district: 'Thoothukudi', pincode: '628501', latitude: 9.1723, longitude: 77.8696, isDistrictHQ: false, aliases: [] },
  { name: 'Tiruchendur', city: 'Tiruchendur', district: 'Thoothukudi', pincode: '628215', latitude: 8.4945, longitude: 78.1180, isDistrictHQ: false, aliases: [] },

  // Tiruchirappalli
  { name: 'Tiruchirappalli', city: 'Tiruchirappalli', district: 'Tiruchirappalli', pincode: '620001', latitude: 10.7905, longitude: 78.7047, isDistrictHQ: true, aliases: ['Trichy', 'Central Bus Stand'] },
  { name: 'Thillai Nagar', city: 'Tiruchirappalli', district: 'Tiruchirappalli', pincode: '620018', latitude: 10.8241, longitude: 78.6838, isDistrictHQ: false, aliases: ['Trichy Thillai Nagar'] },
  { name: 'Srirangam', city: 'Tiruchirappalli', district: 'Tiruchirappalli', pincode: '620006', latitude: 10.8626, longitude: 78.6932, isDistrictHQ: false, aliases: [] },
  { name: 'KK Nagar Trichy', city: 'Tiruchirappalli', district: 'Tiruchirappalli', pincode: '620021', latitude: 10.7689, longitude: 78.6780, isDistrictHQ: false, aliases: ['K.K. Nagar'] },
  { name: 'Thuvakudi', city: 'Tiruchirappalli', district: 'Tiruchirappalli', pincode: '620015', latitude: 10.7589, longitude: 78.8132, isDistrictHQ: false, aliases: ['NIT Trichy', 'BHEL'] },
  { name: 'Cantonment Trichy', city: 'Tiruchirappalli', district: 'Tiruchirappalli', pincode: '620001', latitude: 10.8050, longitude: 78.6856, isDistrictHQ: false, aliases: [] },

  // Tirunelveli
  { name: 'Tirunelveli', city: 'Tirunelveli', district: 'Tirunelveli', pincode: '627001', latitude: 8.7139, longitude: 77.7567, isDistrictHQ: true, aliases: ['Nellai'] },
  { name: 'Palayamkottai', city: 'Tirunelveli', district: 'Tirunelveli', pincode: '627002', latitude: 8.7240, longitude: 77.7376, isDistrictHQ: false, aliases: [] },
  { name: 'Vannarpettai', city: 'Tirunelveli', district: 'Tirunelveli', pincode: '627003', latitude: 8.7294, longitude: 77.7212, isDistrictHQ: false, aliases: [] },
  { name: 'Ambasamudram', city: 'Ambasamudram', district: 'Tirunelveli', pincode: '627401', latitude: 8.7073, longitude: 77.4549, isDistrictHQ: false, aliases: [] },

  // Tirupathur
  { name: 'Tirupathur', city: 'Tirupathur', district: 'Tirupathur', pincode: '635601', latitude: 12.4950, longitude: 78.5678, isDistrictHQ: true, aliases: ['Tiruppattur'] },
  { name: 'Ambur', city: 'Ambur', district: 'Tirupathur', pincode: '635802', latitude: 12.7903, longitude: 78.7167, isDistrictHQ: false, aliases: [] },
  { name: 'Vaniyambadi', city: 'Vaniyambadi', district: 'Tirupathur', pincode: '635751', latitude: 12.6819, longitude: 78.6203, isDistrictHQ: false, aliases: [] },

  // Tiruppur
  { name: 'Tiruppur', city: 'Tiruppur', district: 'Tiruppur', pincode: '641601', latitude: 11.1085, longitude: 77.3411, isDistrictHQ: true, aliases: ['Tirupur'] },
  { name: 'Avinashi', city: 'Avinashi', district: 'Tiruppur', pincode: '641654', latitude: 11.1924, longitude: 77.2686, isDistrictHQ: false, aliases: [] },
  { name: 'Palladam', city: 'Palladam', district: 'Tiruppur', pincode: '641664', latitude: 10.9912, longitude: 77.2865, isDistrictHQ: false, aliases: [] },
  { name: 'Udumalaipettai', city: 'Udumalaipettai', district: 'Tiruppur', pincode: '642126', latitude: 10.5880, longitude: 77.2478, isDistrictHQ: false, aliases: ['Udumalpet'] },

  // Tiruvallur
  { name: 'Tiruvallur', city: 'Tiruvallur', district: 'Tiruvallur', pincode: '602001', latitude: 13.1431, longitude: 79.9089, isDistrictHQ: true, aliases: ['Thiruvallur'] },
  { name: 'Avadi', city: 'Avadi', district: 'Tiruvallur', pincode: '600054', latitude: 13.1067, longitude: 80.0970, isDistrictHQ: false, aliases: [] },
  { name: 'Ambattur', city: 'Chennai', district: 'Tiruvallur', pincode: '600053', latitude: 13.1143, longitude: 80.1548, isDistrictHQ: false, aliases: ['Ambattur Industrial Estate'] },
  { name: 'Poonamallee', city: 'Chennai', district: 'Tiruvallur', pincode: '600056', latitude: 13.0473, longitude: 80.0945, isDistrictHQ: false, aliases: [] },
  { name: 'Red Hills', city: 'Red Hills', district: 'Tiruvallur', pincode: '600052', latitude: 13.1904, longitude: 80.1846, isDistrictHQ: false, aliases: [] },

  // Tiruvannamalai
  { name: 'Tiruvannamalai', city: 'Tiruvannamalai', district: 'Tiruvannamalai', pincode: '606601', latitude: 12.2253, longitude: 79.0747, isDistrictHQ: true, aliases: ['Thiruvannamalai'] },
  { name: 'Arni', city: 'Arni', district: 'Tiruvannamalai', pincode: '632301', latitude: 12.6699, longitude: 79.2856, isDistrictHQ: false, aliases: ['Arani'] },
  { name: 'Polur', city: 'Polur', district: 'Tiruvannamalai', pincode: '606803', latitude: 12.5122, longitude: 79.1243, isDistrictHQ: false, aliases: [] },

  // Tiruvarur
  { name: 'Tiruvarur', city: 'Tiruvarur', district: 'Tiruvarur', pincode: '610001', latitude: 10.7726, longitude: 79.6368, isDistrictHQ: true, aliases: ['Thiruvarur'] },
  { name: 'Mannargudi', city: 'Mannargudi', district: 'Tiruvarur', pincode: '614001', latitude: 10.6656, longitude: 79.4508, isDistrictHQ: false, aliases: [] },
  { name: 'Thiruthuraipoondi', city: 'Thiruthuraipoondi', district: 'Tiruvarur', pincode: '614713', latitude: 10.5262, longitude: 79.6365, isDistrictHQ: false, aliases: [] },

  // Vellore
  { name: 'Vellore', city: 'Vellore', district: 'Vellore', pincode: '632001', latitude: 12.9165, longitude: 79.1325, isDistrictHQ: true, aliases: ['CMC Vellore'] },
  { name: 'Katpadi', city: 'Vellore', district: 'Vellore', pincode: '632014', latitude: 12.9692, longitude: 79.1559, isDistrictHQ: false, aliases: ['VIT Vellore'] },
  { name: 'Sathuvachari', city: 'Vellore', district: 'Vellore', pincode: '632009', latitude: 12.9317, longitude: 79.1642, isDistrictHQ: false, aliases: [] },
  { name: 'Gudiyatham', city: 'Gudiyatham', district: 'Vellore', pincode: '632602', latitude: 12.9446, longitude: 78.8732, isDistrictHQ: false, aliases: [] },

  // Viluppuram
  { name: 'Viluppuram', city: 'Viluppuram', district: 'Viluppuram', pincode: '605602', latitude: 11.9401, longitude: 79.4861, isDistrictHQ: true, aliases: ['Villupuram'] },
  { name: 'Tindivanam', city: 'Tindivanam', district: 'Viluppuram', pincode: '604001', latitude: 12.2353, longitude: 79.6531, isDistrictHQ: false, aliases: [] },
  { name: 'Gingee', city: 'Gingee', district: 'Viluppuram', pincode: '604202', latitude: 12.2535, longitude: 79.4173, isDistrictHQ: false, aliases: [] },

  // Virudhunagar
  { name: 'Virudhunagar', city: 'Virudhunagar', district: 'Virudhunagar', pincode: '626001', latitude: 9.5872, longitude: 77.9514, isDistrictHQ: true, aliases: [] },
  { name: 'Sivakasi', city: 'Sivakasi', district: 'Virudhunagar', pincode: '626123', latitude: 9.4533, longitude: 77.8024, isDistrictHQ: false, aliases: [] },
  { name: 'Rajapalayam', city: 'Rajapalayam', district: 'Virudhunagar', pincode: '626117', latitude: 9.4515, longitude: 77.5543, isDistrictHQ: false, aliases: [] },
  { name: 'Aruppukkottai', city: 'Aruppukkottai', district: 'Virudhunagar', pincode: '626101', latitude: 9.5097, longitude: 78.0968, isDistrictHQ: false, aliases: [] },

  // Kanniyakumari
  { name: 'Nagercoil', city: 'Nagercoil', district: 'Kanniyakumari', pincode: '629001', latitude: 8.1833, longitude: 77.4119, isDistrictHQ: true, aliases: ['Kanyakumari HQ', 'Vadasery'] },
  { name: 'Kanniyakumari', city: 'Kanniyakumari', district: 'Kanniyakumari', pincode: '629702', latitude: 8.0883, longitude: 77.5385, isDistrictHQ: false, aliases: ['Kanyakumari', 'Cape Comorin'] },
  { name: 'Marthandam', city: 'Marthandam', district: 'Kanniyakumari', pincode: '629165', latitude: 8.3081, longitude: 77.2248, isDistrictHQ: false, aliases: [] },
  { name: 'Colachel', city: 'Colachel', district: 'Kanniyakumari', pincode: '629251', latitude: 8.1779, longitude: 77.2564, isDistrictHQ: false, aliases: [] },
];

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

function searchTamilNaduLocations(query = '', districtFilter = '') {
  const q = String(query || '').trim().toLowerCase();
  const dist = String(districtFilter || '').trim().toLowerCase();

  let list = TAMIL_NADU_LOCATIONS;
  if (dist) {
    list = list.filter((loc) => loc.district.toLowerCase() === dist);
  }
  if (!q) {
    return list.slice(0, 50);
  }

  return list
    .map((loc) => {
      const nameL = loc.name.toLowerCase();
      const cityL = loc.city.toLowerCase();
      const distL = loc.district.toLowerCase();
      const pinL = loc.pincode.toLowerCase();
      const aliasesL = (loc.aliases || []).map((a) => a.toLowerCase());

      let score = 0;
      if (pinL === q) score = 100;
      else if (pinL.startsWith(q)) score = 90;
      else if (nameL === q || cityL === q || distL === q) score = 95;
      else if (nameL.startsWith(q)) score = 85;
      else if (cityL.startsWith(q) || distL.startsWith(q)) score = 80;
      else if (aliasesL.some((a) => a.startsWith(q))) score = 75;
      else if (
        nameL.includes(q) ||
        cityL.includes(q) ||
        distL.includes(q) ||
        aliasesL.some((a) => a.includes(q))
      ) {
        score = 60;
      }
      return { loc, score };
    })
    .filter((item) => item.score > 0)
    .sort((a, b) => b.score - a.score || (b.loc.isDistrictHQ ? 1 : 0) - (a.loc.isDistrictHQ ? 1 : 0))
    .map((item) => item.loc);
}

function findNearestTamilNaduLocation(lat, lng, maxDistanceKm = 60) {
  let best = null;
  let bestDist = Number.POSITIVE_INFINITY;
  for (const loc of TAMIL_NADU_LOCATIONS) {
    const d = haversineKm(lat, lng, loc.latitude, loc.longitude);
    if (d < bestDist) {
      bestDist = d;
      best = loc;
    }
  }
  if (!best || bestDist > maxDistanceKm) {
    return null;
  }
  return {
    ...best,
    state: 'Tamil Nadu',
    distanceKm: Number(bestDist.toFixed(2)),
  };
}

function normalizeDistrictName(raw) {
  const clean = String(raw || '').trim().toLowerCase();
  if (!clean) return '';
  const direct = TAMIL_NADU_DISTRICTS.find((d) => d.toLowerCase() === clean);
  if (direct) return direct;

  const aliasMap = {
    trichy: 'Tiruchirappalli',
    tiruchy: 'Tiruchirappalli',
    tuticorin: 'Thoothukudi',
    kanyakumari: 'Kanniyakumari',
    kancheepuram: 'Kanchipuram',
    villupuram: 'Viluppuram',
    sivagangai: 'Sivaganga',
    thiruvannamalai: 'Tiruvannamalai',
    thiruvallur: 'Tiruvallur',
    thiruvarur: 'Tiruvarur',
    tiruppattur: 'Tirupathur',
    tirupur: 'Tiruppur',
    ooty: 'Nilgiris',
    udhagamandalam: 'Nilgiris',
    'the nilgiris': 'Nilgiris',
  };
  if (aliasMap[clean]) return aliasMap[clean];

  const partial = TAMIL_NADU_DISTRICTS.find(
    (d) => clean.includes(d.toLowerCase()) || d.toLowerCase().includes(clean)
  );
  return partial || '';
}

module.exports = {
  TAMIL_NADU_DISTRICTS,
  TAMIL_NADU_LOCATIONS,
  searchTamilNaduLocations,
  findNearestTamilNaduLocation,
  normalizeDistrictName,
};
