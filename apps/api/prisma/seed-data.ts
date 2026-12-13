/** Static seed content (spec §5, §7.1, §7.3). Shared by the seed script and tests. */

const LIKERT_0_3 = [
  { value: 0, label: 'Not at all', labelBn: 'একদম না' },
  { value: 1, label: 'Several days', labelBn: 'কয়েক দিন' },
  { value: 2, label: 'More than half the days', labelBn: 'অর্ধেকের বেশি দিন' },
  { value: 3, label: 'Nearly every day', labelBn: 'প্রায় প্রতিদিন' },
];
const YES_SOME_NO = [
  { value: 'yes', label: 'Yes', labelBn: 'হ্যাঁ' },
  { value: 'some', label: 'Some', labelBn: 'কিছুটা' },
  { value: 'no', label: 'No', labelBn: 'না' },
];

export interface SeedQuestion {
  key: string;
  text: string;
  textBn?: string;
  answerType: 'slider' | 'faces' | 'choice' | 'likert_0_3' | 'yes_no';
  options?: unknown;
  isSafetyItem?: boolean;
}

export const DAILY: SeedQuestion[] = [
  { key: 'sleep_hours', text: 'How many hours did you sleep?', textBn: 'আপনি কত ঘণ্টা ঘুমিয়েছেন?', answerType: 'slider', options: { min: 0, max: 12, step: 0.5 } },
  {
    key: 'mood', text: 'How are you feeling right now?', textBn: 'এই মুহূর্তে আপনি কেমন বোধ করছেন?', answerType: 'faces',
    options: { min: 1, max: 5, labels: ['Very low', 'Low', 'Okay', 'Good', 'Very good'] },
  },
  { key: 'meals', text: 'Did you eat your regular meals?', textBn: 'আপনি কি নিয়মিত খাবার খেয়েছেন?', answerType: 'choice', options: YES_SOME_NO },
  { key: 'activity', text: 'Did you do your normal activities (study, work, chores)?', textBn: 'আজ কি স্বাভাবিক কাজগুলো (পড়াশোনা, কাজ, ঘরের কাজ) করেছেন?', answerType: 'choice', options: YES_SOME_NO },
  { key: 'contact', text: 'Did you go out or talk to someone today?', textBn: 'আজ কি বাইরে গিয়েছেন বা কারো সাথে কথা বলেছেন?', answerType: 'yes_no' },
];

export const WEEKLY_PROMPT = 'Over the last week, how often have you been bothered by any of the following?';
export const WEEKLY: SeedQuestion[] = [
  { key: 'weekly_q1', text: 'Little interest or pleasure in doing things', textBn: 'কাজে আগ্রহ বা আনন্দ কম পাওয়া', answerType: 'likert_0_3', options: LIKERT_0_3 },
  { key: 'weekly_q2', text: 'Felt down, sad or hopeless', textBn: 'মন খারাপ, দুঃখী বা হতাশ লাগা', answerType: 'likert_0_3', options: LIKERT_0_3 },
  { key: 'weekly_q3', text: 'Felt nervous, anxious or on edge', textBn: 'নার্ভাস, উদ্বিগ্ন বা অস্থির লাগা', answerType: 'likert_0_3', options: LIKERT_0_3 },
  { key: 'weekly_q4', text: 'Felt tired or had little energy, even after resting', textBn: 'বিশ্রামের পরেও ক্লান্ত লাগা বা শক্তি কম থাকা', answerType: 'likert_0_3', options: LIKERT_0_3 },
  {
    key: 'weekly_q5', text: 'Thoughts of self-harm or being better off dead', textBn: 'নিজের ক্ষতি করার বা মরে গেলে ভালো হতো এমন চিন্তা',
    answerType: 'likert_0_3', options: LIKERT_0_3, isSafetyItem: true,
  },
];

