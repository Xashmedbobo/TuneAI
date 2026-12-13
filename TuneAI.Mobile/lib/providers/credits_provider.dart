import 'package:flutter/material.dart';
import '../models/credit_package.dart';
import '../models/credit_transaction.dart';
import '../services/api_service.dart';

class CreditsProvider extends ChangeNotifier {
  final ApiService _apiService;

  int _balance = 0;
  List<CreditTransactionModel> _transactions = [];
  List<CreditPackage> _packages = [];
  bool _isLoading = false;
  String? _errorMessage;

  CreditsProvider(this._apiService) {
    fetchPackages();
  }

  int get balance => _balance;
  List<CreditTransactionModel> get transactions => _transactions;
  List<CreditPackage> get packages => _packages;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchBalance() async {
    try {
      _balance = await _apiService.getCreditBalance();
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  Future<void> fetchTransactions() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _transactions = await _apiService.getCreditTransactions();
      _balance = await _apiService.getCreditBalance();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchPackages() async {
    try {
      _packages = await _apiService.getCreditPackages();
      _errorMessage = null;
      if (_packages.isEmpty) {
        _packages = _fallbackPackages;
      }
      notifyListeners();
    } catch (e) {
      _packages = _fallbackPackages;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  static final List<CreditPackage> _fallbackPackages = [
    CreditPackage(id: 'pack_starter', name: 'Starter Pack', credits: 10, price: 4.99, currency: 'USD', isPopular: false),
    CreditPackage(id: 'pack_tuner_pro', name: 'Tuner Pro', credits: 30, price: 9.99, currency: 'USD', isPopular: true),
    CreditPackage(id: 'pack_garage_master', name: 'Garage Master', credits: 100, price: 24.99, currency: 'USD', isPopular: false),
  ];

  Future<bool> purchasePackage(
    CreditPackage package, {
    String paymentProvider = 'Simulated',
    String? idempotencyKey,
    String? externalTransactionId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newBalance = await _apiService.purchasePackage(
        package.id,
        paymentProvider: paymentProvider,
        idempotencyKey: idempotencyKey,
        externalTransactionId: externalTransactionId,
      );
      _balance = newBalance;
      await fetchTransactions();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
