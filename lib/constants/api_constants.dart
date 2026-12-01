class ApiConstants {
  const ApiConstants._();

  /// The live server, unless a test build points elsewhere with
  /// `--dart-define=API_BASE_URL=...`.
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://superkarigar.com/api/v1',
  );

  static const otpSend = '/auth/otp/send';
  static const otpVerify = '/auth/otp/verify';
  static const me = '/auth/me';
  static const logout = '/auth/logout';
  static const account = '/account';
  static const accountDeletion = '/account/deletion';
  static const locale = '/locale';
  static const reference = '/reference';
  static const cities = '/reference/cities';
  static const citiesSearch = '/reference/cities/search';
  static const areas = '/reference/areas';
  static const contactEmailSend = '/employer/contact-email/send-code';
  static const contactEmailVerify = '/employer/contact-email/verify';
  static const matchingKarigars = '/employer/jobs/matching-karigars';
  static const jobCategories = '/reference/job-categories';
  static const dashboard = '/employer/dashboard';
  static const profile = '/employer/profile';
  static const profileLogo = '/employer/profile/logo';
  static const jobs = '/employer/jobs';
  static const suggestJobDescription = '/employer/jobs/suggest-description';
  static const suggestJobCategory = '/employer/jobs/suggest-category';
  static const jobFormOptions = '/employer/jobs/form-options';
  static const applicants = '/employer/applicants';
  static const shortlisted = '/employer/shortlisted';
  static const screeningCalls = '/employer/screening-calls';
  static const workers = '/employer/workers';
  static const kyc = '/employer/kyc';
  static const notifications = '/notifications';
  static const notificationsReadAll = '/notifications/read-all';
  static const deviceTokens = '/device-tokens';
  static const reviews = '/employer/reviews';
  static const team = '/employer/team';
  static const conversations = '/conversations';
  static const plans = '/employer/plans';
  static const aiCredits = '/employer/ai-credits';
  static const aiCallSettings = '/employer/ai-call-settings';
  static const orders = '/employer/orders';
  static const plansCallback = '/employer/plans/callback';
  static const invoices = '/employer/invoices';
  static const preferences = '/preferences';
  static const sessions = '/auth/sessions';
  static const appUpdate = '/app/update';
  static const appMaintenance = '/app/maintenance';
  static const legal = '/legal';
  static const support = '/support';

  static String job(int id) => '$jobs/$id';
  static String closeJob(int id) => '${job(id)}/close';
  static String repostJob(int id) => '${job(id)}/repost';
  static String jobMatches(int id) => '${job(id)}/matches';
  static String inviteWorker(int id) => '${job(id)}/invite';
  static String jobApplicants(int id) => '${job(id)}/applicants';
  static String rescoreApplicants(int id) => '${job(id)}/rescore';
  static String applicant(int id) => '$applicants/$id';
  static String applicantStatus(int id) => '${applicant(id)}/status';
  static String applicantShortlist(int id) => '${applicant(id)}/shortlist';
  static String applicantUnlock(int id) => '${applicant(id)}/unlock';
  static String applicantReview(int id) => '${applicant(id)}/review';
  static String applicantInterview(int id) => '${applicant(id)}/interview';
  static String applicantResume(int id) => '${applicant(id)}/resume';
  static String applicantScreeningCalls(int id) =>
      '${applicant(id)}/screening-calls';
  static String screeningCall(int id) => '$screeningCalls/$id';
  static String confirmScreeningCall(int id) => '$screeningCalls/$id/confirm';
  static String worker(int id) => '$workers/$id';
  static String notificationRead(String id) => '$notifications/$id/read';
  static String teamMember(int id) => '$team/$id';
  static String conversation(int id) => '$conversations/$id';
  static String conversationMessages(int id) => '${conversation(id)}/messages';
  static String conversationRead(int id) => '${conversation(id)}/read';
  static String subscribePlan(int id) => '$plans/$id/subscribe';
  static String aiCreditsCheckout(int packId) =>
      '$aiCredits/packs/$packId/checkout';
  static String invoice(int subscriptionId) => '$invoices/$subscriptionId';
  static String session(int id) => '$sessions/$id';
  static String legalDocument(String key) => '$legal/$key';
}