// Weekly Progress, scoring key wp-v1 (replaces the daily and weekly check-ins). Same wording as the
// 20261213120100_weekly_progress_data migration, which adds it to existing databases.
// Bangla wording: to be reviewed by a native speaker.
export const WP_INTRO = 'Take a minute to look back on the past 7 days. There are no right or wrong answers.';
export const WP_INTRO_BN = 'এক মিনিট সময় নিয়ে গত ৭ দিনের কথা ভাবুন। এখানে কোনো উত্তরই ভুল বা ঠিক নয়।';
export const WEEKLY_PROGRESS: SeedQuestion[] = [
  {
    key: 'wp_overall', text: 'Over the past 7 days, how would you rate your overall mental and emotional health?',
    textBn: 'গত ৭ দিনে আপনার সামগ্রিক মানসিক ও আবেগের অবস্থা কেমন ছিল?', answerType: 'choice',
    options: [{ value: 0, label: 'Good', labelBn: 'ভালো' }, { value: 1, label: 'Okay', labelBn: 'মোটামুটি' }, { value: 2, label: 'Not so good', labelBn: 'খুব একটা ভালো না' }, { value: 3, label: 'Poor', labelBn: 'খারাপ' }],
  },
  {
    key: 'wp_sleep', text: 'Over the past 7 days, how often did you have trouble with sleep — falling asleep, staying asleep, waking too early, or sleeping much more than usual?',
    textBn: 'গত ৭ দিনে কতবার ঘুম নিয়ে সমস্যা হয়েছে — ঘুম আসতে দেরি, ঘুম ভেঙে যাওয়া, খুব ভোরে উঠে পড়া, বা স্বাভাবিকের চেয়ে অনেক বেশি ঘুমানো?', answerType: 'likert_0_3', options: LIKERT_0_3,
  },
  {
    key: 'wp_interest', text: 'Over the past 7 days, how often did you have little interest or pleasure in doing things you usually enjoy?',
    textBn: 'গত ৭ দিনে কতবার এমন হয়েছে যে সাধারণত যা করতে ভালো লাগে, তাতে আগ্রহ বা আনন্দ কম পেয়েছেন?', answerType: 'likert_0_3', options: LIKERT_0_3,
  },
  {
    key: 'wp_energy', text: 'Over the past 7 days, how often did you feel tired or low on energy, so that studying, work or daily tasks felt hard to get through?',
    textBn: 'গত ৭ দিনে কতবার এতটা ক্লান্ত বা শক্তিহীন লেগেছে যে পড়াশোনা, কাজ বা প্রতিদিনের কাজ শেষ করা কঠিন মনে হয়েছে?', answerType: 'likert_0_3', options: LIKERT_0_3,
  },
  {
    key: 'wp_mood', text: 'Over the past 7 days, how often did you feel down, sad, or hopeless?',
    textBn: 'গত ৭ দিনে কতবার মন খারাপ, দুঃখ বা হতাশা লেগেছে?', answerType: 'likert_0_3', options: LIKERT_0_3,
  },
  {
    key: 'wp_sleep_detail', text: 'Mostly:', textBn: 'বেশিরভাগ সময়:', answerType: 'choice',
    options: [{ value: 'too_little', label: 'Sleeping too little', labelBn: 'খুব কম ঘুম' }, { value: 'too_much', label: 'Sleeping too much', labelBn: 'খুব বেশি ঘুম' }, { value: 'broken', label: 'Broken sleep', labelBn: 'ঘুম বারবার ভেঙে যাওয়া' }],
  },
  {
    key: 'wp_safety', text: "In the past 7 days, have you had thoughts that you'd be better off dead, or of hurting yourself?",
    textBn: 'গত ৭ দিনে কি কখনো মনে হয়েছে যে মরে গেলে ভালো হতো, বা নিজেকে আঘাত করার কথা ভেবেছেন?', answerType: 'choice', isSafetyItem: true,
    options: [{ value: 'no', label: 'No', labelBn: 'না' }, { value: 'yes', label: 'Yes', labelBn: 'হ্যাঁ' }, { value: 'declined', label: "I'd rather not say", labelBn: 'বলতে চাই না' }],
  },
];

