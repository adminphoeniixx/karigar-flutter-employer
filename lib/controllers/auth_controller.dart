import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_exception.dart';
import '../core/business_name.dart';
import '../models/api_models.dart';
import '../services/employer_api_service.dart';
import 'base_controller.dart';

class AuthController extends BaseController {
  AuthController(this.api);
  final EmployerApiService api;

  bool get authenticated => api.client.isAuthenticated;
  Json? user;

  /// The last user the server described, kept on the phone: a start with no
  /// (or a slow) internet still knows whether sign-up was finished.
  static const _userKey = 'employer_user';

  Future<void> _remember() async {
    final preferences = await SharedPreferences.getInstance();
    final current = user;
    if (current == null) {
      await preferences.remove(_userKey);
    } else {
      await preferences.setString(_userKey, jsonEncode(current));
    }
  }

  Future<Json?> _remembered() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_userKey);
      return raw == null ? null : Map<String, dynamic>.from(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  /// Sign-up was finished on this phone.
  Future<void> signupFinished(
    String hiringAs, {
    String company = '',
    String legal = '',
  }) => profileSaved({
    'hiring_as': hiringAs,
    'kyc_needed': false,
    if (company.isNotEmpty) 'company_name': company,
    if (legal.isNotEmpty) 'legal_name': legal,
  });

  /// Profile answers the server just accepted, so an offline start does not
  /// ask for them again.
  Future<void> profileSaved(Map<String, dynamic> values) async {
    if (user == null) return;
    user = {...user!, ...values};
    await _remember();
  }

  Future<bool> sendOtp(String phone) async =>
      await run(() => api.sendOtp(phone)) != null;

  Future<Json?> verifyOtp(String phone, String otp) => run(() async {
    final response = await api.verifyOtp(phone, otp);
    final token = response['token']?.toString();
    await api.client.setToken(token);
    user = response['user'] is Map
        ? Map<String, dynamic>.from(response['user'])
        : null;
    await _remember();
    return response;
  });

  /// Restores the saved session on app start. Only a 401 (the server no
  /// longer accepts the token) signs the user out. No internet, a slow or
  /// failing server keep the session: the screens retry their own calls, and
  /// signing out there would make an offline user log in again.
  Future<bool> restore() async {
    await api.client.initialize();
    if (!authenticated) return false;
    try {
      final response = await api.me().timeout(const Duration(seconds: 10));
      user = response['user'] is Map
          ? Map<String, dynamic>.from(response['user'])
          : null;
      await _remember();
    } on ApiException catch (exception) {
      if (exception.statusCode == 401) {
        await api.client.setToken(null);
        user = null;
        await _remember();
        notifyListeners();
        return false;
      }
      user = await _remembered();
    } catch (_) {
      // Timeout or anything unexpected: keep the session.
      user = await _remembered();
    }
    notifyListeners();
    return true;
  }

  /// Runs before the server logout, while the API still accepts this login
  /// (the app removes this phone's push token here).
  Future<void> Function()? beforeLogout;

  Future<void> logout() async {
    try {
      await beforeLogout?.call();
    } catch (_) {
      // Signing out must never fail because of this.
    }
    await run(api.logout);
    await api.client.setToken(null);
    clearSession();
  }

  /// Clears local authentication after the server has already deleted the
  /// account. This deliberately does not call the logout endpoint.
  void clearSession() {
    user = null;
    unawaited(_remember());
    notifyListeners();
  }
}

/// Whether this employer still has to finish sign-up. The server's
/// `kyc_needed` is true until the documents are sent, `hiring_as` is set once
/// sign-up is saved; builds of the
/// server without it fall back to "no company name", which is wrong for an
/// individual (they have none) and kept sending them back to sign-up.
bool employerNeedsRegistration(Map<String, dynamic>? user) {
  if (user == null) return false;
  if (user['kyc_needed'] == true) return true;
  if (user.containsKey('hiring_as')) {
    return '${user['hiring_as'] ?? ''}'.trim().isEmpty;
  }
  return '${user['company_name'] ?? ''}'.trim().isEmpty;
}

/// Whether a business that has signed up still owes its business or legal
/// name. Not asked of an individual or a team member, nor when the server
/// (an older one) does not say.
bool employerNeedsNames(Map<String, dynamic>? user) {
  if (user == null || !user.containsKey('legal_name')) return false;
  if (employerNeedsRegistration(user) || user['hiring_as'] == 'individual') {
    return false;
  }
  return companyNameProblem('${user['company_name'] ?? ''}') != null ||
      legalNameProblem('${user['legal_name'] ?? ''}') != null;
}
