import 'package:flutter/widgets.dart';
import '../l10n/worker_translations.dart';
import 'app_scope.dart';

/// UI translations for employer-facing, fixed app labels. Dynamic API data
/// (jobs, names, skills) is intentionally left untouched.
class AppStrings {
  const AppStrings._();

  static String text(BuildContext context, String source) {
    final language =
        AppScope.maybeOf(context)?.appLanguage.locale.languageCode ??
        Localizations.localeOf(context).languageCode;
    if (language == 'en') return source;
    if (language == 'hinglish') return _hinglish[source] ?? source;
    // Reuse the complete, proven catalogue used in the worker app, then let
    // employer-only copy override it.
    return _employerHi[source] ??
        _hi[source] ??
        translateAppText(source, language);
  }

  static const _employerHi = <String, String>{
    // 27 Dec 2026: legal name, GST through DigiLocker.
    'Your business name': 'आपके व्यवसाय का नाम',
    'Karigars see the business name on your jobs. The legal name is checked with your GST certificate or PAN card.':
        'कारीगर आपकी जॉब पर व्यवसाय का नाम देखते हैं। कानूनी नाम GST सर्टिफिकेट या PAN कार्ड से मिलाया जाता है।',
    'Business / Company name *': 'व्यवसाय / कंपनी का नाम *',
    'e.g. Sri Sai Constructions': 'जैसे श्री साई कंस्ट्रक्शन',
    'Save and continue': 'सेव करके आगे बढ़ें',
    'Saving…': 'सेव हो रहा है…',
    'Legal name *': 'कानूनी नाम *',
    'Same as business name': 'व्यवसाय के नाम जैसा ही',
    'As printed on your GST certificate or PAN card.':
        'जैसा GST सर्टिफिकेट या PAN कार्ड पर लिखा है।',
    'Verified through KYC. To change it, contact support.':
        'KYC से वेरिफ़ाई है। बदलने के लिए सपोर्ट से संपर्क करें।',
    'Enter the legal name, as on your GST certificate or PAN card.':
        'कानूनी नाम लिखें, जैसा GST सर्टिफिकेट या PAN कार्ड पर है।',
    'Enter the name of the business, not an email, phone number or link.':
        'व्यवसाय का नाम लिखें, ईमेल, फ़ोन नंबर या लिंक नहीं।',
    'Enter the contact person name.': 'संपर्क व्यक्ति का नाम लिखें।',
    'Verify GST with DigiLocker': 'DigiLocker से GST वेरिफ़ाई करें',
    'GST verified with DigiLocker. No photo needed.':
        'DigiLocker से GST वेरिफ़ाई हो गया। फ़ोटो की ज़रूरत नहीं।',
    'Aadhaar verified with DigiLocker. No number or photo needed.':
        'DigiLocker से आधार वेरिफ़ाई हो गया। नंबर या फ़ोटो की ज़रूरत नहीं।',
    'DigiLocker verification was not completed. Try again, or upload a photo of your GST certificate.':
        'DigiLocker वेरिफ़िकेशन पूरा नहीं हुआ। फिर कोशिश करें, या GST सर्टिफिकेट की फ़ोटो अपलोड करें।',
    'Invoice ready': 'इनवॉइस तैयार',
    // 16 Dec 2026: bold and bullet points in the description and note.
    'Bold': 'बोल्ड',
    'Bullet points': 'बुलेट पॉइंट',
    'Select text, then tap B for bold or the list for bullet points.':
        'टेक्स्ट चुनें, फिर बोल्ड के लिए B या पॉइंट के लिए लिस्ट दबाएं।',
    'More details': 'और जानकारी',
    '{count} years': '{count} साल',
    // QA 7 Dec 2026: Karigar Database filters + shifts.
    'Most relevant': 'सबसे सही मेल',
    'Recently active': 'हाल में सक्रिय',
    'Experience: High to low': 'अनुभव: ज़्यादा से कम',
    'Salary: Low to high': 'तनख़्वाह: कम से ज़्यादा',
    'Nearest first': 'सबसे पास वाले पहले',
    'Sort by': 'क्रम से लगाएँ',
    'Any state': 'कोई भी राज्य',
    'Any city': 'कोई भी शहर',
    'Pick a state first': 'पहले राज्य चुनें',
    'Distance from site': 'साइट से दूरी',
    'Any distance': 'कोई भी दूरी',
    'Within {km} km': '{km} किमी के अंदर',
    'Within 3 km': '3 किमी के अंदर',
    'Within 5 km': '5 किमी के अंदर',
    'Within 10 km': '10 किमी के अंदर',
    'Within 25 km': '25 किमी के अंदर',
    'Within 50 km': '50 किमी के अंदर',
    'Experience': 'अनुभव',
    'Any': 'कोई भी',
    'Fresher – 1 year': 'फ्रेशर – 1 साल',
    '1 – 3 years': '1 – 3 साल',
    '3 – 5 years': '3 – 5 साल',
    '5 – 10 years': '5 – 10 साल',
    '10+ years': '10+ साल',
    'Salary': 'तनख़्वाह',
    'Monthly salary': 'महीने की तनख़्वाह',
    'Daily wage (Dihadi)': 'रोज़ की दिहाड़ी',
    'Per-piece rate': 'पीस रेट',
    'No pay mode picked: the range is per month (a daily wage counts × 26).':
        'पेमेंट का तरीका नहीं चुना: रेंज महीने की मानी जाएगी (दिहाड़ी × 26)।',
    '₹ per day': '₹ प्रति दिन',
    '₹ per piece': '₹ प्रति पीस',
    '₹ per month': '₹ प्रति महीना',
    'Known languages': 'आने वाली भाषाएँ',
    'English comfort': 'अंग्रेज़ी कितनी आती है',
    'No English': 'अंग्रेज़ी नहीं आती',
    'Basic reading & billing': 'थोड़ा पढ़ना और बिल बनाना',
    'Conversational': 'बातचीत कर लेते हैं',
    'Fluent': 'धाराप्रवाह',
    'Gender': 'लिंग',
    'Male': 'पुरुष',
    'Female': 'महिला',
    'Age': 'उम्र',
    '18 – 25 years': '18 – 25 साल',
    '25 – 35 years': '25 – 35 साल',
    '35 – 45 years': '35 – 45 साल',
    '45+ years': '45+ साल',
    'Education': 'पढ़ाई',
    '{level} or above': '{level} या उससे ज़्यादा',
    'Has a skill certificate': 'हुनर का सर्टिफ़िकेट है',
    'Documents & resources': 'दस्तावेज़ और साधन',
    'Aadhaar card': 'आधार कार्ड',
    'PAN card': 'पैन कार्ड',
    'Bank account': 'बैंक खाता',
    'Driving licence': 'ड्राइविंग लाइसेंस',
    'Smartphone': 'स्मार्टफ़ोन',
    'Bike': 'बाइक',
    'Cycle': 'साइकिल',
    'Laptop': 'लैपटॉप',
    'Own tools': 'अपने औज़ार',
    'Shows karigars who have every one you pick.':
        'वही कारीगर दिखेंगे जिनके पास चुनी गई हर चीज़ है।',
    'Shift preference': 'पसंद की शिफ़्ट',
    'Day shift': 'दिन की शिफ़्ट',
    'Night shift': 'रात की शिफ़्ट',
    'Part-time': 'पार्ट-टाइम',
    'Overtime ready': 'ओवरटाइम के लिए तैयार',
    'Rotational': 'बदलती शिफ़्ट',
    'Flexible': 'लचीला समय',
    'Shifts': 'शिफ़्ट',
    'Min 400': 'कम से कम 400',
    'Max 900': 'ज़्यादा से ज़्यादा 900',
    'Min 5': 'कम से कम 5',
    'Max 50': 'ज़्यादा से ज़्यादा 50',
    'Min 15000': 'कम से कम 15000',
    'Max 30000': 'ज़्यादा से ज़्यादा 30000',
    'Below 10th': '10वीं से कम',
    '10th Pass': '10वीं पास',
    '12th Pass': '12वीं पास',
    'ITI / Diploma': 'ITI / डिप्लोमा',
    'Graduate': 'ग्रेजुएट',
    'Post Graduate': 'पोस्ट ग्रेजुएट',
    'Date of birth': 'जन्म तिथि',
    'How well do you know English?': 'आपको अंग्रेज़ी कितनी आती है?',
    'Skill certificate': 'हुनर का सर्टिफ़िकेट',
    'Certificate name (e.g. ITI Electrician)':
        'सर्टिफ़िकेट का नाम (जैसे ITI इलेक्ट्रीशियन)',
    'What do you have?': 'आपके पास क्या-क्या है?',
    'Which shifts can you do?': 'आप कौन-सी शिफ़्ट कर सकते हैं?',
    'How do you want to be paid?': 'आप पेमेंट कैसे चाहते हैं?',
    'Expected pay': 'उम्मीद की तनख़्वाह',
    'More about you': 'आपके बारे में और',
    'These help employers find you. All optional.':
        'इनसे मालिक आपको ढूँढ पाते हैं। सब ज़रूरी नहीं।',
    'Pick date': 'तारीख़ चुनें',
    'Clear': 'हटाएँ',
    // QA 7 Dec 2026: Karigars tabs.
    'No applications yet. Karigars who apply to your jobs will appear here.':
        'अभी कोई आवेदन नहीं। आपकी जॉब पर आवेदन करने वाले कारीगर यहाँ दिखेंगे।',
    'No applications match your search or filters.':
        'आपकी खोज या फ़िल्टर से कोई आवेदन मेल नहीं खाता।',
    'Unlimited unlocks': 'असीमित अनलॉक',
    '{count} unlock left': '{count} अनलॉक बाकी',
    '{count} unlocks left': '{count} अनलॉक बाकी',
    'Renews {date}': '{date} को रिन्यू',
    'Saved ({count})': 'सेव किए गए ({count})',
    '{count} application': '{count} आवेदन',
    '{count} applications': '{count} आवेदन',
    'Review every candidate in one place.': 'सभी उम्मीदवार एक जगह देखें।',
    'Your unlocked karigar contacts.': 'आपके अनलॉक किए गए कारीगर संपर्क।',
    'Job under review': 'जॉब की जाँच हो रही है',
    'Rejected by AI': 'AI ने रिजेक्ट किया',
    'Rejected by you': 'आपने रिजेक्ट किया',
    'Skills don’t match': 'हुनर मेल नहीं खाता',
    'Not enough experience': 'अनुभव कम है',
    'Asks for more pay': 'ज़्यादा तनख़्वाह माँग रहा है',
    'Lives too far': 'बहुत दूर रहता है',
    'Didn’t answer the phone': 'फ़ोन नहीं उठाया',
    'Position already filled': 'जगह भर गई',
    'Low AI match': 'AI मैच कम',
    'Not interested (said on the AI call)': 'रुचि नहीं (AI कॉल पर बताया)',
    'Already has a job (said on the AI call)':
        'पहले से नौकरी है (AI कॉल पर बताया)',
    'Think the AI got it wrong? Shortlist them again.':
        'लगता है AI ग़लत है? दोबारा शॉर्टलिस्ट करें।',
    'Why? Only you see the reason. The karigar is just told they were not selected.':
        'क्यों? वजह सिर्फ़ आपको दिखेगी। कारीगर को बस इतना बताया जाएगा कि चयन नहीं हुआ।',
    'Note (optional)': 'नोट (ज़रूरी नहीं)',
    'Reason *': 'वजह *',
    'Reschedule': 'समय बदलें',
    'At workplace / site': 'काम की जगह पर',
    'New interview date': 'इंटरव्यू की नई तारीख़',
    'New interview time': 'इंटरव्यू का नया समय',
    'Pick a time in the future.': 'आगे का समय चुनें।',
    'Matching skills': 'मिलते हुए हुनर',
    'Skills of all my live jobs': 'मेरी सभी लाइव जॉब के हुनर',
    'Post a job to see karigars matching its skills.':
        'जॉब पोस्ट करें, फिर उसके हुनर वाले कारीगर दिखेंगे।',
    'Karigars with this craft, or who applied to a similar job.':
        'इस काम वाले कारीगर, या जिन्होंने ऐसी जॉब पर अप्लाई किया।',
    'Payment received. We’ll notify you once it goes live.':
        'पेमेंट मिल गया। जॉब लाइव होते ही हम आपको बताएँगे।',
    'Changes saved. We’ll notify you once the updated job goes live.':
        'बदलाव सेव हो गए। बदली हुई जॉब लाइव होते ही हम आपको बताएँगे।',
    'Welcome 👋': 'स्वागत है 👋',
    'AI calls karigars for you. Buy credits to use it.':
        'AI आपके लिए कारीगरों को कॉल करता है। इस्तेमाल के लिए क्रेडिट खरीदें।',
    'Post a job and the karigars who apply show up here.':
        'जॉब पोस्ट करें, आवेदन करने वाले कारीगर यहाँ दिखेंगे।',
    'No applicants yet. Matching karigars got your job alert.':
        'अभी कोई आवेदन नहीं। मिलते-जुलते कारीगरों को आपकी जॉब का अलर्ट गया है।',
    'No live jobs. Tap Post Job above to reach karigars near you.':
        'कोई लाइव जॉब नहीं। पास के कारीगरों तक पहुँचने के लिए ऊपर Post Job दबाएँ।',
    'Applied to {count} similar job': '{count} मिलती-जुलती जॉब पर आवेदन किया',
    'Applied to {count} similar jobs':
        '{count} मिलती-जुलती जॉब्स पर आवेदन किया',
    'Ends today': 'आज खत्म',
    '{count} day left': '{count} दिन बाकी',
    '{count} days left': '{count} दिन बाकी',
    'renews {date}': '{date} को रिन्यू',
    'ends {date}': '{date} को खत्म',
    'Job posts': 'जॉब पोस्ट',
    'Contact unlocks': 'कॉन्टैक्ट अनलॉक',
    '{count} left': '{count} बाकी',
    '{used}/{limit} used': '{used}/{limit} इस्तेमाल',
    '{count} AI credits': '{count} AI क्रेडिट',
    'Running low · about {minutes} min of AI calls':
        'कम बचे हैं · लगभग {minutes} मिनट की AI कॉल',
    'About {minutes} min of AI calls': 'लगभग {minutes} मिनट की AI कॉल',
    'Buy credits': 'क्रेडिट खरीदें',
    'Karigar Database': 'कारीगर डेटाबेस',
    'Buy a database plan to see karigar numbers':
        'कारीगरों के नंबर देखने के लिए डेटाबेस प्लान लें',
    'Buy Database': 'डेटाबेस खरीदें',
    'Pending': 'बाकी',
    'Rejected': 'रिजेक्ट',
    'Interview': 'इंटरव्यू',
    'Withdrawn': 'वापस लिया',
    'MY JOBS': 'मेरी जॉब्स',
    'JOB LISTINGS': 'जॉब लिस्टिंग',
    'Review applicants and manage each posting.':
        'आवेदक देखें और हर जॉब संभालें।',
    'Applicants': 'आवेदक',
    'AI Interviews': 'AI इंटरव्यू',
    'AI Credits': 'AI क्रेडिट',
    'Paused': 'रुकी हुई',
    'Your plan has ended': 'आपका प्लान खत्म हो गया है',
    'Your jobs are hidden from karigars and closed to new applications.':
        'आपकी जॉब्स कारीगरों से छिपी हैं और नए आवेदन बंद हैं।',
    'Your plan has ended, so these jobs are paused: karigars can\'t see them or apply. Renew the plan to open them again.':
        'प्लान खत्म होने से ये जॉब्स रुकी हुई हैं: कारीगर इन्हें देख या इन पर आवेदन नहीं कर सकते। फिर से खोलने के लिए प्लान रिन्यू करें।',
    'Renew': 'रिन्यू करें',
    'Reject this applicant?': 'इस आवेदक को रिजेक्ट करें?',
    'They will be told they were not selected for this job.':
        'उन्हें बताया जाएगा कि इस जॉब के लिए उनका चयन नहीं हुआ।',
    'Reject': 'रिजेक्ट करें',
    'Close this job?': 'यह जॉब बंद करें?',
    'Karigars will no longer see it or apply. Its applicants stay in your list.':
        'कारीगर इसे नहीं देख पाएंगे और आवेदन नहीं कर पाएंगे। इसके आवेदक आपकी सूची में रहेंगे।',
    'Close job': 'जॉब बंद करें',
    'This device': 'यह डिवाइस',
    'Not used yet': 'अभी इस्तेमाल नहीं हुआ',
    'AI call finished': 'AI कॉल पूरी हुई',
    'KYC reviewed': 'KYC की जांच हुई',
    'New applicant': 'नया आवेदक',
    'New message': 'नया संदेश',
    'Job check': 'जॉब की जांच',
    'Job needs a check': 'जॉब की जांच ज़रूरी है',
    'Plan reminder': 'प्लान रिमाइंडर',
    'AI credits running low': 'AI क्रेडिट कम हो रहे हैं',
    'Interview reminder call': 'इंटरव्यू रिमाइंडर कॉल',
    'Interview reminder': 'इंटरव्यू रिमाइंडर',
    'Your business is verified. You can post jobs.':
        'आपका बिज़नेस सत्यापित है। आप जॉब पोस्ट कर सकते हैं।',
    'We are checking your documents. This usually takes a working day.':
        'हम आपके दस्तावेज़ जांच रहे हैं। इसमें आमतौर पर एक कामकाजी दिन लगता है।',
    'Business details': 'बिज़नेस की जानकारी',
    'Business type': 'बिज़नेस का प्रकार',
    'Legal name': 'कानूनी नाम',
    'GST number': 'GST नंबर',
    'Documents': 'दस्तावेज़',
    'Photo sent': 'फोटो भेजी गई',
    'To change these details, contact support.':
        'यह जानकारी बदलने के लिए सपोर्ट से संपर्क करें।',
    'We will tell you if anything needs fixing.':
        'कुछ ठीक करना हुआ तो हम आपको बताएंगे।',
    'Find Karigars': 'कारीगर खोजें',
    'Find karigars': 'कारीगर खोजें',
    'Database contacts': 'डेटाबेस संपर्क',
    'Applicant contacts': 'आवेदक संपर्क',
    'Search skill, trade, name...': 'कौशल, काम या नाम खोजें...',
    'All': 'सभी',
    'Apply': 'लागू करें',
    'Apply filters': 'फ़िल्टर लागू करें',
    'Clear filters': 'फ़िल्टर साफ़ करें',
    'Reset': 'रीसेट करें',
    'Contact locked · view profile for plan access':
        'संपर्क लॉक है · प्लान एक्सेस के लिए प्रोफाइल देखें',
    'Karigar Profile': 'कारीगर प्रोफाइल',
    'Messages': 'संदेश',
    'Message': 'संदेश',
    'Notifications': 'सूचनाएं',
    'No notifications yet': 'अभी कोई सूचना नहीं है',
    'Mark all read': 'सभी को पढ़ा हुआ करें',
    'No conversations yet': 'अभी कोई बातचीत नहीं है',
    'Start the conversation from an applicant profile.':
        'आवेदक प्रोफाइल से बातचीत शुरू करें।',
    'My Jobs': 'मेरी जॉब्स',
    'Manage Job': 'जॉब प्रबंधित करें',
    'Edit job': 'जॉब बदलें',
    'Save as draft': 'ड्राफ्ट सेव करें',
    'View matched karigars': 'मिलान वाले कारीगर देखें',
    'Matched karigars': 'मिलान वाले कारीगर',
    'Business Verification': 'बिज़नेस सत्यापन',
    'Pick from the list, or add your own title.':
        'सूची से चुनें, या अपना टाइटल जोड़ें।',
    'Other (not in the list)': 'अन्य (सूची में नहीं)',
    'Suggested from the job title. Change it if it is wrong.':
        'जॉब टाइटल से सुझाया गया। गलत हो तो बदल दें।',
    'Pick the closest craft, so the right karigars get this job.':
        'सबसे मिलता-जुलता काम चुनें, ताकि जॉब सही कारीगरों तक पहुँचे।',
    'Karigars find this job only by searching. If a craft comes close, pick that instead.':
        'यह जॉब कारीगरों को सिर्फ़ खोजने पर मिलेगी। कोई मिलता-जुलता काम हो तो वही चुनें।',
    'Pick a category, or Other if none fits.':
        'कैटेगरी चुनें, या कोई न मिले तो "अन्य"।',
    'Business verification required': 'बिज़नेस सत्यापन आवश्यक है',
    'Verify business': 'बिज़नेस सत्यापित करें',
    'Your job is saved in My Jobs, under Drafts. You can post it once your business is verified.':
        'आपकी जॉब My Jobs के Drafts में सेव हो गई है। बिज़नेस सत्यापित होने के बाद आप इसे पोस्ट कर सकते हैं।',
    'Submit your details for review.': 'समीक्षा के लिए अपनी जानकारी भेजें।',
    'Set up your business': 'अपना बिज़नेस सेट करें',
    'Business name and contact person are required.':
        'बिज़नेस का नाम और संपर्क व्यक्ति आवश्यक हैं।',
    'See plans': 'प्लान देखें',
    'View plans': 'प्लान देखें',
    'View plans to access contacts': 'संपर्क पाने के लिए प्लान देखें',
    'Continue': 'जारी रखें',
    'Continue to payment': 'भुगतान जारी रखें',
    'Confirm payment': 'भुगतान की पुष्टि करें',
    'Payment successful.': 'भुगतान सफल रहा।',
    'No contact unlocks left': 'कोई संपर्क अनलॉक शेष नहीं है',
    'Billing profile': 'बिलिंग प्रोफाइल',
    'Tax invoice': 'टैक्स इनवॉइस',
    'Invoice saved.': 'इनवॉइस सेव हो गया।',
    'Reviews': 'समीक्षाएं',
    'No reviews yet': 'अभी कोई समीक्षा नहीं है',
    'Team members': 'टीम सदस्य',
    'Add team member': 'टीम सदस्य जोड़ें',
    'Add': 'जोड़ें',
    'Login & security': 'लॉगिन और सुरक्षा',
    'Sign out': 'साइन आउट',
    'Get Started': 'शुरू करें',
    'Skip for now': 'अभी छोड़ें',
    'Phone number copied.': 'फोन नंबर कॉपी हो गया।',
    'Copy phone': 'फोन कॉपी करें',
    'Copy share link': 'शेयर लिंक कॉपी करें',
    'WhatsApp': 'व्हाट्सऐप',
    'Call': 'कॉल करें',
    'Call & schedule': 'कॉल और शेड्यूल करें',
    'Cancel interview': 'इंटरव्यू रद्द करें',
    'Confirm interview': 'इंटरव्यू की पुष्टि करें',
    'No screening calls yet.': 'अभी कोई स्क्रीनिंग कॉल नहीं है।',
    'AI screening calls': 'AI स्क्रीनिंग कॉल',
    'Recommended': 'सुझाया गया',
    'Change': 'बदलें',
    'Email': 'ईमेल',
    'Later': 'बाद में',
    'Load more': 'और दिखाएं',
    'Step {current} of {total}': 'चरण {current} / {total}',
    'Shortlist again': 'फिर से शॉर्टलिस्ट करें',
    'Use another number': 'दूसरा नंबर इस्तेमाल करें',
    'Hiring as': 'किस तौर पर हायर कर रहे हैं',
    'I am hiring as *': 'मैं किस तौर पर हायर कर रहा/रही हूँ *',
    'Choose "Hiring as" above to see the documents you need.':
        'ज़रूरी दस्तावेज़ देखने के लिए ऊपर चुनें कि आप किस तौर पर हायर कर रहे हैं।',
    'Verify & Finish': 'वेरिफ़ाई करें और पूरा करें',
    'Our team checks your proofs.': 'हमारी टीम आपके प्रमाण जांचती है।',
    'Either one is enough here. In the next step the PAN card is needed; the GST is not.':
        'यहां कोई एक काफ़ी है। अगले स्टेप में PAN कार्ड ज़रूरी है, GST नहीं।',
    'Enter a GST number or the business PAN.': 'GST नंबर या बिज़नेस PAN डालें।',
    'Select the type of work.': 'काम का प्रकार चुनें।',
    'Select at least one skill you hire for.':
        'कम से कम एक हुनर चुनें जिसके लिए आप रखते हैं।',
    'Shortlist': 'शॉर्टलिस्ट करें',
    'This takes the rejection back. They will be told they are shortlisted.':
        'इससे रिजेक्शन वापस हो जाएगा। कारीगर को बताया जाएगा कि वे शॉर्टलिस्ट हैं।',
    'Work & pay': 'काम और वेतन',
    'Karigar profile': 'कारीगर प्रोफ़ाइल',
    'Shift & interview': 'शिफ़्ट और इंटरव्यू',
    'Preview & publish': 'प्रीव्यू और पोस्ट',
    'Leave without saving?': 'बिना सेव किए बाहर जाएं?',
    'Your changes will be lost. Save a draft to finish it later.':
        'आपके बदलाव मिट जाएंगे। बाद में पूरा करने के लिए ड्राफ्ट सेव करें।',
    'Your changes to this job will be lost.':
        'इस जॉब में किए गए बदलाव मिट जाएंगे।',
    'Keep editing': 'बदलाव जारी रखें',
    'Save draft': 'ड्राफ्ट सेव करें',
    'Leave without saving': 'बिना सेव किए बाहर जाएं',
    'Update link is not available yet. Please try again later.':
        'अपडेट लिंक अभी उपलब्ध नहीं है। थोड़ी देर बाद फिर कोशिश करें।',
    'Could not open the update link.': 'अपडेट लिंक नहीं खुल सका।',
    'New version available': 'नया वर्ज़न आ गया है',
    'Update': 'अपडेट करें',
    'Update required': 'अपडेट ज़रूरी है',
    'Open': 'खोलें',
    'Unlock': 'अनलॉक करें',
    'e.g. hr@yourcompany.in': 'जैसे hr@yourcompany.in',
    'Email verified': 'ईमेल वेरिफ़ाई हो गया',
    'Verify your email': 'अपना ईमेल वेरिफ़ाई करें',
    'Send again': 'फिर से भेजें',
    'Remove this shift': 'यह शिफ्ट हटाएं',
    'From': 'से',
    'Add another shift': 'एक और शिफ्ट जोड़ें',
    'Total working hours *': 'कुल काम के घंटे *',
    'A day': 'एक दिन में',
    'A week': 'एक हफ़्ते में',
    'Core working time': 'मुख्य काम का समय',
    'When the karigar must be there. It has to fit inside the flexible hours.':
        'जब कारीगर का वहाँ होना ज़रूरी है। यह लचीले घंटों के अंदर होना चाहिए।',
    'Shortlisted karigars': 'शॉर्टलिस्ट किए कारीगर',
    'This applicant has not completed a profile yet.':
        'इस आवेदक ने अभी प्रोफ़ाइल पूरी नहीं की है।',
    'SAVED CANDIDATES': 'सेव किए उम्मीदवार',
    'Review your strongest candidates anytime.':
        'अपने सबसे अच्छे उम्मीदवार कभी भी देखें।',
    'No saved karigars yet': 'अभी कोई कारीगर सेव नहीं है',
    'Shortlist promising candidates from any job to find them here later.':
        'किसी भी जॉब से अच्छे उम्मीदवार शॉर्टलिस्ट करें, वे यहाँ मिलेंगे।',
    'Filter contacts': 'संपर्क फ़िल्टर करें',
    'All jobs': 'सभी जॉब',
    'Search name or phone': 'नाम या फ़ोन से खोजें',
    'Subscribe to a plan to unlock karigar contacts':
        'कारीगरों के संपर्क खोलने के लिए प्लान लें',
    'No contacts found. Try changing your filters or unlock a karigar contact.':
        'कोई संपर्क नहीं मिला। फ़िल्टर बदलें या किसी कारीगर का संपर्क अनलॉक करें।',
    'Set your business location before using the distance filter.':
        'दूरी फ़िल्टर से पहले अपने बिज़नेस की लोकेशन सेट करें।',
    'Find': 'खोजें',
    'Undo': 'वापस लें',
    'No karigars found': 'कोई कारीगर नहीं मिला',
    '● Available': '● उपलब्ध',
    'Filter karigars': 'कारीगर फ़िल्टर करें',
    'Only KYC-verified': 'सिर्फ़ KYC वेरिफ़ाइड',
    'Available now': 'अभी उपलब्ध',
    'Post a job first, then invite karigars to it.':
        'पहले जॉब पोस्ट करें, फिर उसमें कारीगरों को बुलाएं।',
    'Invite to which job?': 'किस जॉब के लिए बुलाएं?',
    'CONTACT & ACTIONS': 'संपर्क और काम',
    'Contact number': 'संपर्क नंबर',
    'View database plans': 'डेटाबेस प्लान देखें',
    'Invite to job': 'जॉब के लिए बुलाएं',
    'About': 'परिचय',
    'Not provided': 'नहीं दिया',
    'Work details': 'काम की जानकारी',
    'Availability': 'उपलब्धता',
    'Distance': 'दूरी',
    'Languages': 'भाषाएं',
    'Spoken languages': 'बोली जाने वाली भाषाएं',
    'Type a message...': 'संदेश लिखें...',
    'Interview invitation sent.': 'इंटरव्यू का न्योता भेजा गया।',
    'Hire offer sent.': 'नौकरी का ऑफ़र भेजा गया।',
    'Applicant rejected.': 'आवेदक रिजेक्ट किया गया।',
    'Monthly salary * (₹ / month)': 'महीने की तनख़्वाह * (₹ / महीना)',
    'Message (optional)': 'संदेश (ज़रूरी नहीं)',
    'Enter a valid monthly salary.': 'सही मासिक तनख़्वाह डालें।',
    'Seller': 'विक्रेता',
    'Billed to': 'बिल किसके नाम',
    'Email for your GST invoice': 'GST इनवॉइस के लिए ईमेल',
    'We will email each tax invoice to this address.':
        'हर टैक्स इनवॉइस इसी पते पर ईमेल होगा।',
    'Not now': 'अभी नहीं',
    'Enter a valid email address.': 'सही ईमेल पता डालें।',
    'Payment service is initializing. Fully restart the app and try again.':
        'पेमेंट सेवा शुरू हो रही है। ऐप पूरी तरह बंद करके फिर खोलें।',
    'AI call credits added.': 'AI कॉल क्रेडिट जुड़ गए।',
    'Job plans': 'जॉब प्लान',
    'Post jobs, see applicants and open the Karigar Database.':
        'जॉब पोस्ट करें, आवेदक देखें और कारीगर डेटाबेस खोलें।',
    'Database plans': 'डेटाबेस प्लान',
    'Get karigar contacts on their own or alongside a job plan.':
        'कारीगरों के संपर्क अलग से या जॉब प्लान के साथ लें।',
    'AI call packs': 'AI कॉल पैक',
    'Recharge once for AI calling. Credits never renew automatically.':
        'AI कॉल के लिए एक बार रिचार्ज करें। क्रेडिट अपने-आप रिन्यू नहीं होते।',
    'How credits work': 'क्रेडिट कैसे काम करते हैं',
    'CURRENT PLAN': 'मौजूदा प्लान',
    'Order history': 'ऑर्डर हिस्ट्री',
    'Waiting for the payment to finish.': 'पेमेंट पूरा होने का इंतज़ार है।',
    'No plan started. If money was deducted, Razorpay refunds it in 5–7 days.':
        'प्लान शुरू नहीं हुआ। पैसे कटे हैं तो Razorpay 5–7 दिन में लौटा देगा।',
    'Check your card / UPI mandate, or buy a plan again.':
        'अपना कार्ड / UPI मैंडेट जाँचें, या फिर से प्लान लें।',
    'PAYMENTS & RENEWALS': 'पेमेंट और रिन्यूअल',
    'Review payments and download invoices.':
        'पेमेंट देखें और इनवॉइस डाउनलोड करें।',
    'No orders yet': 'अभी कोई ऑर्डर नहीं',
    'Your plan checkouts, renewals and invoices will appear here.':
        'आपके प्लान, रिन्यूअल और इनवॉइस यहाँ दिखेंगे।',
    'View': 'देखें',
    'No invoices yet': 'अभी कोई इनवॉइस नहीं',
    'Tax invoices for paid plans appear here.':
        'पेड प्लान के टैक्स इनवॉइस यहाँ दिखते हैं।',
    'Business verification is currently unavailable.':
        'बिज़नेस वेरिफ़िकेशन अभी उपलब्ध नहीं है।',
    'Take a photo': 'फ़ोटो खींचें',
    'Choose a PDF or file': 'PDF या फ़ाइल चुनें',
    'File size must not exceed 5 MB.': 'फ़ाइल 5 MB से बड़ी न हो।',
    'Select business type and complete business details.':
        'बिज़नेस का प्रकार चुनें और जानकारी पूरी करें।',
    'Choose the proof you are sending for residence proof.':
        'पते के सबूत के लिए कौन सा दस्तावेज़ भेज रहे हैं, चुनें।',
    'Your business is verified. You can post jobs now.':
        'आपका बिज़नेस वेरिफ़ाई हो गया। अब जॉब पोस्ट कर सकते हैं।',
    'Aadhaar verified with DigiLocker.': 'DigiLocker से आधार वेरिफ़ाई हो गया।',
    'Choose one': 'एक चुनें',
    'e.g. Sunita Sharma': 'जैसे सुनीता शर्मा',
    'House, street, area, city': 'मकान, गली, इलाका, शहर',
    'Type Aadhaar number': 'आधार नंबर लिखें',
    'Replace': 'बदलें',
    'Verify your Aadhaar with DigiLocker and our team has less to check.':
        'DigiLocker से आधार वेरिफ़ाई कीजिए, हमारी टीम को कम जाँच करनी पड़ेगी।',
    'Verify with DigiLocker': 'DigiLocker से वेरिफ़ाई करें',
    'Name': 'नाम',
    'Role': 'भूमिका',
    'Enter a name and valid 10-digit mobile number.':
        'नाम और सही 10 अंकों का मोबाइल नंबर डालें।',
    'No team members yet.': 'अभी टीम में कोई नहीं।',
    'Choose at least one calling day.': 'कम से कम एक कॉल का दिन चुनें।',
    'End time must be after start time.':
        'ख़त्म होने का समय शुरू के बाद होना चाहिए।',
    'AI call settings': 'AI कॉल सेटिंग्स',
    'When to call': 'कब कॉल करें',
    'Call delay': 'कॉल में देरी',
    'Who gets an automatic call': 'किसे अपने-आप कॉल जाए',
    'Minimum AI match score': 'कम से कम AI मैच स्कोर',
    'Calling hours': 'कॉल का समय',
    'Start': 'शुरू',
    'End': 'ख़त्म',
    'Use platform hours': 'प्लेटफ़ॉर्म का समय इस्तेमाल करें',
    'Calling days': 'कॉल के दिन',
    'Calls due on another day move to your next selected day.':
        'दूसरे दिन की कॉल आपके अगले चुने दिन पर चली जाती है।',
    'Daily call cap': 'रोज़ की कॉल सीमा',
    'Automatic calls only. Manual calls always ring now.':
        'सिर्फ़ अपने-आप वाली कॉल। हाथ से की गई कॉल तुरंत लगती है।',
    'Calls per job per day': 'हर जॉब पर रोज़ की कॉल',
    'AI reminder call': 'AI रिमाइंडर कॉल',
    'Call the karigar on the morning of a booked interview.':
        'बुक इंटरव्यू वाले दिन सुबह कारीगर को कॉल करें।',
    'Choose when applicants receive AI calls':
        'चुनें कि आवेदकों को AI कॉल कब जाए',
    'Delete account': 'खाता हटाएं',
    'Permanently remove your account and data':
        'अपना खाता और डेटा हमेशा के लिए हटाएं',
    'Delete your account?': 'अपना खाता हटाएं?',
    'I understand this cannot be undone': 'मैं समझता हूँ कि यह वापस नहीं होगा',
    'Could not delete the account. Please try again.':
        'खाता नहीं हट सका। फिर कोशिश करें।',
    'Close': 'बंद करें',
    'Payment successful!': 'पेमेंट हो गया!',
    'Your plan is active now. Your tax invoice is available in Order history.':
        'आपका प्लान चालू है। टैक्स इनवॉइस ऑर्डर हिस्ट्री में है।',
    'View order history': 'ऑर्डर हिस्ट्री देखें',
    'Back to plans': 'प्लान पर वापस',
    'Usually hiring for': 'आमतौर पर इनके लिए भर्ती',
    'Active, closed & drafts': 'चालू, बंद और ड्राफ़्ट',
    'Candidates saved across all jobs': 'सभी जॉब से सेव किए उम्मीदवार',
    'How karigars rated you': 'कारीगरों ने आपको कैसी रेटिंग दी',
    'Subscriptions and karigar contacts': 'सब्सक्रिप्शन और कारीगर संपर्क',
    'Payments, renewals and tax invoices': 'पेमेंट, रिन्यूअल और टैक्स इनवॉइस',
    'View and download tax invoices': 'टैक्स इनवॉइस देखें और डाउनलोड करें',
    'Language, security, theme': 'भाषा, सुरक्षा, थीम',
    'Verified Employer': 'वेरिफ़ाइड एम्प्लॉयर',
    'GST verified': 'GST वेरिफ़ाइड',
    'Enter a valid email address for invoices.':
        'इनवॉइस के लिए सही ईमेल डालें।',
    'Logo size must not exceed 2 MB.': 'लोगो 2 MB से बड़ा न हो।',
    'Logo updated.': 'लोगो बदल गया।',
    'Add your email to receive PDF invoices. Add GSTIN and state for correct GST on your invoices.':
        'PDF इनवॉइस पाने के लिए ईमेल जोड़ें। सही GST के लिए GSTIN और राज्य जोड़ें।',
    'Add category': 'कैटेगरी जोड़ें',
    'Type a city name': 'शहर का नाम लिखें',
    'Pin office / site location': 'ऑफ़िस / साइट की लोकेशन पिन करें',
    'Tap anywhere on the map to set your exact location.':
        'सही लोकेशन के लिए नक्शे पर कहीं भी टैप करें।',
    'Recharge packs': 'रिचार्ज पैक',
    'AI CALL CREDITS': 'AI कॉल क्रेडिट',
    'PREPAID': 'प्रीपेड',
    'Your credit balance is running low.': 'आपके क्रेडिट कम बचे हैं।',
    'Credit history': 'क्रेडिट हिस्ट्री',
    'Credits added!': 'क्रेडिट जुड़ गए!',
    'YOUR NEW BALANCE': 'आपका नया बैलेंस',
    'Your GST invoice will be sent to your billing email.':
        'GST इनवॉइस आपके बिलिंग ईमेल पर भेजा जाएगा।',
    'View AI credits': 'AI क्रेडिट देखें',
    'e.g. Wants ₹30,000, we pay ₹18,000':
        'जैसे ₹30,000 माँगे, हम ₹18,000 देते हैं',
    'How': 'कैसे',
    'Note for the karigar (optional)': 'कारीगर के लिए नोट (ज़रूरी नहीं)',
    'e.g. Ask for Ramesh at gate 2': 'जैसे गेट 2 पर रमेश से मिलें',
    'Reporting time or site instructions': 'पहुँचने का समय या साइट की जानकारी',
    'Cancel this interview?': 'यह इंटरव्यू रद्द करें?',
    '{name} will be told the interview is cancelled. They stay shortlisted.':
        '{name} को बताया जाएगा कि इंटरव्यू रद्द हो गया। वे शॉर्टलिस्ट में रहेंगे।',
    'Keep it': 'रहने दें',
    'Interview cancelled.': 'इंटरव्यू रद्द हो गया।',
    'We will rank relevant karigars for this job.':
        'हम इस जॉब के लिए सही कारीगरों को क्रम से दिखाएंगे।',
    'How many karigars?': 'कितने कारीगर?',
    'Schedule AI screening call': 'AI स्क्रीनिंग कॉल बुक करें',
    'Book a screening call for selected matches':
        'चुने गए कारीगरों के लिए स्क्रीनिंग कॉल बुक करें',
    'Invite message (optional)': 'न्योते का संदेश (ज़रूरी नहीं)',
    'We found your profile suitable for this job.':
        'आपकी प्रोफ़ाइल इस जॉब के लिए सही लगी।',
    'Find matching karigars': 'मिलते कारीगर खोजें',
    'Done': 'हो गया',
    'Resume saved.': 'रिज़्यूमे सेव हो गया।',
    'This job is being checked right now. Please try again in a minute.':
        'इस जॉब की अभी जाँच हो रही है। एक मिनट बाद कोशिश करें।',
    'Share link is not available.': 'शेयर लिंक उपलब्ध नहीं है।',
    'Share link copied.': 'शेयर लिंक कॉपी हो गया।',
    'Job closed.': 'जॉब बंद हो गई।',
    'No applicants yet': 'अभी कोई आवेदक नहीं',
    'Schedule interview': 'इंटरव्यू तय करें',
    'Change interview': 'इंटरव्यू बदलें',
    'Send interview invite': 'इंटरव्यू का न्योता भेजें',
    'Save changes': 'बदलाव सेव करें',
    'At workplace': 'काम की जगह पर',
    'Phone call': 'फ़ोन कॉल',
    'Video call': 'वीडियो कॉल',
    'The karigar withdrew this application.':
        'कारीगर ने यह आवेदन वापस ले लिया।',
    'This job is closed.': 'यह जॉब बंद है।',
    '{score}% match': '{score}% मेल',
    'AI match': 'AI मेल',
    'Nothing to show': 'दिखाने को कुछ नहीं',
    'Where is the work?': 'काम कहाँ है?',
    'Where the karigar comes to work. The map pin follows it.':
        'जहाँ कारीगर काम पर आएगा। नक्शे का पिन इसी पर रहेगा।',
    'Pay': 'तनख़्वाह',
    'Bonus / incentive on top': 'ऊपर से बोनस / इंसेंटिव',
    'Per-piece rate, overtime, festival bonus…':
        'पीस रेट, ओवरटाइम, त्योहार बोनस…',
    'Note for karigars': 'कारीगरों के लिए नोट',
    '(optional)': '(ज़रूरी नहीं)',
    'Get karigars from': 'कारीगर कहाँ से चाहिए',
    'Nearby': 'आस-पास',
    'From a city': 'किसी शहर से',
    'Range': 'दायरा',
    'Searching…': 'खोज रहे हैं…',
    'Karigars living anywhere in this city see the job and get its alert.':
        'इस शहर में कहीं भी रहने वाले कारीगर जॉब देखेंगे और अलर्ट पाएंगे।',
    'Can candidates from other cities or states also apply if they are willing to relocate to the job location?':
        'क्या दूसरे शहर या राज्य के लोग, जो यहाँ आकर रहने को तैयार हैं, आवेदन कर सकते हैं?',
    'Tap the skills the karigar must know, or add your own.':
        'जो हुनर कारीगर को आना ज़रूरी है उन पर टैप करें, या अपना जोड़ें।',
    'Qualification': 'पढ़ाई',
    'Certification': 'सर्टिफ़िकेट',
    'More filters': 'और फ़िल्टर',
    'Add these only if they really matter — each one leaves some karigars out.':
        'ये तभी जोड़ें जब सच में ज़रूरी हों — हर एक से कुछ कारीगर छूट जाते हैं।',
    'Languages they speak': 'वे कौन सी भाषा बोलते हैं',
    'Remove language filter': 'भाषा फ़िल्टर हटाएं',
    'They must have': 'उनके पास ज़रूरी है',
    'Working hours': 'काम के घंटे',
    'Give the real timings and days, or karigars may not join.':
        'सही समय और दिन बताएं, वरना कारीगर शायद न आएं।',
    'Where will the karigar work?': 'कारीगर कहाँ काम करेगा?',
    'The interview is at the work address': 'इंटरव्यू काम की जगह पर है',
    'The interview is on a phone or video call.':
        'इंटरव्यू फ़ोन या वीडियो कॉल पर है।',
    'Perks': 'सुविधाएं',
    'Does the Karigar need to pay any fee or deposit to join?':
        'क्या जॉइन करने के लिए कारीगर को कोई फ़ीस या जमा राशि देनी है?',
    'No — free to join': 'नहीं — जॉइन करना मुफ़्त है',
    'Yes — the karigar pays a fee': 'हाँ — कारीगर फ़ीस देगा',
    'Jobs that ask karigars for a fee or deposit are checked by our team before they go live, usually within a working day.':
        'फ़ीस या जमा राशि माँगने वाली जॉब हमारी टीम जाँचती है, आमतौर पर एक कामकाजी दिन में।',
    'Edit': 'बदलें',
    'Karigars ready for this job': 'इस जॉब के लिए तैयार कारीगर',
    'This is how karigars will see your job. Tap Edit to change a part.':
        'कारीगर आपकी जॉब ऐसे देखेंगे। कोई हिस्सा बदलने के लिए बदलें दबाएं।',
    'How should karigars reach you?': 'कारीगर आपसे कैसे संपर्क करें?',
    'Apply in the app': 'ऐप में आवेदन करें',
    'Call me directly': 'मुझे सीधे कॉल करें',
    'Both': 'दोनों',
    'Contact person': 'संपर्क व्यक्ति',
    'Contact person *': 'संपर्क व्यक्ति *',
    'Fill from my business profile': 'मेरी बिज़नेस प्रोफ़ाइल से भरें',
    'The company or office address: it can be different from where the work is. These contact details show on the job post.':
        'कंपनी या ऑफ़िस का पता: यह काम की जगह से अलग हो सकता है। ये संपर्क जानकारी जॉब पोस्ट पर दिखेगी।',
    'When do you need the candidate to join?': 'उम्मीदवार कब से जॉइन करे?',
    'You can close it earlier from My Jobs.':
        'आप इसे मेरी जॉब्स से पहले भी बंद कर सकते हैं।',
    '⚠ Never ask a karigar for money that is not written on this job. Jobs that do are taken down.':
        '⚠ कारीगर से वह पैसा कभी न माँगें जो इस जॉब पर लिखा नहीं है। ऐसी जॉब हटा दी जाती है।',
    'Could not load cities.': 'शहर लोड नहीं हुए।',
    'Enter a job title.': 'जॉब का नाम लिखें।',
    'Complete all required job details.': 'जॉब की सारी ज़रूरी जानकारी भरें।',
    'Maximum wage cannot be lower than minimum wage.':
        'ज़्यादा से ज़्यादा तनख़्वाह कम से कम से कम नहीं हो सकती।',
    'Choose a range between 1 and 50 km.': '1 से 50 km के बीच दायरा चुनें।',
    'Pick the city the karigars should come from.':
        'वह शहर चुनें जहाँ से कारीगर चाहिए।',
    'Enter the fee amount.': 'फ़ीस की रक़म डालें।',
    'Age must be 18–70 and the maximum cannot be lower than minimum.':
        'उम्र 18–70 हो और ज़्यादा वाली कम वाली से कम न हो।',
    'Maximum experience cannot be lower than minimum experience.':
        'ज़्यादा अनुभव कम अनुभव से कम नहीं हो सकता।',
    'Enter both shift start and end times, or leave both blank.':
        'शिफ्ट का शुरू और ख़त्म दोनों समय डालें, या दोनों खाली छोड़ें।',
    'Enter both core working hours.': 'मुख्य काम के दोनों समय डालें।',
    'Okay': 'ठीक है',
    'View my jobs': 'मेरी जॉब्स देखें',
    'AI call credits needed': 'AI कॉल क्रेडिट चाहिए',
    'Recharge credits': 'क्रेडिट रिचार्ज करें',
    'Enter a job title first.': 'पहले जॉब का नाम लिखें।',
    'No description suggestion is available right now.':
        'अभी कोई विवरण सुझाव नहीं है।',
    'Choose a description': 'विवरण चुनें',
    'Options are not available yet. Please try again.':
        'विकल्प अभी नहीं आए। फिर कोशिश करें।',
    'Type job title': 'जॉब का नाम लिखें',
    'AI help': 'AI मदद',
    'AI shortlist': 'AI शॉर्टलिस्ट',
    'Recharge': 'रिचार्ज',
    'Your AI preferences are applied when you save or publish this job.':
        'जॉब सेव या पब्लिश करने पर आपकी AI पसंद लागू होगी।',
    'Please fix these details': 'कृपया ये जानकारी ठीक करें',
    'No matching karigars are available right now.':
        'अभी कोई मिलता कारीगर नहीं है।',
    'AI screening conversation': 'AI स्क्रीनिंग बातचीत',
    'AI call summary': 'AI कॉल का सार',
    'The conversation is not available yet.': 'बातचीत अभी उपलब्ध नहीं है।',
    'Call recording': 'कॉल रिकॉर्डिंग',
    'Call now': 'अभी कॉल करें',
    'The AI will call the karigar now.': 'AI अभी कारीगर को कॉल करेगा।',
    'Pick date and time': 'तारीख़ और समय चुनें',
    'Calls run between 10 AM and 7 PM IST.':
        'कॉल सुबह 10 से शाम 7 बजे (IST) के बीच होती हैं।',
    'Not enough AI call credits': 'AI कॉल क्रेडिट कम हैं',
    'Cancel booked call': 'बुक कॉल रद्द करें',
    'AI INTERVIEWS': 'AI इंटरव्यू',
    'Keep candidate conversations moving forward.':
        'उम्मीदवारों से बात आगे बढ़ाते रहें।',
    'INTERVIEW STATUS': 'इंटरव्यू की स्थिति',
    'Confirm': 'पक्का करें',
    'No interviews here': 'यहाँ कोई इंटरव्यू नहीं',
    'AI interview calls will appear here as candidates move forward.':
        'उम्मीदवार आगे बढ़ेंगे तो AI इंटरव्यू कॉल यहाँ दिखेंगी।',
    'A new OTP has been sent.': 'नया OTP भेज दिया गया है।',
    'Enter the 10 digit mobile': '10 अंकों का मोबाइल नंबर डालें',
    'Applicant alerts will be sent to this number.':
        'आवेदकों के अलर्ट इसी नंबर पर आएंगे।',
    'Could not load cities. Please try again.':
        'शहर लोड नहीं हुए। फिर कोशिश करें।',
    'Turn on device location to use your current location.':
        'मौजूदा लोकेशन के लिए फ़ोन की लोकेशन चालू करें।',
    'Location permission is needed to use your current location.':
        'मौजूदा लोकेशन के लिए लोकेशन की इजाज़त चाहिए।',
    'We could not detect your state. Select it manually.':
        'आपका राज्य पता नहीं चला। ख़ुद चुनें।',
    'Unable to detect your location. Please try again.':
        'लोकेशन पता नहीं चली। फिर कोशिश करें।',
    'Tell us about yourself': 'अपने बारे में बताएं',
    'Karigars will see this contact name on your job posts.':
        'कारीगर आपकी जॉब पोस्ट पर यही संपर्क नाम देखेंगे।',
    'Tell us about your work': 'अपने काम के बारे में बताएं',
    'This helps us show you the right karigars.':
        'इससे हम आपको सही कारीगर दिखा पाएंगे।',
    'Tell us about your business': 'अपने बिज़नेस के बारे में बताएं',
    'This appears on your public employer profile.':
        'यह आपकी सार्वजनिक प्रोफ़ाइल पर दिखेगा।',
    'Select industry': 'उद्योग चुनें',
    'Where are you based?': 'आप कहाँ से हैं?',
    'Select a state first.': 'पहले राज्य चुनें।',
    'Select a city first.': 'पहले शहर चुनें।',
    'What kind of karigars do you hire?': 'आप किस तरह के कारीगर रखते हैं?',
    'Select the skills you usually hire for. You can choose multiple.':
        'जिन हुनर के लिए आमतौर पर भर्ती करते हैं, चुनें। कई चुन सकते हैं।',
    'No suggested skills are available for this work type. Add the skills you need below.':
        'इस काम के लिए कोई सुझाया हुनर नहीं है। नीचे अपने हुनर जोड़ें।',
    'Add a skill': 'हुनर जोड़ें',
    'e.g. Water tank cleaning': 'जैसे पानी की टंकी साफ़ करना',
    'Verify your identity': 'अपनी पहचान वेरिफ़ाई करें',
    'Add your personal and residence proof. The app opens as soon as you send them.':
        'पहचान और पते का सबूत लगाएं। भेजते ही ऐप खुल जाएगा।',
    // 29 Dec 2026: GST is optional.
    "I don't have a GST":
        'मेरे पास GST नहीं है',
    'That is fine. Enter your business PAN and continue.':
        'कोई बात नहीं। अपना बिज़नेस PAN लिखें और आगे बढ़ें।',
    'What else do you give?':
        'साथ में और क्या देते हैं?',
    'Tick each one the karigar gets besides the pay.':
        'वेतन के अलावा कारीगर को जो मिलता है, उस पर टिक करें।',
    'Per-piece rate, performance or festival bonus…':
        'पीस रेट, परफ़ॉर्मेंस या त्योहार बोनस…',
    'Overtime pay':
        'ओवरटाइम का पैसा',
    'Travel allowance':
        'आने-जाने का भत्ता',
    'Accommodation':
        'रहने की जगह',
    'GST number (optional)':
        'GST नंबर (ज़रूरी नहीं)',
    'No GST? Leave this empty.':
        'GST नहीं है? इसे खाली छोड़ दें।',
    'You can submit without it. Another business proof is optional.':
        'इसके बिना भी भेज सकते हैं। बिज़नेस का कोई और सबूत देना ज़रूरी नहीं।',
    'Document you have instead':
        'इसकी जगह कौन सा दस्तावेज़ है',
    'Number on that document':
        'उस दस्तावेज़ का नंबर',
    "I don't have this":
        'यह मेरे पास नहीं है',
    'Document you have instead *':
        'इसकी जगह कौन सा दस्तावेज़ है *',
    'Choose the document you are sending instead.':
        'जो दस्तावेज़ भेज रहे हैं वह चुनें।',
    'Number on that document *':
        'उस दस्तावेज़ का नंबर *',
    'Enter the number of the document you are sending instead.':
        'जो दस्तावेज़ भेज रहे हैं उसका नंबर लिखें।',
    'Upload a photo of the document you are sending instead.':
        'जो दस्तावेज़ भेज रहे हैं उसकी फ़ोटो लगाएं।',
    'Send your documents to finish signing up.':
        'साइन-अप पूरा करने के लिए अपने दस्तावेज़ भेजें।',
    'Personal proof': 'पहचान का सबूत',
    'Aadhaar or another identity document': 'आधार या कोई और पहचान पत्र',
    'Residence proof': 'पते का सबूत',
    'A document showing your current address':
        'मौजूदा पता दिखाने वाला दस्तावेज़',
    'Add proofs now': 'अभी सबूत जोड़ें',
    'Verify your business': 'अपना बिज़नेस वेरिफ़ाई करें',
    'Add your GST or business PAN, then photos of your documents. The app opens as soon as you send them.':
        'GST या बिज़नेस PAN लिखें, फिर दस्तावेज़ों की फ़ोटो लगाएं। भेजते ही ऐप खुल जाएगा।',
    'Upload PAN card (and GST, if you have one)':
        'PAN कार्ड अपलोड करें (GST है तो वह भी)',
    'JPG / PNG / PDF · max 5MB': 'JPG / PNG / PDF · ज़्यादा से ज़्यादा 5MB',
    'Complete your profile': 'अपनी प्रोफ़ाइल पूरी करें',
    '1 view': '1 बार देखा',
    '{count} views': '{count} बार देखा',
    'Up to 1 year': '1 साल तक',
    'Applicant moved back to pending.': 'आवेदक फिर से बाकी में।',
    'Monthly pay can be at most ₹5,00,000.':
        'महीने की तनख़्वाह ज़्यादा से ज़्यादा ₹5,00,000 हो सकती है।',
    'Shortlisted ★': 'शॉर्टलिस्टेड ★',
    '{count} live job': '{count} चालू जॉब',
    '{count} live jobs': '{count} चालू जॉब',
    'AI checked': 'AI से जाँची गई',
    'Basic check': 'सामान्य जाँच',
    'Unclear': 'साफ़ नहीं',
    'Business & hiring': 'बिज़नेस और भर्ती',
    'Account': 'खाता',
    'Billing': 'बिलिंग',
    'Help & legal': 'मदद और नियम',
    'Support': 'सहायता',
    'Unlocks': 'अनलॉक',
    'AI credits': 'AI क्रेडिट',
    'Open job': 'जॉब खोलें',
    'Database': 'डेटाबेस',
    'City': 'शहर',
    'Address / landmark': 'पता / लैंडमार्क',
    'Shop no., street, area or nearby landmark':
        'दुकान नंबर, गली, इलाका या पास का लैंडमार्क',
    'About the business': 'बिज़नेस के बारे में',
    'Job': 'जॉब',
    'KYC Verification': 'KYC सत्यापन',
    'Mobile number': 'मोबाइल नंबर',
    'Select state': 'राज्य चुनें',
    'Area / locality': 'इलाका',
    'Select area': 'इलाका चुनें',
    'State': 'राज्य',
    'Remove': 'हटाएं',
  };