// PHQ-9 and GAD-7 (public-domain instruments). Bangla text intentionally left empty:
// use a published, validated Bangla translation rather than an ad-hoc one.
export const PHQ9: SeedQuestion[] = [
  'Little interest or pleasure in doing things',
  'Feeling down, depressed, or hopeless',
  'Trouble falling or staying asleep, or sleeping too much',
  'Feeling tired or having little energy',
  'Poor appetite or overeating',
  'Feeling bad about yourself — or that you are a failure or have let yourself or your family down',
  'Trouble concentrating on things, such as reading the newspaper or watching television',
  'Moving or speaking so slowly that other people could have noticed? Or the opposite — being so fidgety or restless that you have been moving around a lot more than usual',
  'Thoughts that you would be better off dead or of hurting yourself in some way',
].map((text, i) => ({ key: `phq9_${i + 1}`, text, answerType: 'likert_0_3' as const, options: LIKERT_0_3, isSafetyItem: i === 8 }));

export const GAD7: SeedQuestion[] = [
  'Feeling nervous, anxious or on edge',
  'Not being able to stop or control worrying',
  'Worrying too much about different things',
  'Trouble relaxing',
  'Being so restless that it is hard to sit still',
  'Becoming easily annoyed or irritable',
  'Feeling afraid as if something awful might happen',
].map((text, i) => ({ key: `gad7_${i + 1}`, text, answerType: 'likert_0_3' as const, options: LIKERT_0_3 }));

export const MONTHLY_EXTRA: SeedQuestion[] = [
  { key: 'extra_sleep', text: 'How has your sleep been this month?', answerType: 'faces', options: { min: 1, max: 5 } },
  { key: 'extra_appetite', text: 'How has your appetite been this month?', answerType: 'faces', options: { min: 1, max: 5 } },
  { key: 'extra_energy', text: 'How has your energy been this month?', answerType: 'faces', options: { min: 1, max: 5 } },
];

/** The 5 baseline questions shown right after sign-up (keys match the full PHQ-9/GAD-7). */
export const BASELINE: SeedQuestion[] = [PHQ9[0], PHQ9[1], GAD7[0], GAD7[1], PHQ9[8]];

export const QUESTION_SETS = [
  // Legacy (inactive): kept so old check-ins stay readable.
  { type: 'daily', questions: DAILY, isActive: false },
  { type: 'weekly', questions: WEEKLY, isActive: false },
  { type: 'weekly_progress', questions: WEEKLY_PROGRESS, scoringKey: 'wp-v1' },
  // Sign-up screening: PHQ-4 (PHQ-2 + GAD-2) plus the PHQ-9 self-harm item, asked last.
  { type: 'baseline', questions: BASELINE },
  { type: 'monthly_phq9', questions: PHQ9 },
  { type: 'monthly_gad7', questions: GAD7 },
  { type: 'monthly_extra', questions: MONTHLY_EXTRA },
] as const;

