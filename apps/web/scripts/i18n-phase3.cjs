// Adds Phase 3 strings to en.json / bn.json (idempotent).
const fs = require('fs');
const path = require('path');

const add = {
  en: {
    chat: {
      title: 'Companion', subtitle: 'A kind, private space to talk things through. It is not a therapist.',
      placeholder: 'Type how you’re feeling…', send: 'Send', newChat: 'New conversation',
      empty: 'Hi! How has your day been? You can tell me anything — big or small.',
      thinking: 'Listening…', fallbackNote: 'The companion is having trouble right now. Support options are below.',
      safeboxTitle: 'Something from your Safe Box', safeboxBody: 'Open your Safe Box on your phone — your {{kind}} might help right now.',
      safeboxEmpty: 'You can add comforting photos, voice notes or notes to your Safe Box on your phone.',
      kinds: { photo: 'photo', voice: 'voice note', playlist: 'playlist', note: 'note' },
      supportTitle: 'You don’t have to handle this alone', openSupport: 'Open support', you: 'You', companion: 'Companion',
      rateLimited: 'Let’s slow down a little — try again in a minute.',
    },
    risk: {
      title: 'How things have been', today: 'Today looks like', noData: 'Check in for a few days and your trend will appear here.',
      labels: { low: 'a good stretch', moderate: 'steady', high: 'a tougher day' },
      nextSteps: {
        low: 'Keep doing what is working — maybe note one good thing in your journal.',
        moderate: 'A short walk, a glass of water or a few minutes of BreathSync can help keep things steady.',
        high: 'Be gentle with yourself today. A short breathing exercise or your Safe Box might help, and support is always here.',
      },
      chartLabel: 'Your last 30 days — lower is calmer',
    },
    adminCrisis: {
      keywords: 'Crisis keywords', helplines: 'Helplines', phrase: 'Phrase', language: 'Language', severity: 'Severity',
      sev: { '1': '1 · mild concern', '2': '2 · concern', '3': '3 · crisis' }, add: 'Add', delete: 'Delete',
      keywordsHelp: 'Matched case- and spacing-insensitively in chat, journals and game text. Changes apply within a minute.',
      country: 'Country', name: 'Name', phone: 'Phone', hours: 'Hours', active: 'Active', verified: 'Verified',
      helplinesHelp: 'Patients only see active helplines for their country. Mark a number verified once you have called it.',
    },
    adminGames: { help: 'Edit the content each game shows. Keep the same fields — the server rejects changes that would break the games.', save: 'Save content', saved: 'Saved', invalidJson: 'That is not valid JSON.' },
  },
  bn: {
    chat: {
      title: 'সঙ্গী', subtitle: 'কথা বলার একটি সদয়, ব্যক্তিগত জায়গা। এটি থেরাপিস্ট নয়।',
      placeholder: 'কেমন লাগছে লিখুন…', send: 'পাঠান', newChat: 'নতুন কথোপকথন',
      empty: 'হ্যালো! আজকের দিনটা কেমন গেল? ছোট-বড় যেকোনো কথা বলতে পারেন।',
      thinking: 'শুনছি…', fallbackNote: 'সঙ্গী এই মুহূর্তে সমস্যায় আছে। সহায়তার বিকল্পগুলো নিচে আছে।',
      safeboxTitle: 'আপনার সেফ বক্স থেকে কিছু', safeboxBody: 'ফোনে আপনার সেফ বক্স খুলুন — আপনার {{kind}} এখন সাহায্য করতে পারে।',
      safeboxEmpty: 'ফোনে আপনার সেফ বক্সে সান্ত্বনাদায়ক ছবি, ভয়েস নোট বা নোট যোগ করতে পারেন।',
      kinds: { photo: 'ছবি', voice: 'ভয়েস নোট', playlist: 'প্লেলিস্ট', note: 'নোট' },
      supportTitle: 'আপনাকে একা এটা সামলাতে হবে না', openSupport: 'সহায়তা খুলুন', you: 'আপনি', companion: 'সঙ্গী',
      rateLimited: 'একটু ধীরে চলি — এক মিনিট পরে আবার চেষ্টা করুন।',
    },
    risk: {
      title: 'কেমন যাচ্ছে', today: 'আজকের দিনটা', noData: 'কয়েক দিন চেক-ইন করলে এখানে আপনার প্রবণতা দেখা যাবে।',
      labels: { low: 'ভালো সময় যাচ্ছে', moderate: 'স্থির', high: 'একটু কঠিন দিন' },
      nextSteps: {
        low: 'যা কাজ করছে তা চালিয়ে যান — জার্নালে একটি ভালো কথা লিখে রাখতে পারেন।',
        moderate: 'একটু হাঁটা, এক গ্লাস পানি বা কয়েক মিনিট ব্রেথসিংক দিনটা স্থির রাখতে সাহায্য করতে পারে।',
        high: 'আজ নিজের প্রতি কোমল থাকুন। একটি ছোট শ্বাস-প্রশ্বাসের অনুশীলন বা আপনার সেফ বক্স সাহায্য করতে পারে, আর সহায়তা সবসময় আছে।',
      },
      chartLabel: 'গত ৩০ দিন — নিচে মানে বেশি শান্ত',
    },
    adminCrisis: {
      keywords: 'সংকটের শব্দ', helplines: 'হেল্পলাইন', phrase: 'শব্দগুচ্ছ', language: 'ভাষা', severity: 'মাত্রা',
      sev: { '1': '১ · সামান্য উদ্বেগ', '2': '২ · উদ্বেগ', '3': '৩ · সংকট' }, add: 'যোগ করুন', delete: 'মুছুন',
      keywordsHelp: 'চ্যাট, জার্নাল ও গেমের লেখায় মেলানো হয়। পরিবর্তন এক মিনিটের মধ্যে কার্যকর হয়।',
      country: 'দেশ', name: 'নাম', phone: 'ফোন', hours: 'সময়', active: 'সক্রিয়', verified: 'যাচাইকৃত',
      helplinesHelp: 'রোগীরা শুধু নিজের দেশের সক্রিয় হেল্পলাইন দেখেন। নম্বরে ফোন করে নিশ্চিত হলে যাচাইকৃত চিহ্নিত করুন।',
    },
    adminGames: { help: 'প্রতিটি গেমের বিষয়বস্তু সম্পাদনা করুন। একই ঘরগুলো রাখুন — গেম ভেঙে যায় এমন পরিবর্তন সার্ভার গ্রহণ করে না।', save: 'সংরক্ষণ', saved: 'সংরক্ষিত', invalidJson: 'এটি সঠিক JSON নয়।' },
  },
};

for (const lang of ['en', 'bn']) {
  const f = path.resolve(__dirname, `../src/i18n/${lang}.json`);
  const data = JSON.parse(fs.readFileSync(f, 'utf8'));
  Object.assign(data, add[lang]);
  fs.writeFileSync(f, JSON.stringify(data, null, 2) + '\n');
}
console.log('i18n updated');