  // Hinglish keeps familiar business terms in English and presents common app
  // actions in Roman Hindi. Text without a curated equivalent stays English,
  // so changing language never makes an action harder to understand.
  static const _hinglish = <String, String>{
    // 27 Dec 2026: legal name, GST through DigiLocker.
    'Your business name': 'Aapke business ka naam',
    'Karigars see the business name on your jobs. The legal name is checked with your GST certificate or PAN card.':
        'Karigar aapki job par business ka naam dekhte hain. Legal name GST certificate ya PAN card se milaya jata hai.',
    'Business / Company name *': 'Business / Company ka naam *',
    'e.g. Sri Sai Constructions': 'Jaise Sri Sai Constructions',
    'Save and continue': 'Save karke aage badhein',
    'Saving…': 'Save ho raha hai…',
    'Legal name *': 'Legal naam *',
    'Same as business name': 'Business ke naam jaisa hi',
    'As printed on your GST certificate or PAN card.':
        'Jaisa GST certificate ya PAN card par likha hai.',
    'Verified through KYC. To change it, contact support.':
        'KYC se verified hai. Badalne ke liye support se baat karein.',
    'Enter the legal name, as on your GST certificate or PAN card.':
        'Legal naam likhein, jaisa GST certificate ya PAN card par hai.',
    'Enter the name of the business, not an email, phone number or link.':
        'Business ka naam likhein, email, phone number ya link nahi.',
    'Enter the contact person name.': 'Contact person ka naam likhein.',
    'Verify GST with DigiLocker': 'DigiLocker se GST verify karein',
    'GST verified with DigiLocker. No photo needed.':
        'DigiLocker se GST verify ho gaya. Photo ki zaroorat nahi.',
    'Aadhaar verified with DigiLocker. No number or photo needed.':
        'DigiLocker se Aadhaar verify ho gaya. Number ya photo ki zaroorat nahi.',
    'DigiLocker verification was not completed. Try again, or upload a photo of your GST certificate.':
        'DigiLocker verification poora nahi hua. Dobara try karein, ya GST certificate ki photo upload karein.',
    'Invoice ready': 'Invoice ready',
    // 16 Dec 2026: bold and bullet points in the description and note.
    'Bold': 'Bold',
    'Bullet points': 'Bullet points',
    'Select text, then tap B for bold or the list for bullet points.':
        'Text chunein, phir bold ke liye B ya points ke liye list dabayein.',
    'More details': 'Aur jaankari',
    '{count} years': '{count} saal',
    // QA 7 Dec 2026: Karigar Database filters + shifts.
    'Most relevant': 'Sabse sahi match',
    'Recently active': 'Haal me active',
    'Experience: High to low': 'Experience: zyada se kam',
    'Salary: Low to high': 'Salary: kam se zyada',
    'Nearest first': 'Sabse paas wale pehle',
    'Sort by': 'Sort karein',
    'Skills': 'Hunar',
    'Any state': 'Koi bhi rajya',
    'Any city': 'Koi bhi shahar',
    'Pick a state first': 'Pehle rajya chunein',
    'Distance from site': 'Site se doori',
    'Any distance': 'Koi bhi doori',
    'Within {km} km': '{km} km ke andar',
    'Within 3 km': '3 km ke andar',
    'Within 5 km': '5 km ke andar',
    'Within 10 km': '10 km ke andar',
    'Within 25 km': '25 km ke andar',
    'Within 50 km': '50 km ke andar',
    'Experience': 'Experience',
    'Any': 'Koi bhi',
    'Fresher – 1 year': 'Fresher – 1 saal',
    '1 – 3 years': '1 – 3 saal',
    '3 – 5 years': '3 – 5 saal',
    '5 – 10 years': '5 – 10 saal',
    '10+ years': '10+ saal',
    'Salary': 'Salary',
    'Monthly salary': 'Mahine ki salary',
    'Daily wage (Dihadi)': 'Roz ki dihadi',
    'Per-piece rate': 'Per-piece rate',
    'No pay mode picked: the range is per month (a daily wage counts × 26).':
        'Payment ka tarika nahi chuna: range mahine ki maani jayegi (dihadi × 26).',
    '₹ per day': '₹ per din',
    '₹ per piece': '₹ per piece',
    '₹ per month': '₹ per mahina',
    'Known languages': 'Aane wali bhashayein',
    'English comfort': 'English kitni aati hai',
    'No English': 'English nahi aati',
    'Basic reading & billing': 'Thoda padhna aur bill banana',
    'Conversational': 'Baat-cheet kar lete hain',
    'Fluent': 'Fluent',
    'Gender': 'Gender',
    'Male': 'Purush',
    'Female': 'Mahila',
    'Age': 'Umar',
    '18 – 25 years': '18 – 25 saal',
    '25 – 35 years': '25 – 35 saal',
    '35 – 45 years': '35 – 45 saal',
    '45+ years': '45+ saal',
    'Education': 'Padhai',
    '{level} or above': '{level} ya usse zyada',
    'Has a skill certificate': 'Hunar ka certificate hai',
    'Documents & resources': 'Documents aur saadhan',
    'Aadhaar card': 'Aadhaar card',
    'PAN card': 'PAN card',
    'Bank account': 'Bank account',
    'Driving licence': 'Driving licence',
    'Smartphone': 'Smartphone',
    'Bike': 'Bike',
    'Cycle': 'Cycle',
    'Laptop': 'Laptop',
    'Own tools': 'Apne auzaar',
    'Shows karigars who have every one you pick.':
        'Wahi karigar dikhenge jinke paas chuni gayi har cheez hai.',
    'Shift preference': 'Pasand ki shift',
    'Day shift': 'Din ki shift',
    'Night shift': 'Raat ki shift',
    'Part-time': 'Part-time',
    'Overtime ready': 'Overtime ke liye taiyaar',
    'Rotational': 'Badalti shift',
    'Flexible': 'Flexible',
    'Shifts': 'Shifts',
    'Min 400': 'Kam se kam 400',
    'Max 900': 'Zyada se zyada 900',
    'Min 5': 'Kam se kam 5',
    'Max 50': 'Zyada se zyada 50',
    'Min 15000': 'Kam se kam 15000',
    'Max 30000': 'Zyada se zyada 30000',
    'Below 10th': '10vi se kam',
    '10th Pass': '10vi pass',
    '12th Pass': '12vi pass',
    'ITI / Diploma': 'ITI / Diploma',
    'Graduate': 'Graduate',
    'Post Graduate': 'Post Graduate',
    'Reset': 'Reset',
    'Date of birth': 'Janam tithi',
    'How well do you know English?': 'Aapko English kitni aati hai?',
    'Skill certificate': 'Hunar ka certificate',
    'Certificate name (e.g. ITI Electrician)':
        'Certificate ka naam (jaise ITI Electrician)',
    'What do you have?': 'Aapke paas kya-kya hai?',
    'Which shifts can you do?': 'Aap kaun-si shift kar sakte hain?',
    'How do you want to be paid?': 'Aap payment kaise chahte hain?',
    'Expected pay': 'Ummeed ki salary',
    'More about you': 'Aapke baare me aur',
    'These help employers find you. All optional.':
        'Inse maalik aapko dhoondh paate hain. Sab zaroori nahi.',
    'Pick date': 'Taareekh chunein',
    'Clear': 'Hatayein',
    // QA 7 Dec 2026: Karigars tabs.
    'No applications yet. Karigars who apply to your jobs will appear here.':
        'Abhi koi application nahi. Aapki job par apply karne wale karigar yahan dikhenge.',
    'No applications match your search or filters.':
        'Aapki search ya filters se koi application match nahi hui.',
    'Unlimited unlocks': 'Unlimited unlocks',
    '{count} unlock left': '{count} unlock baaki',
    '{count} unlocks left': '{count} unlocks baaki',
    'Renews {date}': '{date} ko renew',
    'Saved ({count})': 'Saved ({count})',
    '{count} application': '{count} application',
    '{count} applications': '{count} applications',
    'Review every candidate in one place.':
        'Saare candidates ek jagah dekhein.',
    'Your unlocked karigar contacts.': 'Aapke unlock kiye karigar contacts.',
    'Job under review': 'Job review mein hai',
    'Rejected by AI': 'AI ne reject kiya',
    'Rejected by you': 'Aapne reject kiya',
    'Skills don’t match': 'Skills match nahi',
    'Not enough experience': 'Experience kam hai',
    'Asks for more pay': 'Zyada salary maang raha hai',
    'Lives too far': 'Bahut door rehta hai',
    'Didn’t answer the phone': 'Phone nahi uthaya',
    'Position already filled': 'Position bhar gayi',
    'Low AI match': 'AI match kam',
    'Not interested (said on the AI call)':
        'Interest nahi (AI call par bataya)',
    'Already has a job (said on the AI call)':
        'Pehle se job hai (AI call par bataya)',
    'Think the AI got it wrong? Shortlist them again.':
        'Lagta hai AI galat hai? Dobara shortlist karein.',
    'Why? Only you see the reason. The karigar is just told they were not selected.':
        'Kyon? Wajah sirf aapko dikhegi. Karigar ko bas bataya jayega ki select nahi hua.',
    'Note (optional)': 'Note (zaroori nahi)',
    'Reason *': 'Wajah *',
    'Reschedule': 'Time badlein',
    'At workplace / site': 'Kaam ki jagah par',
    'New interview date': 'Interview ki nayi date',
    'New interview time': 'Interview ka naya time',
    'Pick a time in the future.': 'Aage ka time chunein.',
    'Matching skills': 'Milte hue skills',
    'Skills of all my live jobs': 'Meri sabhi live jobs ke skills',
    'Post a job to see karigars matching its skills.':
        'Job post karein, phir uske skills wale karigar dikhenge.',
    'Karigars with this craft, or who applied to a similar job.':
        'Is kaam wale karigar, ya jinhone aisi job par apply kiya.',
    'Payment received. We’ll notify you once it goes live.':
        'Payment mil gaya. Job live hote hi hum aapko batayenge.',
    'Changes saved. We’ll notify you once the updated job goes live.':
        'Badlav save ho gaye. Badli hui job live hote hi hum aapko batayenge.',
    'Welcome 👋': 'Swagat hai 👋',
    'AI calls karigars for you. Buy credits to use it.':
        'AI aapke liye karigaron ko call karta hai. Use karne ke liye credits khariden.',
    'Post a job and the karigars who apply show up here.':
        'Job post karein, apply karne wale karigar yahan dikhenge.',
    'No applicants yet. Matching karigars got your job alert.':
        'Abhi koi applicant nahi. Milte-julte karigaron ko job alert gaya hai.',
    'No live jobs. Tap Post Job above to reach karigars near you.':
        'Koi live job nahi. Paas ke karigaron tak pahunchne ke liye upar Post Job dabayein.',
    'Applied to {count} similar job': '{count} milti-julti job par apply kiya',
    'Applied to {count} similar jobs':
        '{count} milti-julti jobs par apply kiya',
    'Ends today': 'Aaj khatam',
    '{count} day left': '{count} din baaki',
    '{count} days left': '{count} din baaki',
    'renews {date}': '{date} ko renew',
    'ends {date}': '{date} ko khatam',
    'Job posts': 'Job posts',
    'Contact unlocks': 'Contact unlocks',
    '{count} left': '{count} baaki',
    '{used}/{limit} used': '{used}/{limit} use hue',
    '{count} AI credits': '{count} AI credits',
    'Running low · about {minutes} min of AI calls':
        'Kam bache hain · lagbhag {minutes} min ki AI calls',
    'About {minutes} min of AI calls': 'Lagbhag {minutes} min ki AI calls',
    'Buy credits': 'Credits kharidein',
    'View plans': 'Plans dekhein',
    'Renew': 'Renew karein',
    'The server is taking too long. Please try again.':
        'Server bahut der le raha hai. Dobara koshish karein.',
    'No internet connection. Check your internet and try again.':
        'Internet nahi hai. Internet check karke dobara koshish karein.',
    'Post a job — reach karigars near you instantly':
        'Job post karein — paas ke karigars tak turant pahunchein',
    'Post your job and reach thousands of work-ready karigars near you. Talk to them directly — no middlemen.':
        'Apni job post karein aur paas ke hazaron karigars tak pahunchein. Unse seedhe baat karein — koi middleman nahi.',
    'Settings': 'Settings',
    'Preferences': 'Pasand',
    'Language': 'Bhasha',
    'Choose language': 'Bhasha chunein',
    'Dark theme': 'Dark theme',
    'Applicant alerts': 'Applicant alerts',
    'Message alerts': 'Message alerts',
    'Account & Security': 'Account aur security',
    'Login & security': 'Login aur security',
    'Help & Support': 'Madad aur support',
    'Log out': 'Log out',
    'Log out?': 'Log out karein?',
    'AI credit history': 'AI credit history',
    'Credits added and spent on AI calls':
        'AI calls par jude aur kharch hue credits',
    'You will need an OTP to log in again.':
        'Dobara login karne ke liye OTP lagega.',
    'Home': 'Home',
    'Post': 'Post karein',
    'Karigars': 'Karigar',
    'Profile': 'Profile',
    'Find Karigars': 'Karigar khojein',
    'Find karigars': 'Karigar khojein',
    'Search skill, trade, name...': 'Skill, kaam ya naam khojein...',
    'All': 'Sabhi',
    'Apply': 'Laagu karein',
    'Apply filters': 'Filters laagu karein',
    'Clear filters': 'Filters hataein',
    'My Jobs': 'Meri jobs',
    'Post Job': 'Job post karein',
    'Business Profile': 'Business profile',
    'Edit Business Profile': 'Business profile badlein',
    'Shortlisted Karigars': 'Shortlist kiye karigar',
    'Reviews & Ratings': 'Reviews aur ratings',
    'Plans & Karigar Database': 'Plans aur karigar database',
    'Order History': 'Order history',
    'Invoices': 'Invoices',
    'Retry': 'Dobara try karein',
    'Save': 'Save karein',
    'Cancel': 'Cancel',
    'Continue': 'Aage badhein',
    'Update link is not available yet. Please try again later.':
        'Update link abhi available nahi hai. Thodi der baad try karein.',
    'Could not open the update link.': 'Update link nahi khul saka.',
    'New version available': 'Naya version aa gaya hai',
    'Update': 'Update karein',
    'Update required': 'Update zaroori hai',
    'Open': 'Kholein',
    'Unlock': 'Unlock karein',
    'e.g. hr@yourcompany.in': 'jaise hr@yourcompany.in',
    'Email verified': 'Email verify ho gaya',
    'Verify your email': 'Apna email verify karein',
    'Send again': 'Dobara bhejein',
    'Remove this shift': 'Ye shift hatayein',
    'From': 'Se',
    'Add another shift': 'Ek aur shift jodein',
    'Total working hours *': 'Kul kaam ke ghante *',
    'A day': 'Ek din mein',
    'A week': 'Ek hafte mein',
    'Core working time': 'Main kaam ka time',
    'When the karigar must be there. It has to fit inside the flexible hours.':
        'Jab karigar ka wahan hona zaroori hai. Ye flexible hours ke andar hona chahiye.',
    'Shortlisted karigars': 'Shortlisted karigar',
    'This applicant has not completed a profile yet.':
        'Is applicant ne abhi profile poori nahi ki hai.',
    'SAVED CANDIDATES': 'SAVED CANDIDATES',
    'Review your strongest candidates anytime.':
        'Apne sabse achhe candidates kabhi bhi dekhein.',
    'No saved karigars yet': 'Abhi koi karigar saved nahi hai',
    'Shortlist promising candidates from any job to find them here later.':
        'Kisi bhi job se achhe candidates shortlist karein, wo yahan milenge.',
    'Filter contacts': 'Contacts filter karein',
    'All jobs': 'Sabhi jobs',
    'Search name or phone': 'Naam ya phone se khojein',
    'Subscribe to a plan to unlock karigar contacts':
        'Karigar contacts kholne ke liye plan lein',
    'No contacts found. Try changing your filters or unlock a karigar contact.':
        'Koi contact nahi mila. Filters badlein ya kisi karigar ka contact unlock karein.',
    'Set your business location before using the distance filter.':
        'Distance filter se pehle apne business ki location set karein.',
    'Find': 'Khojein',
    'Undo': 'Undo',
    'No karigars found': 'Koi karigar nahi mila',
    '● Available': '● Available',
    'Filter karigars': 'Karigar filter karein',
    'Only KYC-verified': 'Sirf KYC verified',
    'Available now': 'Abhi available',
    'Post a job first, then invite karigars to it.':
        'Pehle job post karein, phir usmein karigar bulayein.',
    'Invite to which job?': 'Kis job ke liye bulayein?',
    'CONTACT & ACTIONS': 'CONTACT & ACTIONS',
    'Contact number': 'Contact number',
    'View database plans': 'Database plans dekhein',
    'Invite to job': 'Job ke liye bulayein',
    'About': 'Parichay',
    'Not provided': 'Nahi diya',
    'Work details': 'Kaam ki details',
    'Availability': 'Availability',
    'Distance': 'Doori',
    'Languages': 'Bhashayein',
    'Spoken languages': 'Boli jaane wali bhashayein',
    'Type a message...': 'Message likhein...',
    'Interview invitation sent.': 'Interview invite bhej diya.',
    'Hire offer sent.': 'Hire offer bhej diya.',
    'Applicant rejected.': 'Applicant reject kar diya.',
    'Monthly salary * (₹ / month)': 'Mahine ki salary * (₹ / mahina)',
    'Message (optional)': 'Message (optional)',
    'Enter a valid monthly salary.': 'Sahi monthly salary daalein.',
    'Seller': 'Seller',
    'Billed to': 'Bill kiske naam',
    'Email for your GST invoice': 'GST invoice ke liye email',
    'We will email each tax invoice to this address.':
        'Har tax invoice isi email par aayega.',
    'Not now': 'Abhi nahi',
    'Enter a valid email address.': 'Sahi email address daalein.',
    'Payment service is initializing. Fully restart the app and try again.':
        'Payment service shuru ho rahi hai. App poori tarah band karke phir kholein.',
    'AI call credits added.': 'AI call credits jud gaye.',
    'Job plans': 'Job plans',
    'Post jobs, see applicants and open the Karigar Database.':
        'Job post karein, applicants dekhein aur Karigar Database kholein.',
    'Database plans': 'Database plans',
    'Get karigar contacts on their own or alongside a job plan.':
        'Karigar contacts alag se ya job plan ke saath lein.',
    'AI call packs': 'AI call packs',
    'Recharge once for AI calling. Credits never renew automatically.':
        'AI calling ke liye ek baar recharge karein. Credits apne aap renew nahi hote.',
    'How credits work': 'Credits kaise kaam karte hain',
    'CURRENT PLAN': 'CURRENT PLAN',
    'Order history': 'Order history',
    'Waiting for the payment to finish.': 'Payment poora hone ka intezaar hai.',
    'No plan started. If money was deducted, Razorpay refunds it in 5–7 days.':
        'Plan shuru nahi hua. Paise kate hain to Razorpay 5–7 din mein lauta dega.',
    'Check your card / UPI mandate, or buy a plan again.':
        'Apna card / UPI mandate check karein, ya dobara plan lein.',
    'PAYMENTS & RENEWALS': 'PAYMENTS & RENEWALS',
    'Review payments and download invoices.':
        'Payments dekhein aur invoice download karein.',
    'No orders yet': 'Abhi koi order nahi',
    'Your plan checkouts, renewals and invoices will appear here.':
        'Aapke plan, renewals aur invoices yahan dikhenge.',
    'View': 'Dekhein',
    'No invoices yet': 'Abhi koi invoice nahi',
    'Tax invoices for paid plans appear here.':
        'Paid plans ke tax invoice yahan dikhte hain.',
    'Business verification is currently unavailable.':
        'Business verification abhi available nahi hai.',
    'Take a photo': 'Photo khinchein',
    'Choose a PDF or file': 'PDF ya file chunein',
    'File size must not exceed 5 MB.': 'File 5 MB se badi na ho.',
    'Select business type and complete business details.':
        'Business type chunein aur details poori karein.',
    'Hiring as': 'Kis taur par hire kar rahe hain',
    'I am hiring as *': 'Main kis taur par hire kar raha/rahi hoon *',
    'Choose "Hiring as" above to see the documents you need.':
        'Zaroori documents dekhne ke liye upar chunein ki aap kis taur par hire kar rahe hain.',
    'Choose the proof you are sending for residence proof.':
        'Address proof ke liye kaun sa document bhej rahe hain, chunein.',
    'Your business is verified. You can post jobs now.':
        'Aapka business verify ho gaya. Ab job post kar sakte hain.',
    'Aadhaar verified with DigiLocker.':
        'DigiLocker se Aadhaar verify ho gaya.',
    'Choose one': 'Ek chunein',
    'e.g. Sunita Sharma': 'jaise Sunita Sharma',
    'House, street, area, city': 'Makaan, gali, area, shehar',
    'Type Aadhaar number': 'Aadhaar number likhein',
    'Replace': 'Badlein',
    'Verify your Aadhaar with DigiLocker and our team has less to check.':
        'DigiLocker se Aadhaar verify kijiye, hamari team ko kam check karna padega.',
    'Verify with DigiLocker': 'DigiLocker se verify karein',
    'Name': 'Naam',
    'Role': 'Role',
    'Enter a name and valid 10-digit mobile number.':
        'Naam aur sahi 10 digit mobile number daalein.',
    'No team members yet.': 'Abhi team mein koi nahi.',
    'Choose at least one calling day.': 'Kam se kam ek calling day chunein.',
    'End time must be after start time.':
        'End time start time ke baad hona chahiye.',
    'AI call settings': 'AI call settings',
    'When to call': 'Kab call karein',
    'Call delay': 'Call delay',
    'Who gets an automatic call': 'Kise apne aap call jaye',
    'Minimum AI match score': 'Minimum AI match score',
    'Calling hours': 'Calling hours',
    'Start': 'Shuru',
    'End': 'Khatam',
    'Use platform hours': 'Platform ka time use karein',
    'Calling days': 'Calling days',
    'Calls due on another day move to your next selected day.':
        'Doosre din ki call aapke agle chune din par chali jaati hai.',
    'Daily call cap': 'Roz ki call limit',
    'Automatic calls only. Manual calls always ring now.':
        'Sirf automatic calls. Manual call turant lagti hai.',
    'Calls per job per day': 'Har job par roz ki calls',
    'AI reminder call': 'AI reminder call',
    'Call the karigar on the morning of a booked interview.':
        'Booked interview wale din subah karigar ko call karein.',
    'Choose when applicants receive AI calls':
        'Chunein ki applicants ko AI call kab jaye',
    'Delete account': 'Account delete karein',
    'Permanently remove your account and data':
        'Apna account aur data hamesha ke liye hatayein',
    'Delete your account?': 'Apna account delete karein?',
    'I understand this cannot be undone':
        'Main samajhta hoon ye wapas nahi hoga',
    'Could not delete the account. Please try again.':
        'Account delete nahi hua. Phir try karein.',
    'Close': 'Band karein',
    'Payment successful!': 'Payment ho gaya!',
    'Your plan is active now. Your tax invoice is available in Order history.':
        'Aapka plan chalu hai. Tax invoice Order history mein hai.',
    'View order history': 'Order history dekhein',
    'Back to plans': 'Plans par wapas',
    'Usually hiring for': 'Aam taur par inke liye hiring',
    'Active, closed & drafts': 'Active, band aur drafts',
    'Your job is saved in My Jobs, under Drafts. You can post it once your business is verified.':
        'Aapki job My Jobs ke Drafts mein save ho gayi hai. Business verify hone ke baad aap ise post kar sakte hain.',
    'Candidates saved across all jobs': 'Sabhi jobs se saved candidates',
    'How karigars rated you': 'Karigaron ne aapko kaisi rating di',
    'Subscriptions and karigar contacts': 'Subscriptions aur karigar contacts',
    'Payments, renewals and tax invoices':
        'Payments, renewals aur tax invoices',
    'View and download tax invoices': 'Tax invoice dekhein aur download karein',
    'Language, security, theme': 'Bhasha, security, theme',
    'Verified Employer': 'Verified Employer',
    'GST verified': 'GST verified',
    'Enter a valid email address for invoices.':
        'Invoice ke liye sahi email daalein.',
    'Logo size must not exceed 2 MB.': 'Logo 2 MB se bada na ho.',
    'Logo updated.': 'Logo update ho gaya.',
    'Add your email to receive PDF invoices. Add GSTIN and state for correct GST on your invoices.':
        'PDF invoice paane ke liye email jodein. Sahi GST ke liye GSTIN aur state jodein.',
    'Add category': 'Category jodein',
    'Type a city name': 'Shehar ka naam likhein',
    'Pin office / site location': 'Office / site location pin karein',
    'Tap anywhere on the map to set your exact location.':
        'Sahi location ke liye map par kahin bhi tap karein.',
    'Recharge packs': 'Recharge packs',
    'AI CALL CREDITS': 'AI CALL CREDITS',
    'PREPAID': 'PREPAID',
    'Your credit balance is running low.': 'Aapke credits kam bache hain.',
    'Credit history': 'Credit history',
    'Credits added!': 'Credits jud gaye!',
    'YOUR NEW BALANCE': 'YOUR NEW BALANCE',
    'Your GST invoice will be sent to your billing email.':
        'GST invoice aapke billing email par bheja jayega.',
    'View AI credits': 'AI credits dekhein',
    'e.g. Wants ₹30,000, we pay ₹18,000':
        'jaise ₹30,000 maange, hum ₹18,000 dete hain',
    'How': 'Kaise',
    'Note for the karigar (optional)': 'Karigar ke liye note (optional)',
    'e.g. Ask for Ramesh at gate 2': 'jaise gate 2 par Ramesh se milein',
    'Reporting time or site instructions':
        'Pahunchne ka time ya site ki jaankari',
    'Cancel this interview?': 'Ye interview cancel karein?',
    '{name} will be told the interview is cancelled. They stay shortlisted.':
        '{name} ko bataya jayega ki interview cancel ho gaya. Wo shortlist mein rahenge.',
    'Keep it': 'Rehne dein',
    'Interview cancelled.': 'Interview cancel ho gaya.',
    'We will rank relevant karigars for this job.':
        'Hum is job ke liye sahi karigar rank karke dikhayenge.',
    'How many karigars?': 'Kitne karigar?',
    'Schedule AI screening call': 'AI screening call book karein',
    'Book a screening call for selected matches':
        'Chune gaye karigaron ke liye screening call book karein',
    'Invite message (optional)': 'Invite message (optional)',
    'We found your profile suitable for this job.':
        'Aapki profile is job ke liye sahi lagi.',
    'Find matching karigars': 'Matching karigar khojein',
    'Done': 'Ho gaya',
    'Resume saved.': 'Resume save ho gaya.',
    'This job is being checked right now. Please try again in a minute.':
        'Is job ki abhi jaanch ho rahi hai. Ek minute baad try karein.',
    'Share link is not available.': 'Share link available nahi hai.',
    'Share link copied.': 'Share link copy ho gaya.',
    'Job closed.': 'Job band ho gayi.',
    'No applicants yet': 'Abhi koi applicant nahi',
    'Schedule interview': 'Interview fix karein',
    'Change interview': 'Interview badlein',
    'Send interview invite': 'Interview invite bhejein',
    'Save changes': 'Changes save karein',
    'At workplace': 'Kaam ki jagah par',
    'Phone call': 'Phone call',
    'Video call': 'Video call',
    'Change': 'Badlein',
    'Cancel interview': 'Interview cancel karein',
    'The karigar withdrew this application.':
        'Karigar ne ye application wapas le li.',
    'This job is closed.': 'Ye job band hai.',
    'Withdrawn': 'Wapas liya',
    '{score}% match': '{score}% match',
    'AI match': 'AI match',
    'Nothing to show': 'Dikhane ko kuch nahi',
    'Where is the work?': 'Kaam kahan hai?',
    'Where the karigar comes to work. The map pin follows it.':
        'Jahan karigar kaam par aayega. Map pin isi par rahega.',
    'Pay': 'Salary',
    'Bonus / incentive on top': 'Upar se bonus / incentive',
    'Per-piece rate, overtime, festival bonus…':
        'Piece rate, overtime, festival bonus…',
    'Note for karigars': 'Karigaron ke liye note',
    '(optional)': '(optional)',
    'Get karigars from': 'Karigar kahan se chahiye',
    'Nearby': 'Aas-paas',
    'From a city': 'Kisi shehar se',
    'Range': 'Range',
    'Searching…': 'Khoj rahe hain…',
    'Karigars living anywhere in this city see the job and get its alert.':
        'Is shehar mein kahin bhi rehne wale karigar job dekhenge aur alert paayenge.',
    'Can candidates from other cities or states also apply if they are willing to relocate to the job location?':
        'Kya doosre shehar ya state ke log, jo yahan aakar rehne ko taiyaar hain, apply kar sakte hain?',
    'Tap the skills the karigar must know, or add your own.':
        'Jo skills karigar ko aana zaroori hai un par tap karein, ya apni jodein.',
    'Qualification': 'Padhai',
    'Certification': 'Certificate',
    'More filters': 'Aur filters',
    'Add these only if they really matter — each one leaves some karigars out.':
        'Ye tabhi jodein jab sach mein zaroori hon — har ek se kuch karigar chhoot jaate hain.',
    'Languages they speak': 'Wo kaun si bhasha bolte hain',
    'Remove language filter': 'Language filter hatayein',
    'They must have': 'Unke paas zaroori hai',
    'Working hours': 'Kaam ke ghante',
    'Give the real timings and days, or karigars may not join.':
        'Sahi time aur din batayein, warna karigar shayad na aayein.',
    'Where will the karigar work?': 'Karigar kahan kaam karega?',
    'The interview is at the work address': 'Interview kaam ki jagah par hai',
    'The interview is on a phone or video call.':
        'Interview phone ya video call par hai.',
    'Perks': 'Perks',
    'Does the Karigar need to pay any fee or deposit to join?':
        'Kya join karne ke liye karigar ko koi fee ya deposit dena hai?',
    'No — free to join': 'Nahi — join karna free hai',
    'Yes — the karigar pays a fee': 'Haan — karigar fee dega',
    'Jobs that ask karigars for a fee or deposit are checked by our team before they go live, usually within a working day.':
        'Fee ya deposit maangne wali jobs hamari team check karti hai, aam taur par ek working day mein.',
    'Edit': 'Edit',
    'Karigars ready for this job': 'Is job ke liye taiyaar karigar',
    'This is how karigars will see your job. Tap Edit to change a part.':
        'Karigar aapki job aise dekhenge. Kuch badalne ke liye Edit dabayein.',
    'How should karigars reach you?': 'Karigar aapse kaise contact karein?',
    'Apply in the app': 'App mein apply karein',
    'Call me directly': 'Mujhe seedha call karein',
    'Both': 'Dono',
    'Contact person': 'Contact person',
    'Contact person *': 'Contact person *',
    'Fill from my business profile': 'Meri business profile se bharein',
    'The company or office address: it can be different from where the work is. These contact details show on the job post.':
        'Company ya office ka address: ye kaam ki jagah se alag ho sakta hai. Ye contact details job post par dikhengi.',
    'When do you need the candidate to join?': 'Candidate kab se join kare?',
    'You can close it earlier from My Jobs.':
        'Aap ise My Jobs se pehle bhi band kar sakte hain.',
    '⚠ Never ask a karigar for money that is not written on this job. Jobs that do are taken down.':
        '⚠ Karigar se wo paisa kabhi na maangein jo is job par likha nahi hai. Aisi job hata di jaati hai.',
    'Could not load cities.': 'Shehar load nahi hue.',
    'Enter a job title.': 'Job title likhein.',
    'Complete all required job details.':
        'Job ki saari zaroori details bharein.',
    'Maximum wage cannot be lower than minimum wage.':
        'Max salary min salary se kam nahi ho sakti.',
    'Choose a range between 1 and 50 km.': '1 se 50 km ke beech range chunein.',
    'Pick the city the karigars should come from.':
        'Wo shehar chunein jahan se karigar chahiye.',
    'Enter the fee amount.': 'Fee amount daalein.',
    'Age must be 18–70 and the maximum cannot be lower than minimum.':
        'Umar 18–70 ho aur max, min se kam na ho.',
    'Maximum experience cannot be lower than minimum experience.':
        'Max experience min se kam nahi ho sakta.',
    'Enter both shift start and end times, or leave both blank.':
        'Shift ka start aur end dono time daalein, ya dono khaali chhodein.',
    'Enter both core working hours.': 'Main kaam ke dono time daalein.',
    'Okay': 'Theek hai',
    'View my jobs': 'Meri jobs dekhein',
    'AI call credits needed': 'AI call credits chahiye',
    'Recharge credits': 'Credits recharge karein',
    'Enter a job title first.': 'Pehle job title likhein.',
    'No description suggestion is available right now.':
        'Abhi koi description suggestion nahi hai.',
    'Choose a description': 'Description chunein',
    'Options are not available yet. Please try again.':
        'Options abhi nahi aaye. Phir try karein.',
    'Type job title': 'Job title likhein',
    'AI help': 'AI help',
    'AI shortlist': 'AI shortlist',
    'Recharge': 'Recharge',
    'Your AI preferences are applied when you save or publish this job.':
        'Job save ya publish karne par aapki AI settings lagu hongi.',
    'Please fix these details': 'Please ye details theek karein',
    'No matching karigars are available right now.':
        'Abhi koi matching karigar nahi hai.',
    'AI screening conversation': 'AI screening baatcheet',
    'AI call summary': 'AI call summary',
    'The conversation is not available yet.':
        'Baatcheet abhi available nahi hai.',
    'Call recording': 'Call recording',
    'Call now': 'Abhi call karein',
    'The AI will call the karigar now.': 'AI abhi karigar ko call karega.',
    'Pick date and time': 'Date aur time chunein',
    'Calls run between 10 AM and 7 PM IST.':
        'Calls subah 10 se shaam 7 baje (IST) ke beech hoti hain.',
    'Not enough AI call credits': 'AI call credits kam hain',
    'Cancel booked call': 'Booked call cancel karein',
    'AI INTERVIEWS': 'AI INTERVIEWS',
    'Keep candidate conversations moving forward.':
        'Candidates se baat aage badhate rahein.',
    'INTERVIEW STATUS': 'INTERVIEW STATUS',
    'Confirm': 'Confirm karein',
    'No interviews here': 'Yahan koi interview nahi',
    'AI interview calls will appear here as candidates move forward.':
        'Candidates aage badhenge to AI interview calls yahan dikhengi.',
    'A new OTP has been sent.': 'Naya OTP bhej diya gaya hai.',
    'Enter the 10 digit mobile': '10 digit mobile number daalein',
    'Applicant alerts will be sent to this number.':
        'Applicant alerts isi number par aayenge.',
    'Could not load cities. Please try again.':
        'Shehar load nahi hue. Phir try karein.',
    'Turn on device location to use your current location.':
        'Current location ke liye phone ki location on karein.',
    'Location permission is needed to use your current location.':
        'Current location ke liye location permission chahiye.',
    'We could not detect your state. Select it manually.':
        'Aapka state pata nahi chala. Khud chunein.',
    'Unable to detect your location. Please try again.':
        'Location pata nahi chali. Phir try karein.',
    'Tell us about yourself': 'Apne baare mein batayein',
    'Karigars will see this contact name on your job posts.':
        'Karigar aapki job post par yahi contact naam dekhenge.',
    'Tell us about your work': 'Apne kaam ke baare mein batayein',
    'This helps us show you the right karigars.':
        'Isse hum aapko sahi karigar dikha payenge.',
    'Tell us about your business': 'Apne business ke baare mein batayein',
    'This appears on your public employer profile.':
        'Ye aapki public profile par dikhega.',
    'Select industry': 'Industry chunein',
    'Where are you based?': 'Aap kahan se hain?',
    'Select a state first.': 'Pehle state chunein.',
    'Select a city first.': 'Pehle shehar chunein.',
    'What kind of karigars do you hire?':
        'Aap kis tarah ke karigar rakhte hain?',
    'Select the skills you usually hire for. You can choose multiple.':
        'Jin skills ke liye aam taur par hiring karte hain, chunein. Kai chun sakte hain.',
    'No suggested skills are available for this work type. Add the skills you need below.':
        'Is kaam ke liye koi suggested skill nahi hai. Neeche apni skills jodein.',
    'Add a skill': 'Skill jodein',
    'e.g. Water tank cleaning': 'jaise paani ki tanki saaf karna',
    'Verify your identity': 'Apni pehchaan verify karein',
    'Add your personal and residence proof. The app opens as soon as you send them.':
        'Pehchaan aur address ka proof lagayein. Bhejte hi app khul jayega.',
    // 29 Dec 2026: GST is optional.
    "I don't have a GST":
        'Mere paas GST nahi hai',
    'That is fine. Enter your business PAN and continue.':
        'Koi baat nahi. Apna business PAN likhein aur aage badhein.',
    'What else do you give?':
        'Saath mein aur kya dete hain?',
    'Tick each one the karigar gets besides the pay.':
        'Salary ke alawa karigar ko jo milta hai, us par tick karein.',
    'Per-piece rate, performance or festival bonus…':
        'Per-piece rate, performance ya tyohaar bonus…',
    'Overtime pay':
        'Overtime ka paisa',
    'Travel allowance':
        'Travel allowance',
    'Accommodation':
        'Rehne ki jagah',
    'GST number (optional)':
        'GST number (zaroori nahi)',
    'No GST? Leave this empty.':
        'GST nahi hai? Ise khali chhod dein.',
    'You can submit without it. Another business proof is optional.':
        'Iske bina bhi bhej sakte hain. Business ka koi aur proof dena zaroori nahi.',
    'Document you have instead':
        'Iski jagah kaun sa document hai',
    'Number on that document':
        'Us document ka number',
    "I don't have this":
        'Ye mere paas nahi hai',
    'Document you have instead *':
        'Iski jagah kaun sa document hai *',
    'Choose the document you are sending instead.':
        'Jo document bhej rahe hain wo chunein.',
    'Number on that document *':
        'Us document ka number *',
    'Enter the number of the document you are sending instead.':
        'Jo document bhej rahe hain uska number likhein.',
    'Upload a photo of the document you are sending instead.':
        'Jo document bhej rahe hain uski photo lagayein.',
    'Send your documents to finish signing up.':
        'Sign-up poora karne ke liye apne documents bhejein.',
    'Personal proof': 'ID proof',
    'Aadhaar or another identity document': 'Aadhaar ya koi aur ID document',
    'Residence proof': 'Address proof',
    'A document showing your current address': 'Current address wala document',
    'Add proofs now': 'Abhi proof jodein',
    'Verify your business': 'Apna business verify karein',
    'Add your GST or business PAN, then photos of your documents. The app opens as soon as you send them.':
        'GST ya business PAN likhein, phir documents ki photo lagayein. Bhejte hi app khul jayega.',
    'Upload PAN card (and GST, if you have one)':
        'PAN card upload karein (GST hai to woh bhi)',
    'Either one is enough here. In the next step the PAN card is needed; the GST is not.':
        'Yahan koi ek kaafi hai. Agle step mein PAN card zaroori hai, GST nahi.',
    'JPG / PNG / PDF · max 5MB': 'JPG / PNG / PDF · max 5MB',
    'Complete your profile': 'Apni profile poori karein',
    '1 view': '1 view',
    '{count} views': '{count} views',
    'Up to 1 year': '1 saal tak',
    'Applicant moved back to pending.': 'Applicant wapas pending mein.',
    'Monthly pay can be at most ₹5,00,000.':
        'Mahine ki salary max ₹5,00,000 ho sakti hai.',
    'Shortlisted ★': 'Shortlisted ★',
    '{count} live job': '{count} live job',
    '{count} live jobs': '{count} live jobs',
    'AI Interviews': 'AI Interviews',
    'AI Credits': 'AI Credits',
    'AI checked': 'AI se check hui',
    'Basic check': 'Basic check',
    'Unclear': 'Clear nahi',
    'Business & hiring': 'Business aur hiring',
    'Account': 'Account',
    'Billing': 'Billing',
    'Help & legal': 'Madad aur niyam',
    'Support': 'Support',
    'Unlocks': 'Unlock',
    'AI credits': 'AI credits',
    'Open job': 'Job kholein',
    'Database': 'Database',
    'Rejected': 'Rejected',
    'Applicants': 'Applicants',
    'City': 'Shehar',
    'Address / landmark': 'Address / landmark',
    'Shop no., street, area or nearby landmark':
        'Dukaan number, gali, area ya paas ka landmark',
    'About the business': 'Business ke baare mein',
    'Job': 'Job',
    'KYC Verification': 'KYC verification',
    'Mobile number': 'Mobile number',
    'Select state': 'State chunein',
    'Area / locality': 'Area / locality',
    'Select area': 'Area chunein',
    'State': 'State',
    'Remove': 'Hatayein',
  };