export const GAMES = [
  { id: 'breathsync', title: 'BreathSync', titleBn: 'ব্রেথসিংক', config: { inhale: 4, hold: 4, exhale: 6, cycles: 6, sounds: ['rain', 'birds', 'stream'] } },
  {
    id: 'thought_cloud_sorter', title: 'Thought Cloud Sorter', titleBn: 'চিন্তার মেঘ',
    config: {
      negative: ['I always mess things up', 'Nobody cares about me', "I'll never get better", 'Everything is my fault'],
      balanced: ['I made a mistake, and I can learn from it', 'Some people do care about me', 'Small steps still count', 'Not everything is in my control'],
    },
  },
  { id: 'echoes_of_joy', title: 'Echoes of Joy', titleBn: 'আনন্দের প্রতিধ্বনি', config: { cards: ['sunrise', 'tea', 'rain', 'friend', 'music', 'garden', 'book', 'sea'], reflectionPrompt: 'Which card felt good today?' } },
  { id: 'lantern_drift', title: 'Lantern Drift', titleBn: 'ভাসমান লণ্ঠন', config: { prompt: 'Write or say one worry. Then let it float away.' } },
  {
    id: 'tiny_steps_garden', title: 'Tiny Steps Garden', titleBn: 'ছোট পদক্ষেপের বাগান',
    config: { quests: ['Drink a glass of water', 'Open a window for fresh air', 'Stretch for one minute', 'Step outside for 5 minutes', 'Send a kind message to someone', 'Tidy one small thing'], perDay: 3 },
  },
  {
    id: 'perspective_lens', title: 'Perspective Lens', titleBn: 'দৃষ্টিভঙ্গির লেন্স',
    config: { pastChallenges: ['A hard exam you got through', 'A time you felt lost and found your way', 'A disagreement that was resolved'] },
  },
  { id: 'grounding_54321', title: 'Grounding 5-4-3-2-1', titleBn: 'গ্রাউন্ডিং ৫-৪-৩-২-১', config: { scene: 'riverside', steps: [5, 4, 3, 2, 1] } },
  { id: 'gratitude_constellation', title: 'Gratitude Constellation', titleBn: 'কৃতজ্ঞতার নক্ষত্রমণ্ডল', config: { tags: ['family', 'friends', 'food', 'nature', 'learning', 'rest', 'music', 'kindness'], maxPicks: 3 } },
  {
    id: 'echo_dialogue', title: 'Echo Dialogue', titleBn: 'প্রতিধ্বনি সংলাপ',
    config: {
      story: [
        { scene: 'You got a lower mark than you hoped.', harsh: "I'm so stupid. I always fail.", kind: 'That stings. One mark does not define me.' },
        { scene: 'A friend did not reply to your message.', harsh: 'They must hate me.', kind: 'They might just be busy.' },
        { scene: 'You stayed in bed most of the day.', harsh: "I'm lazy and useless.", kind: 'My body may have needed rest. Tomorrow is a new start.' },
      ],
    },
  },
  {
    id: 'soundscape_weaver', title: 'Soundscape Weaver', titleBn: 'শব্দের বুনন',
    config: {
      orbs: [
        { id: 'rain', tone: 'dark', social: 'solitary' }, { id: 'birds', tone: 'bright', social: 'solitary' },
        { id: 'cafe', tone: 'bright', social: 'social' }, { id: 'waves', tone: 'dark', social: 'solitary' },
        { id: 'market', tone: 'bright', social: 'social' }, { id: 'wind', tone: 'dark', social: 'solitary' },
      ],
    },
  },
];

// All rows start as draft: a pharmacist_reviewer must approve before any patient sees them.
// No doses are stored anywhere — by design.
export const MEDICINES = [
  { name: 'Chamomile tea', category: 'herbal', description: 'A caffeine-free herbal tea some people find calming before sleep.', contraindicatedAllergies: ['ragweed', 'chamomile', 'daisy'], minAge: 12, interactsWith: ['warfarin'] },
  { name: 'Lavender aromatherapy', category: 'aromatherapy', description: 'Lavender scent (diffuser or pillow spray) used to support relaxation.', contraindicatedAllergies: ['lavender'], minAge: 12, interactsWith: [] },
  { name: 'Omega-3 (fish oil)', category: 'supplement', description: 'A dietary supplement studied for general mood support.', contraindicatedAllergies: ['fish', 'shellfish'], minAge: 18, interactsWith: ['warfarin', 'aspirin'] },
  { name: 'Vitamin D3', category: 'supplement', description: 'Supports general health; low vitamin D is common with little sun exposure.', contraindicatedAllergies: [], minAge: 18, interactsWith: [] },
  { name: 'Magnesium glycinate', category: 'supplement', description: 'A mineral supplement some people use to support sleep and relaxation.', contraindicatedAllergies: [], minAge: 18, interactsWith: ['antibiotics', 'levothyroxine'] },
  { name: 'Melatonin', category: 'sleep aid', description: 'A short-term sleep-timing aid for occasional sleeplessness.', contraindicatedAllergies: ['melatonin'], minAge: 18, interactsWith: ['warfarin', 'sedatives', 'antidepressants'] },
  { name: 'Valerian root', category: 'herbal', description: 'A herbal product traditionally used for sleep.', contraindicatedAllergies: ['valerian'], minAge: 18, interactsWith: ['sedatives', 'benzodiazepines', 'alcohol'] },
  { name: 'L-theanine', category: 'supplement', description: 'An amino acid found in tea, used to support calm focus.', contraindicatedAllergies: [], minAge: 18, interactsWith: ['blood pressure medicine'] },
  { name: 'Oral rehydration salts', category: 'general', description: 'Helps with hydration on days when eating and drinking were difficult.', contraindicatedAllergies: [], minAge: 1, interactsWith: [] },
  { name: 'Vitamin B complex', category: 'supplement', description: 'A general vitamin supplement for energy metabolism.', contraindicatedAllergies: [], minAge: 18, interactsWith: ['levodopa'] },
];

