// Word lists for the two typing languages.
//
// Persian words use only the 33 letters on the on-screen keyboard (no ZWNJ,
// no hamza forms) so every word can be typed exactly as shown.
// Tiers: 0 = short (3-4 letters), 1 = medium (5-6), 2 = long (7-9).

import '../game/models.dart';

const faShort = <String>[
  'نان', 'ماه', 'کوه', 'باغ', 'شیر', 'گاو', 'سیب', 'رود',
  'دشت', 'برف', 'باد', 'ابر', 'خون', 'دست', 'پای', 'گوش',
  'روز', 'گرگ', 'خرس', 'اسب', 'بید', 'سرو', 'نخل', 'ریگ',
  'دیو', 'پیر', 'تیر', 'میز', 'موش', 'ماهی', 'کتاب', 'دریا',
  'آتش', 'پرچم', 'آهن', 'شاخ', 'جنگ', 'صلح', 'عشق', 'مهر',
  'نور', 'خاک', 'سنگ', 'ریشه', 'برگ', 'گندم', 'پنیر', 'عسل',
  'چای', 'قند', 'نمک', 'آرد', 'نخود', 'توت', 'انار', 'هلو',
  'سبد', 'قفل', 'کلید', 'کار', 'خوب', 'بزرگ', 'کوچک', 'تازه',
  'دور', 'تند', 'کند', 'سبز', 'زرد', 'سرخ', 'آبی', 'سیاه',
  'سفید', 'خاکی', 'نقره', 'زنگ', 'ساز', 'تار', 'سیم', 'فیل',
  'ببر', 'پلنگ', 'آهو', 'غاز', 'مرغ', 'خروس', 'بره', 'میش',
  'شتر', 'الاغ', 'قاطر', 'آسیا', 'آواز', 'ابرو', 'اخم', 'ارث',
  'اسیر', 'الک', 'امید', 'اوج', 'ایل', 'بام', 'بخت', 'برق',
  'بزم', 'بوم', 'بهار', 'پشم', 'پنج', 'پیک', 'تاج', 'تخت',
  'ترس', 'تنگ', 'توپ', 'ثمر', 'جام', 'جان', 'جوی', 'چاه',
  'چوب', 'چهر', 'حوض', 'خنده', 'خواب', 'دام', 'درد', 'دود',
  'دیر', 'رخت', 'رقص', 'رنگ', 'ریز', 'زاغ', 'زبان', 'زخم',
  'سال', 'سایه', 'ستم', 'سرد', 'سقف', 'شاد', 'شاه', 'شعر',
  'شمع', 'شهر', 'صبح', 'صدا', 'طاق', 'عمر', 'غار', 'فرش',
  'قاب', 'قلب', 'قهر', 'کاخ', 'کاغذ', 'کوچ', 'گام', 'گرد',
  'گنج', 'لاله', 'لانه', 'مار', 'مرد', 'مشت', 'موج', 'میخ',
  'ناز', 'نقش', 'نیش', 'وام', 'ورق', 'هدف', 'همه', 'یار',
];

const faMid = <String>[
  'باران', 'آسمان', 'ستاره', 'خورشید', 'دریاچه', 'بیابان', 'پرنده', 'پروانه',
  'شترمرغ', 'دلفین', 'اتوبوس', 'دوچرخه', 'خیابان', 'میدان', 'مدرسه', 'بازیگر',
  'کارگر', 'مهندس', 'خلبان', 'مسافر', 'مهمان', 'همسایه', 'پادشاه', 'سرباز',
  'قهرمان', 'شمشیر', 'دروازه', 'مرزبان', 'دیوار', 'پنجره', 'ایوان', 'باغچه',
  'گلدان', 'تقویم', 'رایانه', 'انگور', 'خربزه', 'پرتقال', 'نارنگی', 'آلبالو',
  'زردآلو', 'زعفران', 'دارچین', 'زنجبیل', 'نعناع', 'ریحان', 'کوهسار', 'چمنزار',
  'جویبار', 'آبشار', 'تندباد', 'طوفان', 'صاعقه', 'زلزله', 'سیلاب', 'کولاک',
  'مهتاب', 'سپیده', 'بامداد', 'نیمروز', 'پایان', 'راهنما', 'قطبنما', 'دوربین',
  'دستکش', 'پیراهن', 'شلوار', 'جوراب', 'زرهپوش', 'فرمان', 'دستور', 'داستان',
  'افسانه', 'حکایت', 'نمایش', 'سینما', 'تماشا', 'ترانه', 'موسیقی', 'گیتار',
  'پیانو', 'ویولن', 'دایره', 'سنتور', 'تنبور', 'کمانچه', 'سازها', 'فوتبال',
  'شطرنج', 'پاسور', 'سرگرمی', 'ماجرا', 'گنجینه', 'جواهر', 'الماس', 'یاقوت',
  'فیروزه', 'فولاد',
];

