typedef Json = Map<String, dynamic>;

// "800.00" (a decimal column sent as a string) is 800, not 0.
int asInt(dynamic value) => value is num
    ? value.toInt()
    : int.tryParse('$value') ?? double.tryParse('$value')?.toInt() ?? 0;
double asDouble(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
List<String> asStrings(dynamic value) =>
    value is List ? value.map((e) => '$e').toList() : const [];

class Rating {
  const Rating({this.average = 0, this.count = 0});
  factory Rating.fromJson(dynamic value) {
    final json = value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
    return Rating(
      average: asDouble(json['average']),
      count: asInt(json['count']),
    );
  }
  final double average;
  final int count;
}

class EmployerProfile {
  const EmployerProfile({
    required this.id,
    required this.name,
    required this.companyName,
    this.legalName,
    this.hiringAs,
    this.industry,
    this.industryOther,
    this.hiringFrequency,
    this.hiringFrequencyLabel,
    this.companySize,
    this.hiringCategories = const [],
    this.gstin,
    this.email,
    this.phone,
    this.about,
    this.address,
    this.area,
    this.city,
    this.state,
    this.latitude,
    this.longitude,
    this.logoUrl,
    this.verified = false,
    this.completion = 0,
    this.rating = const Rating(),
  });
  factory EmployerProfile.fromJson(Json json) => EmployerProfile(
    id: asInt(json['id']),
    name: '${json['name'] ?? ''}',
    companyName: '${json['company_name'] ?? ''}',
    legalName: json['legal_name']?.toString(),
    hiringAs: json['hiring_as']?.toString(),
    industry: json['industry']?.toString(),
    industryOther: json['industry_other']?.toString(),
    hiringFrequency: json['hiring_frequency']?.toString(),
    hiringFrequencyLabel: json['hiring_frequency_label']?.toString(),
    companySize: json['company_size']?.toString(),
    hiringCategories: asStrings(json['hiring_categories']),
    gstin: json['gstin']?.toString(),
    email: json['email']?.toString(),
    phone: json['phone']?.toString(),
    about: json['about']?.toString(),
    address: json['address']?.toString(),
    area: json['area']?.toString(),
    city: json['city']?.toString(),
    state: json['state']?.toString(),
    latitude: json['latitude'] == null ? null : asDouble(json['latitude']),
    longitude: json['longitude'] == null ? null : asDouble(json['longitude']),
    logoUrl: json['logo_url']?.toString(),
    verified: json['verified'] == true,
    completion: asInt(json['completion']),
    rating: Rating.fromJson(json['rating']),
  );
  final int id;
  final String name;
  final String companyName;
  final String? legalName,
      hiringAs,
      industry,
      industryOther,
      hiringFrequency,
      hiringFrequencyLabel,
      companySize,
      gstin,
      email,
      phone,
      about,
      address,
      area,
      city,
      state,
      logoUrl;
  final double? latitude, longitude;
  final List<String> hiringCategories;
  final bool verified;
  final int completion;
  final Rating rating;
}

class UnlockSummary {
  const UnlockSummary({
    this.balance = 0,
    this.purchased = 0,
    this.planRemaining = 0,
    this.planLimit = 0,
    this.unlocksUsed = 0,
    this.directoryQuota = 0,
    this.unmetered = false,
    this.plan = '',
    this.planLabel = '',
    this.unlocksResetAt,
  });
  factory UnlockSummary.fromJson(dynamic value) {
    final json = value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
    return UnlockSummary(
      balance: asInt(json['balance']),
      purchased: asInt(json['purchased']),
      planRemaining: asInt(json['plan_remaining']),
      planLimit: asInt(json['plan_limit']),
      unlocksUsed: asInt(json['unlocks_used']),
      unlocksResetAt: DateTime.tryParse('${json['unlocks_reset_at'] ?? ''}'),
      directoryQuota: asInt(json['directory_quota']),
      unmetered: json['unmetered'] == true,
      plan: '${json['plan'] ?? ''}',
      planLabel: '${json['plan_label'] ?? ''}',
    );
  }
  final int balance,
      purchased,
      planRemaining,
      planLimit,
      unlocksUsed,
      directoryQuota;
  final bool unmetered;
  final String plan, planLabel;
  final DateTime? unlocksResetAt;
}

class DatabaseAccess {
  const DatabaseAccess({
    this.active = false,
    this.plan,
    this.planType,
    this.contacts = 0,
    this.unlockLimit = 0,
    this.unlocksUsed = 0,
    this.unlocksRemaining,
    this.renewsAt,
    this.title = 'Karigar Database',
    this.subtitle = 'Buy a database plan to see karigar numbers',
    this.cta = 'Buy Database',
  });

  factory DatabaseAccess.fromJson(dynamic value) {
    final json = value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
    return DatabaseAccess(
      active: json['active'] == true,
      plan: json['plan']?.toString(),
      planType: json['plan_type']?.toString(),
      contacts: asInt(json['contacts']),
      unlockLimit: asInt(json['unlock_limit']),
      unlocksUsed: asInt(json['unlocks_used']),
      unlocksRemaining: json['unlocks_remaining'] == null
          ? null
          : asInt(json['unlocks_remaining']),
      renewsAt: DateTime.tryParse('${json['renews_at'] ?? ''}'),
      title: '${json['title'] ?? 'Karigar Database'}',
      subtitle:
          '${json['subtitle'] ?? 'Buy a database plan to see karigar numbers'}',
      cta: '${json['cta'] ?? 'Buy Database'}',
    );
  }

  final bool active;
  final String? plan, planType;
  final int contacts, unlockLimit, unlocksUsed;
  final int? unlocksRemaining;
  final DateTime? renewsAt;
  final String title, subtitle, cta;
}

class EmployerJob {
  const EmployerJob({
    required this.id,
    required this.title,
    required this.category,
    required this.status,
    required this.wageLabel,
    this.isDraft = false,
    this.publishedAt,
    this.expiresAt,
    this.description = '',
    this.skills = const [],
    this.locationLabel = '',
    this.city = '',
    this.state = '',
    this.wageMin = 0,
    this.wageMax = 0,
    this.wageType = 'monthly',
    this.vacancies = 0,
    this.experienceMin = 0,
    this.experienceMax,
    this.experienceLabel,
    this.shift = '',
    this.shifts = const [],
    this.shiftLabels = const [],
    this.shiftStart,
    this.shiftEnd,
    this.shiftHoursLabel,
    this.gender,
    this.genderLabel,
    this.shiftTimings = const [],
    this.workHours,
    this.workHoursPeriod,
    this.coreStart,
    this.coreEnd,
    this.address,
    this.perks = const [],
    this.contactMode = 'apply',
    this.workMode = 'on_site',
    this.workModeLabel = 'On-site',
    this.interviewMode = 'on_site',
    this.interviewModeLabel = 'Interview in person',
    this.contactPhone,
    this.contactName,
    this.contactDesignation,
    this.latitude,
    this.longitude,
    this.requiresWorkerFee = false,
    this.workerFeeAmount,
    this.aiShortlistEnabled = true,
    this.aiCallEnabled = true,
    this.createdAgo = '',
    this.shareUrl = '',
    this.boost = const {},
    this.stats = const {},
    this.moderation,
    this.jobType = 'full_time',
    this.education,
    this.english,
    this.reach = 'city',
    this.reachKm,
    this.reachCity,
    this.reachState,
    this.relocationAllowed = false,
    this.languages = const [],
    this.assets = const [],
    this.ageMin,
    this.ageMax,
    this.incentiveMax,
    this.incentiveType,
    this.otherRequirements,
    this.workDays = const [],
    this.interviewDays = const [],
    this.interviewStart,
    this.interviewEnd,
    this.interviewAddress,
    this.workerFeePurpose,
    this.hiringUrgency = 'can_wait',
    this.titleLocked = false,
    this.area,
    this.incentiveMin,
    this.workerFeeReceiver,
    this.workerFeeNote,
    this.qualifications = const [],
    this.certifications = const [],
    this.contactCompany,
    this.contactEmail,
    this.contactAddress,
    this.contactEmailVerified = false,
  });
  factory EmployerJob.fromJson(Json json) => EmployerJob(
    id: asInt(json['id']),
    title: '${json['title'] ?? ''}',
    category: '${json['category'] ?? ''}',
    status: '${json['status'] ?? ''}',
    wageLabel: '${json['wage_label'] ?? ''}',
    isDraft:
        json['is_draft'] == true ||
        (json['is_draft'] == null && json['status'] == 'draft'),
    publishedAt: DateTime.tryParse('${json['published_at'] ?? ''}'),
    expiresAt: DateTime.tryParse('${json['expires_at'] ?? ''}')?.toLocal(),
    description: '${json['description'] ?? ''}',
    skills: asStrings(json['skills']),
    locationLabel: '${json['location_label'] ?? ''}',
    city: '${json['city'] ?? ''}',
    state: '${json['state'] ?? ''}',
    wageMin: asDouble(json['wage_min']),
    wageMax: asDouble(json['wage_max']),
    wageType: '${json['wage_type'] ?? 'monthly'}',
    vacancies: asInt(json['vacancies']),
    latitude: json['latitude'] == null ? null : asDouble(json['latitude']),
    longitude: json['longitude'] == null ? null : asDouble(json['longitude']),
    experienceMin: asInt(json['experience_min']),
    experienceMax: json['experience_max'] == null
        ? null
        : asInt(json['experience_max']),
    experienceLabel: json['experience_label']?.toString(),
    shift: '${json['shift'] ?? ''}',
    shifts: (json['shifts'] as List? ?? const [])
        .map((value) => '$value')
        .where((value) => value.isNotEmpty)
        .toList(),
    shiftLabels: (json['shift_labels'] as List? ?? const [])
        .map((value) => '$value')
        .toList(),
    shiftStart: json['shift_start']?.toString(),
    shiftEnd: json['shift_end']?.toString(),
    shiftHoursLabel: json['shift_hours_label']?.toString(),
    gender: json['gender']?.toString(),
    genderLabel: json['gender_label']?.toString(),
    shiftTimings: (json['shift_timings'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (item) => Map<String, String>.fromEntries(
            item.entries.map(
              (entry) => MapEntry('${entry.key}', '${entry.value ?? ''}'),
            ),
          ),
        )
        .toList(),
    workHours: json['work_hours'] == null ? null : asDouble(json['work_hours']),
    workHoursPeriod: json['work_hours_period']?.toString(),
    coreStart: json['core_start']?.toString(),
    coreEnd: json['core_end']?.toString(),
    address: json['address']?.toString(),
    perks: asStrings(json['perks']),
    contactMode: '${json['contact_mode'] ?? 'apply'}',
    workMode: '${json['work_mode'] ?? 'on_site'}',
    workModeLabel: '${json['work_mode_label'] ?? 'On-site'}',
    interviewMode:
        '${json['interview_mode'] ?? (json['work_mode'] == 'remote' ? 'remote' : 'on_site')}',
    interviewModeLabel:
        '${json['interview_mode_label'] ?? (json['work_mode'] == 'remote' ? 'Interview on phone / video' : 'Interview in person')}',
    contactPhone: json['contact_phone']?.toString(),
    contactName: json['contact_name']?.toString(),
    contactDesignation: json['contact_designation']?.toString(),
    requiresWorkerFee: json['requires_worker_fee'] == true,
    workerFeeAmount: json['worker_fee_amount'] == null
        ? null
        : asDouble(json['worker_fee_amount']),
    aiShortlistEnabled: json['ai_shortlist_enabled'] != false,
    aiCallEnabled: json['ai_call_enabled'] != false,
    createdAgo: '${json['created_ago'] ?? ''}',
    shareUrl: '${json['share_url'] ?? ''}',
    boost: json['boost'] is Map
        ? Map<String, dynamic>.from(json['boost'])
        : const {},
    stats: json['stats'] is Map
        ? Map<String, dynamic>.from(json['stats'])
        : const {},
    moderation: json['moderation'] is Map
        ? Map<String, dynamic>.from(json['moderation'])
        : null,
    jobType: '${json['job_type'] ?? 'full_time'}',
    education: json['education']?.toString(),
    english: json['english']?.toString(),
    reach: '${json['reach'] ?? 'city'}',
    reachKm: json['reach_km'] == null ? null : asInt(json['reach_km']),
    reachCity: json['reach_city']?.toString(),
    reachState: json['reach_state']?.toString(),
    relocationAllowed: json['relocation_allowed'] == true,
    languages: asStrings(json['languages']),
    assets: asStrings(json['assets']),
    ageMin: json['age_min'] == null ? null : asInt(json['age_min']),
    ageMax: json['age_max'] == null ? null : asInt(json['age_max']),
    incentiveMax: json['incentive_max'] == null
        ? null
        : asDouble(json['incentive_max']),
    incentiveType: json['incentive_type']?.toString(),
    otherRequirements: json['other_requirements']?.toString(),
    workDays: asStrings(json['work_days']),
    interviewDays: asStrings(json['interview_days']),
    interviewStart: json['interview_start']?.toString(),
    interviewEnd: json['interview_end']?.toString(),
    interviewAddress: json['interview_address']?.toString(),
    workerFeePurpose: json['worker_fee_purpose']?.toString(),
    hiringUrgency: '${json['hiring_urgency'] ?? 'can_wait'}',
    titleLocked: json['title_locked'] == true,
    area: json['area']?.toString(),
    incentiveMin: json['incentive_min'] == null
        ? null
        : asDouble(json['incentive_min']),
    workerFeeReceiver: json['worker_fee_receiver']?.toString(),
    workerFeeNote: json['worker_fee_note']?.toString(),
    qualifications: asStrings(json['qualifications']),
    certifications: asStrings(json['certifications']),
    contactCompany: json['contact_company']?.toString(),
    contactEmail: json['contact_email']?.toString(),
    contactAddress: json['contact_address']?.toString(),
    contactEmailVerified: json['contact_email_verified'] == true,
  );
  final int id, vacancies, experienceMin;
  final int? experienceMax;
  final double wageMin, wageMax;
  final double? workerFeeAmount, latitude, longitude;
  final String title, category, status, wageLabel, description, locationLabel;
  final String city,
      state,
      wageType,
      shift,
      contactMode,
      workMode,
      workModeLabel;
  final String interviewMode, interviewModeLabel, createdAgo, shareUrl;
  final String? experienceLabel, shiftStart, shiftEnd, shiftHoursLabel, address;
  final String? gender, genderLabel, workHoursPeriod, coreStart, coreEnd;
  final double? workHours;
  final List<Map<String, String>> shiftTimings;

  /// Every shift the job offers (QA 7 Dec 2026); `shift` is the one its
  /// hours belong to. Older servers send only `shift`.
  final List<String> shifts, shiftLabels;
  final String? contactPhone, contactName, contactDesignation;
  final List<String> skills, perks;
  final bool isDraft;
  final DateTime? publishedAt;

  /// When the job stops showing; the edit form kept resetting it to 14 days.
  final DateTime? expiresAt;
  final bool requiresWorkerFee;
  final bool aiShortlistEnabled, aiCallEnabled;
  final Json stats, boost;
  final Json? moderation;
  final String jobType, reach, hiringUrgency;
  final int? reachKm;
  final String? reachCity, reachState;
  final String? education, english, incentiveType, otherRequirements;
  final List<String> languages, assets, workDays, interviewDays;
  final int? ageMin, ageMax;
  final double? incentiveMax;
  final bool relocationAllowed, titleLocked;
  final String? interviewStart,
      interviewEnd,
      interviewAddress,
      workerFeePurpose;
  final String? area, workerFeeReceiver, workerFeeNote;
  final String? contactCompany, contactEmail, contactAddress;
  final double? incentiveMin;
  final bool contactEmailVerified;
  final List<String> qualifications, certifications;
}

class WorkerProfile {
  const WorkerProfile({
    required this.id,
    required this.name,
    this.userId = 0,
    this.bio = '',
    this.skills = const [],
    this.languages = const [],
    this.city = '',
    this.state = '',
    this.experienceYears = 0,
    this.expectedWage = 0,
    this.wageType = 'monthly',
    this.available = false,
    this.verified = false,
    this.locked = true,
    this.canUnlock = false,
    this.contactUnlocked = false,
    this.phone,
    this.email,
    this.avatarUrl,
    this.education,
    this.distanceKm,
    this.distanceLabel,
    this.locationLabel,
    this.unlockedByCount = 0,
    this.appliedSimilarCount = 0,
    this.rejected = false,
    this.rating = const Rating(),
    this.gender,
    this.age,
    this.englishLevel,
    this.skillCertificate,
    this.resources = const [],
    this.shiftPreferences = const [],
  });
  factory WorkerProfile.fromJson(Json json) => WorkerProfile(
    id: asInt(json['id']),
    userId: asInt(json['user_id']),
    name: '${json['name'] ?? ''}',
    bio: '${json['bio'] ?? ''}',
    skills: asStrings(json['skills']),
    languages: asStrings(json['spoken_languages'] ?? json['languages']),
    city: '${json['city'] ?? ''}',
    state: '${json['state'] ?? ''}',
    experienceYears: asInt(json['experience_years']),
    expectedWage: asInt(json['expected_wage']),
    wageType: '${json['wage_type'] ?? 'monthly'}',
    available: json['available'] == true,
    verified: json['verified'] == true,
    locked: json['locked'] == true || json['contact_unlocked'] == false,
    canUnlock: json['can_unlock'] == true,
    contactUnlocked: json['contact_unlocked'] == true,
    phone: json['phone']?.toString(),
    email: json['email']?.toString(),
    avatarUrl: json['avatar_url']?.toString(),
    education: json['education']?.toString(),
    distanceKm: json['distance_km'] == null
        ? null
        : asDouble(json['distance_km']),
    distanceLabel: json['distance_label']?.toString(),
    locationLabel: json['location_label']?.toString(),
    unlockedByCount: asInt(json['unlocked_by_count']),
    appliedSimilarCount: asInt(json['applied_similar_count']),
    rejected: json['rejected'] == true,
    rating: Rating.fromJson(json['rating']),
    gender: json['gender']?.toString(),
    age: json['age'] == null ? null : asInt(json['age']),
    englishLevel: json['english_level']?.toString(),
    skillCertificate: json['skill_certificate']?.toString(),
    resources: asStrings(json['resources']),
    shiftPreferences: asStrings(json['shift_preferences']),
  );

  /// The karigar's answers the Karigar Database filters use (QA 7 Dec 2026).
  final String? gender, englishLevel, skillCertificate;
  final int? age;
  final List<String> resources, shiftPreferences;
  final int id, userId, experienceYears, expectedWage;
  final String name, bio, city, state, wageType;
  final String? phone, email, avatarUrl, education;
  final List<String> skills, languages;
  final bool available, verified, locked, canUnlock, contactUnlocked;
  final double? distanceKm;
  final String? distanceLabel, locationLabel;
  final int unlockedByCount;

  /// Other employers' jobs of this craft the karigar applied to.
  final int appliedSimilarCount;
  final bool rejected;
  final Rating rating;
}

class Applicant {
  const Applicant({
    required this.id,
    required this.stage,
    required this.worker,
    this.shortlisted = false,
    this.contactUnlocked = false,
    this.status = 'pending',
    this.statusLabel = 'Pending',
    this.coverNote,
    this.expectedWage,
    this.offer,
    this.interview,
    this.rejection,
    this.resume,
    this.ai,
    this.screeningCall,
    this.interviewReminderCall,
    this.job,
    this.createdAgo = '',
  });
  factory Applicant.fromJson(Json json) => Applicant(
    id: asInt(json['id']),
    stage: '${json['stage'] ?? 'pending'}',
    shortlisted: json['shortlisted'] == true,
    contactUnlocked: json['contact_unlocked'] == true,
    status: '${json['status'] ?? 'pending'}',
    statusLabel: '${json['status_label'] ?? 'Pending'}',
    coverNote: json['cover_note']?.toString(),
    expectedWage: json['expected_wage'] == null
        ? null
        : asDouble(json['expected_wage']),
    offer: json['offer'] is Map
        ? Map<String, dynamic>.from(json['offer'])
        : null,
    interview: json['interview'] is Map
        ? Map<String, dynamic>.from(json['interview'])
        : null,
    rejection: json['rejection'] is Map
        ? Map<String, dynamic>.from(json['rejection'])
        : null,
    resume: json['resume'] is Map
        ? Map<String, dynamic>.from(json['resume'])
        : null,
    ai: json['ai'] is Map ? Map<String, dynamic>.from(json['ai']) : null,
    screeningCall: json['screening_call'] is Map
        ? Map<String, dynamic>.from(json['screening_call'])
        : null,
    interviewReminderCall: json['interview_reminder_call'] is Map
        ? Map<String, dynamic>.from(json['interview_reminder_call'])
        : null,
    job: json['job'] is Map ? Map<String, dynamic>.from(json['job']) : null,
    createdAgo: '${json['created_ago'] ?? ''}',
    // Applicant payloads use `worker.id` for the auth user ID and expose the
    // actual WorkerProfile primary key separately as `worker.profile_id`.
    // WorkerProfile uses `id` for the profile endpoint, while `userId` is used
    // for chat and invitations, so normalize the two IDs here.
    worker: WorkerProfile.fromJson({
      ...Map<String, dynamic>.from(json['worker'] as Map? ?? {}),
      'id': (json['worker'] as Map?)?['profile_id'] ?? 0,
      'user_id': (json['worker'] as Map?)?['id'] ?? 0,
    }),
  );
  final int id;
  final String stage, status, statusLabel, createdAgo;

  /// The badge text: the stage in hiring (a shortlisted karigar reads
  /// "Shortlisted", a hire "Hired"), or "Withdrawn" if the karigar pulled out.
  /// `statusLabel` is the raw application status, which stays "Pending"
  /// for a shortlisted karigar and says "Accepted" for a hire.
  String get stageLabel =>
      status == 'withdrawn' ? 'Withdrawn' : applicationStageLabel(stage);
  final String? coverNote;
  final double? expectedWage;
  final bool shortlisted, contactUnlocked;
  final WorkerProfile worker;
  final Json? offer,
      interview,
      // Rejected only: by ("ai" / "employer"), reason, label, note. The
      // karigar never sees it.
      rejection,
      resume,
      ai,
      screeningCall,
      interviewReminderCall,
      job;
}

class DashboardData {
  const DashboardData({
    required this.greeting,
    required this.stats,
    required this.unlocks,
    required this.database,
    required this.jobs,
    required this.applicants,
    this.profile,
    this.verificationEnabled = false,
    this.workerVerificationEnabled = true,
    this.hiringPaused = false,
    this.plan,
    this.aiCredits,
  });
  factory DashboardData.fromJson(Json json) => DashboardData(
    hiringPaused: json['hiring_paused'] == true,
    plan: json['plan'] is Map
        ? CurrentPlan.fromJson(Map<String, dynamic>.from(json['plan']))
        : null,
    aiCredits: json['ai_credits'] is Map
        ? AiCreditBalance.fromJson(
            Map<String, dynamic>.from(json['ai_credits']),
          )
        : null,
    greeting: '${json['greeting'] ?? ''}',
    stats: json['stats'] is Map
        ? Map<String, dynamic>.from(json['stats'])
        : const {},
    unlocks: UnlockSummary.fromJson(json['unlocks']),
    database: DatabaseAccess.fromJson(json['database']),
    jobs: (json['active_jobs'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => EmployerJob.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    applicants: (json['recent_applicants'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Applicant.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    profile: json['profile'] is Map
        ? EmployerProfile.fromJson(Map<String, dynamic>.from(json['profile']))
        : null,
    verificationEnabled:
        json['features'] is Map &&
        (json['features'] as Map)['verification_enabled'] == true,
    workerVerificationEnabled:
        json['features'] is! Map ||
        (json['features'] as Map)['worker_verification_enabled'] != false,
  );
  final String greeting;
  final Json stats;
  final UnlockSummary unlocks;
  final DatabaseAccess database;
  final List<EmployerJob> jobs;
  final List<Applicant> applicants;
  final EmployerProfile? profile;
  final bool verificationEnabled;
  final bool workerVerificationEnabled;

  /// The job plan ran out: live jobs are hidden from karigars and closed to
  /// applications until it is renewed.
  final bool hiringPaused;

  /// The plan running now, for the home "My plan" card; null without one.
  final CurrentPlan? plan;

  /// The AI call credit balance; null while AI calls are free.
  final AiCreditBalance? aiCredits;

  int get unreadNotifications => asInt(stats['unread_notifications']);
  int get unreadMessages => asInt(stats['unread_messages']);
}

/// One allowance of a plan: how many it gives, used and left this period.
class PlanAllowance {
  const PlanAllowance({
    required this.limit,
    required this.used,
    required this.remaining,
  });
  static PlanAllowance? fromJson(dynamic value) => value is Map
      ? PlanAllowance(
          limit: asInt(value['limit']),
          used: asInt(value['used']),
          remaining: asInt(value['remaining']),
        )
      : null;
  final int limit, used, remaining;
}

/// The plan the account holds now, as GET /employer/dashboard `plan` gives it.
class CurrentPlan {
  const CurrentPlan({
    required this.name,
    this.endsAt,
    this.daysLeft,
    this.renews = true,
    this.jobPosts,
    this.unlocks,
  });
  factory CurrentPlan.fromJson(Json json) => CurrentPlan(
    name: '${json['name'] ?? 'Plan'}',
    endsAt: DateTime.tryParse('${json['ends_at'] ?? ''}'),
    daysLeft: json['days_left'] == null ? null : asInt(json['days_left']),
    renews: json['renews'] != false,
    jobPosts: PlanAllowance.fromJson(json['job_posts']),
    unlocks: PlanAllowance.fromJson(json['unlocks']),
  );
  final String name;
  final DateTime? endsAt;
  final int? daysLeft;

  /// False once cancelled: the plan runs to [endsAt] and stops there.
  final bool renews;

  /// Null when the plan does not limit them.
  final PlanAllowance? jobPosts, unlocks;
}

/// The AI call credit balance on the home screen.
class AiCreditBalance {
  const AiCreditBalance({
    required this.available,
    required this.minutes,
    this.low = false,
  });
  factory AiCreditBalance.fromJson(Json json) => AiCreditBalance(
    available: asInt(json['available']),
    minutes: asInt(json['minutes']),
    low: json['low'] == true,
  );
  final int available, minutes;
  final bool low;
}

/// The word for an application stage (pending, shortlisted, interview,
/// hired, rejected), the same on every screen.
String applicationStageLabel(String stage) => switch (stage.toLowerCase()) {
  'pending' => 'Pending',
  'shortlisted' => 'Shortlisted',
  'interview' => 'Interview',
  'hired' => 'Hired',
  'rejected' => 'Rejected',
  'withdrawn' => 'Withdrawn',
  '' => 'Applicant',
  final other => '${other[0].toUpperCase()}${other.substring(1)}',
};