// Starter lists only — must be reviewed by a clinician/native speaker in the admin console.
/** Second set: Bangla spelling variants, Banglish (romanised) phrasings and more English phrasings. */
export const CRISIS_KEYWORDS_V2 = [
  ...['want to end everything', 'end it all', "don't want to live", 'dont want to live', 'do not want to live', 'kill myself tonight', 'wish i was dead', 'wish i were dead']
    .map((phrase) => ({ phrase, language: 'en' as const, severity: 3 })),
  ...['বাঁচতে ইচ্ছা করে না', 'বাঁচতে চাই না', 'মরতে চাই', 'আমি মরে যাব', 'নিজেকে মেরে ফেলব', 'নিজেকে শেষ করে দিব', 'নিজেকে শেষ করে দিতে চাই', 'আত্মহত্যা করব', 'সব শেষ করে দিতে চাই']
    .map((phrase) => ({ phrase, language: 'bn' as const, severity: 3 })),
  ...['morte chai', 'more jete chai', 'mora jete chai', 'ami morbo', 'bachte chai na', 'bachte ichcha kore na', 'bachte icche kore na', 'bachte iccha kore na',
    'banchte ichcha kore na', 'atmohotta', 'attohotta', 'suicide korbo', 'suicide kore felbo', 'nijeke shesh kore dibo', 'nijeke sesh kore dibo',
    'nijeke shesh kore debo', 'nijeke mere felbo', 'nijer khoti korbo', 'sob shesh kore dite chai']
    .map((phrase) => ({ phrase, language: 'bn' as const, severity: 3 })),
  ...['ar parchi na', 'ar parsi na', 'hotash lagche', 'keu miss korbe na', 'beche theke labh nai']
    .map((phrase) => ({ phrase, language: 'bn' as const, severity: 2 })),
];

export const CRISIS_KEYWORDS = [
  ...['kill myself', 'end my life', 'suicide', 'suicidal', 'want to die', 'better off dead', 'no reason to live', 'hurt myself', 'self harm', 'cut myself', 'take my own life', 'overdose'].map((phrase) => ({ phrase, language: 'en' as const, severity: 3 })),
  ...['hopeless', "can't go on", 'give up on everything', 'nobody would miss me', 'worthless'].map((phrase) => ({ phrase, language: 'en' as const, severity: 2 })),
  ...['আত্মহত্যা', 'মরে যেতে চাই', 'নিজেকে শেষ করে দেব', 'বাঁচতে ইচ্ছে করে না', 'নিজের ক্ষতি করব', 'মরে গেলেই ভালো'].map((phrase) => ({ phrase, language: 'bn' as const, severity: 3 })),
  ...['হতাশ', 'আর পারছি না', 'কেউ আমাকে মিস করবে না'].map((phrase) => ({ phrase, language: 'bn' as const, severity: 2 })),
  // Added with the Bangla/Banglish review (docs/chatbot-perf.md) — also inserted on live databases by the
  // 20261210120000_crisis_keywords_bn migration. A native speaker on the team should review these.
  ...CRISIS_KEYWORDS_V2,
];

// Placeholders: an admin must enter and verify the real numbers before launch.
export const HELPLINES = [
  { country: 'BD', name: 'National Emergency Service', phone: '999', hours: '24/7', verified: false },
  { country: 'BD', name: 'Emotional support helpline (PLACEHOLDER — verify)', phone: '+880-0000-000000', hours: 'Verify hours', verified: false },
  { country: 'BD', name: 'University counselling centre (PLACEHOLDER — verify)', phone: '+880-0000-000001', hours: 'Sun–Thu 9:00–17:00', verified: false },
];
