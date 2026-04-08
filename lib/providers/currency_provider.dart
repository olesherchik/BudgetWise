import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:async'; // timer
//import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class CurrencyProvider with ChangeNotifier {
  String _selectedCurrency = 'RM';
  Map<String, double> _rates = {}; 
  bool _isLoading = true;
  Timer? _timer; 

  // currency api
  final Map<String, String> _currencyCodes = {
    'RM': 'MYR',   
    '฿': 'THB',    
    'Rp': 'IDR',   
    'S\$': 'SGD',  
    '₸': 'KZT',    
    '\$': 'USD',   
    '€': 'EUR',   
  };

  // currency name 
  final Map<String, String> currencyNames = {
    'RM': 'Malaysian Ringgit',
    '฿': 'Thai Baht',
    'Rp': 'Indonesian Rupiah',
    'S\$': 'Singapore Dollar',
    '₸': 'Kazakhstani Tenge',
    '\$': 'US Dollar',
    '€': 'Euro',  
  };

  CurrencyProvider() {
    _loadCurrency();
    _fetchLiveRates(); 
    
    _timer = Timer.periodic(const Duration(minutes: 10), (timer) {
      _fetchLiveRates();
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); 
    super.dispose();
  }

  List<String> get availableCurrencies => _currencyCodes.keys.toList();
  String get symbol => _selectedCurrency;
  String get fullName => currencyNames[_selectedCurrency] ?? '';
  bool get isLoading => _isLoading;
  Map<String, double> get rates => _rates;

  Future<void> _fetchLiveRates() async {
    try {
      final url = Uri.parse('https://api.exchangerate-api.com/v4/latest/MYR');
      
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final data = await compute(jsonDecode, response.body);
        
        final ratesData = data['rates'] as Map<String, dynamic>;
        final Map<String, double> parsedRates = {};
        
        ratesData.forEach((key, value) {
          parsedRates[key] = (value as num).toDouble(); // all to double
        });
        
        _rates = parsedRates;
        _isLoading = false;
        
        notifyListeners();
        print('Live rates updated smoothly in background!'); 
      }
    } catch (e) {
      print('Rate update failed (probably offline): $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  double convert(double amountInMYR) {
    if (_rates.isEmpty || _selectedCurrency == 'RM') return amountInMYR;
    String code = _currencyCodes[_selectedCurrency]!;
    double rate = _rates[code] ?? 1.0;
    return amountInMYR * rate;
  }

  double convertToMYR(double enteredAmount) {
    if (_rates.isEmpty || _selectedCurrency == 'RM') return enteredAmount;
    String code = _currencyCodes[_selectedCurrency]!;
    double rate = _rates[code] ?? 1.0;
    return enteredAmount / rate;
  }

  void setCurrency(String currency) async {
    _selectedCurrency = currency;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selectedCurrency', currency);
  }

  Future<void> _loadCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedCurrency = prefs.getString('selectedCurrency') ?? 'RM';
    notifyListeners();
  }
}