  static const _hi = <String, String>{
    'Settings': 'सेटिंग्स',
    'Preferences': 'पसंद',
    'Language': 'भाषा',
    'Choose language': 'भाषा चुनें',
    'Dark theme': 'डार्क थीम',
    'Switch to a darker screen': 'गहरी रंग वाली स्क्रीन इस्तेमाल करें',
    'Applicant alerts': 'आवेदक सूचनाएं',
    'Get notified on new applications': 'नए आवेदनों की सूचना पाएं',
    'Message alerts': 'संदेश सूचनाएं',
    'Get notified about worker messages': 'कारीगर के संदेशों की सूचना पाएं',
    'Get notified about karigar messages': 'कारीगर के संदेशों की सूचना पाएं',
    'Account & Security': 'खाता और सुरक्षा',
    'Login & security': 'लॉगिन और सुरक्षा',
    'OTP · device sessions': 'OTP · डिवाइस सेशन',
    'Team members': 'टीम सदस्य',
    'Add recruiters to your account': 'अपने खाते में रिक्रूटर जोड़ें',
    'Terms & Privacy': 'नियम और गोपनीयता',
    'Help & Support': 'मदद और सहायता',
    'Log out': 'लॉग आउट',
    'Log out?': 'लॉग आउट करें?',
    'AI credit history': 'AI क्रेडिट का हिसाब',
    'Credits added and spent on AI calls':
        'AI कॉल पर जुड़े और खर्च हुए क्रेडिट',
    'You will need an OTP to log in again.':
        'दोबारा लॉगिन करने के लिए OTP लगेगा।',
    'Super Karigar Employer': 'सुपर कारीगर एम्प्लॉयर',
    'Home': 'होम',
    'Post': 'पोस्ट करें',
    'Karigars': 'कारीगर',
    'Profile': 'प्रोफाइल',
    'Welcome back 👋': 'वापस आने पर स्वागत है 👋',
    'Active Jobs': 'चालू जॉब्स',
    'Total Applicants': 'कुल आवेदक',
    'Shortlisted': 'शॉर्टलिस्टेड',
    'Hired': 'नियुक्त',
    'Recent applicants': 'हाल के आवेदक',
    'Your active jobs': 'आपकी चालू जॉब्स',
    'Hiring today?': 'आज भर्ती करनी है?',
    'Post a job — reach karigars near you instantly':
        'जॉब पोस्ट करें — पास के कारीगरों तक तुरंत पहुंचें',
    'The server is taking too long. Please try again.':
        'सर्वर बहुत देर ले रहा है। दोबारा कोशिश करें।',
    'No internet connection. Check your internet and try again.':
        'इंटरनेट कनेक्शन नहीं है। इंटरनेट जांचें और फिर कोशिश करें।',
    'Post your job and reach thousands of work-ready karigars near you. Talk to them directly — no middlemen.':
        'अपनी जॉब पोस्ट करें और पास के हज़ारों काम के लिए तैयार कारीगरों तक पहुंचें। उनसे सीधे बात करें — कोई बिचौलिया नहीं।',
    'Post Job': 'जॉब पोस्ट करें',
    'Retry': 'फिर कोशिश करें',
    'Buy': 'खरीदें',
    'Verify': 'सत्यापित करें',
    'See all →': 'सभी देखें →',
    'Hire': 'नियुक्त करें',
    'Contact unlocked.': 'संपर्क अनलॉक हो गया।',
    'Applicant shortlisted.': 'आवेदक शॉर्टलिस्ट हो गया।',
    'Hire applicant?': 'आवेदक को नियुक्त करें?',
    'The karigar will receive your hire offer.':
        'कारीगर को आपका नियुक्ति प्रस्ताव मिलेगा।',
    'Cancel': 'रद्द करें',
    'Send offer': 'प्रस्ताव भेजें',
    'My Jobs': 'मेरी जॉब्स',
    'Active': 'चालू',
    'Closed': 'बंद',
    'Drafts': 'ड्राफ्ट',
    'Business Profile': 'बिज़नेस प्रोफाइल',
    'Edit Business Profile': 'बिज़नेस प्रोफाइल बदलें',
    'Business Verification': 'बिज़नेस सत्यापन',
    'Shortlisted Karigars': 'शॉर्टलिस्ट किए कारीगर',
    'Reviews & Ratings': 'रेटिंग और समीक्षा',
    'At workplace / Site': 'कार्यस्थल / साइट पर',
    'Work from home': 'घर से काम',
    'Both (Site & Home)': 'दोनों (साइट और घर)',
    'Interview in person': 'आमने-सामने इंटरव्यू',
    'Interview on phone / video': 'फ़ोन / वीडियो पर इंटरव्यू',
    'Interview in person or on phone / video':
        'आमने-सामने या फ़ोन / वीडियो पर इंटरव्यू',
    'Strong match': 'बहुत अच्छा मेल',
    'Good match': 'अच्छा मेल',
    'Maybe': 'शायद',
    'Weak match': 'कम मेल',
    'AI match': 'AI मेल',
    'monthly': 'महीना',
    'daily': 'दिन',
    'weekly': 'हफ़्ता',
    'hourly': 'घंटा',
    'month': 'महीना',
    'day': 'दिन',
    'Not disclosed': 'नहीं बताया',
    '{count} opening': '{count} पद',
    '{count} openings': '{count} पद',
    'Performance': 'प्रदर्शन',
    'Views': 'देखा गया',
    'Applied': 'आवेदन किया',
    'AI shortlist from database': 'डेटाबेस से AI शॉर्टलिस्ट',
    'Everyone who reached each step. A hired karigar also counts as shortlisted.':
        'हर चरण तक पहुंचे सभी लोग। नियुक्त कारीगर शॉर्टलिस्ट में भी गिना जाता है।',
    'Draft': 'ड्राफ्ट',
    'AI screening call': 'AI स्क्रीनिंग कॉल',
    'View conversation': 'बातचीत देखें',
    'Monthly pay looks too high. Check the amount.':
        'मासिक वेतन बहुत ज़्यादा लग रहा है। राशि जांचें।',
    'Tap the map to move the pin': 'पिन हटाने के लिए मैप पर टैप करें',
    'Pin set for this work location. Tap the map to move it.':
        'काम की जगह का पिन लग गया। बदलने के लिए मैप पर टैप करें।',
    'Pick the state and city, then tap the map on the exact spot.':
        'राज्य और शहर चुनें, फिर मैप पर सही जगह टैप करें।',
    'Chat': 'चैट',
    'Phone call': 'फ़ोन कॉल',
    'In-app message': 'ऐप में संदेश',
    'Quick message': 'तुरंत संदेश',
    'Offer sent': 'प्रस्ताव भेजा गया',
    'Interested': 'रुचि है',
    'Completed': 'पूरा हुआ',
    'Dialing': 'कॉल लग रही है',
    'Not interested': 'रुचि नहीं',
    'Unlock contact': 'संपर्क अनलॉक करें',
    'Industry *': 'उद्योग *',
    'Remove': 'हटाएं',
    'Skills': 'कौशल',
  };
}

extension AppStringsContext on BuildContext {
  String tr(String source) => AppStrings.text(this, source);

  /// [tr] with `{name}` placeholders filled in after translating.
  String trArgs(String source, Map<String, String> values) {
    var text = tr(source);
    values.forEach((key, value) => text = text.replaceAll('{$key}', value));
    return text;
  }

  /// The server's pay line ("₹23,400 – ₹28,600 / monthly") with its period
  /// word translated; the server always answers in English.
  String trWage(String label) => label
      .replaceAllMapped(
        RegExp(r'/ (monthly|daily|weekly|hourly|month|day)$'),
        (m) => '/ ${tr(m[1]!)}',
      )
      .replaceFirst('Not disclosed', tr('Not disclosed'));

  /// "1 opening", "3 openings", translated.
  String trOpenings(int count) => trArgs(
    count == 1 ? '{count} opening' : '{count} openings',
    {'count': '$count'},
  );
}
