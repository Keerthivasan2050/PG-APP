import 'package:material_ui/material_ui.dart';
import '../../constants/app_colors.dart';

class RentCalculatorScreen extends StatefulWidget {
  const RentCalculatorScreen({super.key});

  @override
  State<RentCalculatorScreen> createState() => _RentCalculatorScreenState();
}

class _RentCalculatorScreenState extends State<RentCalculatorScreen> {
  double _baseRent = 8500;
  double _foodCost = 2500;
  double _acElectricity = 1200;
  double _commute = 1000;
  double _laundryMisc = 600;
  int _depositMonths = 2;

  double get _monthlyTotal =>
      _baseRent + _foodCost + _acElectricity + _commute + _laundryMisc;
  double get _moveInTotal => _monthlyTotal + (_baseRent * _depositMonths);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rent Budget Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.oceanGradient,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Estimated Monthly Budget',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  '₹${_monthlyTotal.round()}/month',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Estimated Move-In (incl. $_depositMonths-month security deposit): ₹${_moveInTotal.round()}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _slider('Monthly PG Rent', _baseRent, 4000, 22000,
              (v) => setState(() => _baseRent = v)),
          _slider('Extra Food / Tiffin', _foodCost, 0, 6000,
              (v) => setState(() => _foodCost = v)),
          _slider('AC / Electricity Charges', _acElectricity, 0, 4000,
              (v) => setState(() => _acElectricity = v)),
          _slider('Daily Commute (Metro/Bus)', _commute, 0, 5000,
              (v) => setState(() => _commute = v)),
          _slider('Laundry & Misc', _laundryMisc, 0, 3000,
              (v) => setState(() => _laundryMisc = v)),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Security Deposit Months',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  DropdownButton<int>(
                    value: _depositMonths,
                    items: [1, 2, 3]
                        .map((m) => DropdownMenuItem(
                              value: m,
                              child: Text('$m month${m > 1 ? 's' : ''}'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _depositMonths = v);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _slider(
    String title,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  '₹${value.round()}',
                  style: const TextStyle(
                    color: AppColors.primaryIndigo,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Slider(
              value: value,
              min: min,
              max: max,
              divisions: ((max - min) / 200).round(),
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