const faLong = <String>[
  'کوهنورد', 'خوشحالی', 'زندگانی', 'دوستداری', 'مهربانی', 'آزادگان', 'سرافرازی', 'پایداری',
  'استقامت', 'شکوفایی', 'تندرستی', 'بهارستان', 'تابستان', 'پاییزان', 'فرمانده', 'فرودگاه',
  'باندفرود', 'ماموریت', 'شتابنده', 'نیلوفرآبی', 'کوهپایه', 'کوهستان', 'بازیکنان', 'قهرمانی',
  'مسابقات', 'پیشگامان', 'پرواززنان', 'خوشبختی', 'مهربانان', 'دانشمند', 'پژوهشگر', 'کاوشگران',
  'ستارهشناس', 'هواشناسی', 'فرودگاهی', 'هواپیمایی', 'خلبانان', 'فضانورد', 'کهکشانی', 'سیارهها',
  'دنبالهدار', 'شهابسنگ', 'ماجراجویی', 'شگفتانگیز', 'درخشندگی', 'آتشبازی', 'بارانداز', 'رنگینکمان',
  'پیشرفتها', 'جاودانگی', 'بردباری', 'بخشندگی', 'خردمندی', 'سرزندگی', 'همبستگی', 'هماهنگی',
  'همراهان', 'هواخواهان', 'دوستداران', 'سرنوشتساز',
];

const enShort = <String>[
  'sky', 'jet', 'fly', 'air', 'sun', 'fog', 'ice', 'rain',
  'wind', 'gale', 'gust', 'star', 'moon', 'dawn', 'dusk', 'glow',
  'bolt', 'zoom', 'dive', 'roll', 'turn', 'loop', 'wing', 'tail',
  'nose', 'beam', 'fuel', 'gear', 'flap', 'hawk', 'owl', 'lark',
  'crow', 'dove', 'gull', 'swan', 'duck', 'bird', 'nest', 'sail',
  'mast', 'deck', 'dock', 'port', 'bay', 'cape', 'reef', 'wave',
  'tide', 'surf', 'foam', 'sand', 'rock', 'hill', 'peak', 'cave',
  'lake', 'pond', 'road', 'path', 'gate', 'wall', 'keep', 'fort',
  'moat', 'lamp', 'ash', 'coal', 'iron', 'gold', 'wood', 'pine',
  'oak', 'elm', 'fern', 'moss', 'vine', 'rose', 'lily', 'mint',
  'sage', 'rice', 'corn', 'oat', 'bean', 'pea', 'nut', 'fig',
  'plum', 'pear', 'lime', 'kiwi', 'date', 'tea', 'milk', 'cake',
  'pie', 'soup', 'stew', 'fish', 'crab', 'clam', 'seal', 'ship',
  'boat', 'raft', 'rope', 'knot', 'oar', 'map', 'key', 'lock',
  'door', 'bell', 'drum', 'horn', 'harp', 'song', 'tune', 'beat',
  'note', 'game', 'race', 'win', 'rank', 'goal', 'pace', 'dash',
  'fast',
];

const enMid = <String>[
  'cloud', 'storm', 'breeze', 'planet', 'comet', 'meteor', 'galaxy', 'rocket',
  'orbit', 'pilot', 'cabin', 'cargo', 'flight', 'runway', 'hangar', 'engine',
  'rudder', 'glider', 'falcon', 'eagle', 'raven', 'canary', 'parrot', 'island',
  'harbor', 'anchor', 'voyage', 'sailor', 'marine', 'ocean', 'river', 'valley',
  'canyon', 'desert', 'jungle', 'forest', 'meadow', 'garden', 'castle', 'palace',
  'temple', 'market', 'bakery', 'summit', 'sunset', 'wander', 'travel', 'amber',
  'pearl', 'marble', 'copper', 'bronze', 'silver', 'golden', 'shadow', 'melody',
  'rhythm', 'chorus', 'guitar', 'piano', 'violin', 'cymbal', 'dancer', 'singer',
  'writer', 'doctor', 'farmer', 'baker', 'weaver', 'hunter', 'archer', 'knight',
  'legend', 'story', 'fable', 'puzzle', 'riddle', 'secret',
];

const enLong = <String>[
  'airplane', 'airport', 'aviator', 'altitude', 'airspeed', 'throttle', 'propeller', 'aircraft',
  'horizon', 'passenger', 'landing', 'takeoff', 'vertical', 'velocity', 'lightning', 'hurricane',
  'tornado', 'blizzard', 'avalanche', 'volcanic', 'mountain', 'adventure', 'discovery', 'treasure',
  'champion', 'victory', 'marathon', 'athlete', 'stadium', 'football', 'baseball', 'swimming',
  'wrestling', 'archery', 'fencing', 'climbing', 'keyboard', 'computer', 'software', 'hardware',
  'internet', 'network', 'program', 'developer', 'designer', 'engineer', 'scientist', 'inventor',
  'explorer', 'navigator', 'commander', 'captain', 'admiral', 'general', 'sergeant', 'courage',
  'honesty', 'kindness', 'patience', 'freedom', 'justice', 'harmony', 'happiness', 'curiosity',
];

List<String> wordsFor(Lang lang, int tier) {
  if (lang == Lang.fa) {
    return tier == 0 ? faShort : (tier == 1 ? faMid : faLong);
  }
  return tier == 0 ? enShort : (tier == 1 ? enMid : enLong);
}

/// Maps look-alike Arabic letters to the Persian ones on the keyboard.
String normalizeChar(String ch) {
  switch (ch) {
    case 'ي':
    case 'ى':
      return 'ی';
    case 'ك':
      return 'ک';
    default:
      return ch.length == 1 ? ch.toLowerCase() : ch;
  }
}
