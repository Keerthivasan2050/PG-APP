class DailyQuote {
  final int index;
  final String date;
  final String quote;
  final String author;
  final String category;

  const DailyQuote({
    required this.index,
    required this.date,
    required this.quote,
    required this.author,
    required this.category,
  });

  factory DailyQuote.fromJson(Map<String, dynamic> json) {
    return DailyQuote(
      index: json['index'] as int? ?? 0,
      date: json['date'] as String? ?? '',
      quote: json['quote'] as String? ?? '',
      author: json['author'] as String? ?? 'PG App Daily',
      category: json['category'] as String? ?? 'Inspiration',
    );
  }
}

const List<Map<String, String>> offlineDailyQuotes = [
  {'quote': 'Every great journey begins from a place where you feel safe, rested, and inspired.', 'author': 'PG App Daily', 'category': 'Growth'},
  {'quote': 'Small steps taken consistently in a new city build the foundation of an extraordinary career.', 'author': 'PG App Daily', 'category': 'Focus'},
  {'quote': 'Your environment shapes your energy; choose spaces that nurture clarity and calm.', 'author': 'PG App Daily', 'category': 'Wellbeing'},
  {'quote': 'Discipline on ordinary mornings turns ambitious dreams into everyday reality.', 'author': 'PG App Daily', 'category': 'Discipline'},
  {'quote': 'A peaceful room at the end of a busy day is fuel for tomorrow’s breakthroughs.', 'author': 'PG App Daily', 'category': 'Balance'},
  {'quote': 'Growth rarely feels comfortable at first, yet every unfamiliar street soon feels like home.', 'author': 'PG App Daily', 'category': 'Courage'},
  {'quote': 'Invest your energy in learning deeply, building kindly, and resting well.', 'author': 'PG App Daily', 'category': 'Wisdom'},
  {'quote': 'Opportunity rewards those who show up prepared, curious, and resilient.', 'author': 'PG App Daily', 'category': 'Success'},
  {'quote': 'True independence starts when you take ownership of your daily habits and surroundings.', 'author': 'PG App Daily', 'category': 'Independence'},
  {'quote': 'Keep your goals clear, your workspace tidy, and your mindset open to discovery.', 'author': 'PG App Daily', 'category': 'Clarity'},
  {'quote': 'Even the tallest skyline was built one steady brick and one focused morning at a time.', 'author': 'PG App Daily', 'category': 'Persistence'},
  {'quote': 'Surround yourself with people who celebrate effort and inspire higher standards.', 'author': 'PG App Daily', 'category': 'Community'},
  {'quote': 'Good rest is not a pause from progress; it is the engine behind sustained excellence.', 'author': 'PG App Daily', 'category': 'Balance'},
  {'quote': 'Challenges in a new city are simply invitations to discover how capable you truly are.', 'author': 'PG App Daily', 'category': 'Resilience'},
  {'quote': 'Start today with gratitude for how far you have come and curiosity for where you are going.', 'author': 'PG App Daily', 'category': 'Mindset'},
  {'quote': 'Consistency beats intensity when you are building a life you are proud to live.', 'author': 'PG App Daily', 'category': 'Habits'},
  {'quote': 'Make time each evening to reflect, recharge, and reset for a brighter tomorrow.', 'author': 'PG App Daily', 'category': 'Calm'},
  {'quote': 'Kindness toward neighbours and roommates turns shared spaces into lasting friendships.', 'author': 'PG App Daily', 'category': 'Community'},
  {'quote': 'Let today’s effort be stronger than yesterday’s hesitation.', 'author': 'PG App Daily', 'category': 'Action'},
  {'quote': 'Comfort and ambition belong together when your living space supports your focus.', 'author': 'PG App Daily', 'category': 'Focus'},
  {'quote': 'Every skill you master today gives your future self more freedom tomorrow.', 'author': 'PG App Daily', 'category': 'Learning'},
  {'quote': 'Progress is quiet: it happens in early alarms, focused study hours, and thoughtful choices.', 'author': 'PG App Daily', 'category': 'Discipline'},
  {'quote': 'Do not wait for ideal conditions; create steady momentum right where you stand.', 'author': 'PG App Daily', 'category': 'Momentum'},
  {'quote': 'Healthy routines in food, sleep, and study multiply everything else you do.', 'author': 'PG App Daily', 'category': 'Wellbeing'},
  {'quote': 'Courage is packing your bags for a new chapter and trusting yourself to thrive.', 'author': 'PG App Daily', 'category': 'Courage'},
  {'quote': 'Your budget sets boundaries, but your resourcefulness creates abundance.', 'author': 'PG App Daily', 'category': 'Mindset'},
  {'quote': 'A supportive community can turn a challenging week into a shared victory.', 'author': 'PG App Daily', 'category': 'Community'},
  {'quote': 'Focus on what you can improve today, and let small wins compound over months.', 'author': 'PG App Daily', 'category': 'Growth'},
  {'quote': 'Great hospitality is built on trust, cleanliness, and genuine care for every resident.', 'author': 'PG App Daily', 'category': 'Hospitality'},
  {'quote': 'Protect your peace as carefully as you protect your schedule.', 'author': 'PG App Daily', 'category': 'Balance'},
  {'quote': 'New beginnings feel lighter when you plan wisely and step forward with confidence.', 'author': 'PG App Daily', 'category': 'Clarity'},
  {'quote': 'Excellence is simply caring enough to get the small details right every single day.', 'author': 'PG App Daily', 'category': 'Craft'},
  {'quote': 'Celebrate quiet progress—finished assignments, timely commutes, and peaceful sleep.', 'author': 'PG App Daily', 'category': 'Gratitude'},
  {'quote': 'When your morning starts with purpose, the rest of the day aligns with ease.', 'author': 'PG App Daily', 'category': 'Purpose'},
  {'quote': 'Adaptability is a superpower when navigating new campuses, offices, and neighbourhoods.', 'author': 'PG App Daily', 'category': 'Resilience'},
  {'quote': 'Choose environments that respect your time, safety, and aspirations.', 'author': 'PG App Daily', 'category': 'Standards'},
  {'quote': 'Success is rarely accidental; it grows out of daily preparation and quiet patience.', 'author': 'PG App Daily', 'category': 'Persistence'},
  {'quote': 'A fresh morning brings twenty-four new hours to learn, build, and encourage someone.', 'author': 'PG App Daily', 'category': 'Optimism'},
  {'quote': 'Strong foundations—health, shelter, and learning—make every dream achievable.', 'author': 'PG App Daily', 'category': 'Foundation'},
  {'quote': 'Stay humble while learning, steady while working, and hopeful while waiting.', 'author': 'PG App Daily', 'category': 'Wisdom'},
  {'quote': 'Your current address is a launchpad, not a limit.', 'author': 'PG App Daily', 'category': 'Ambition'},
  {'quote': 'Clarity comes from action: compare your options, trust your values, and decide boldly.', 'author': 'PG App Daily', 'category': 'Action'},
  {'quote': 'Every honest effort leaves you wiser, stronger, and better prepared than before.', 'author': 'PG App Daily', 'category': 'Growth'},
  {'quote': 'Take pride in creating spaces where people feel welcomed, respected, and secure.', 'author': 'PG App Daily', 'category': 'Hospitality'},
  {'quote': 'Momentum loves simplicity: pick one meaningful goal today and finish it well.', 'author': 'PG App Daily', 'category': 'Focus'},
  {'quote': 'Even on rainy commutes or busy Mondays, your dedication is shaping your future.', 'author': 'PG App Daily', 'category': 'Persistence'},
  {'quote': 'Balance hard work with warm meals, honest rest, and time with good friends.', 'author': 'PG App Daily', 'category': 'Balance'},
  {'quote': 'A clear mind and a welcoming room can transform an entire week.', 'author': 'PG App Daily', 'category': 'Wellbeing'},
  {'quote': 'Confidence grows every time you keep a promise you made to yourself.', 'author': 'PG App Daily', 'category': 'Discipline'},
  {'quote': 'Look for places and people that help you become the best version of yourself.', 'author': 'PG App Daily', 'category': 'Standards'},
  {'quote': 'Patience and persistence turn unfamiliar cities into chapters you will always cherish.', 'author': 'PG App Daily', 'category': 'Journey'},
  {'quote': 'Build habits today that your future self will thank you for a year from now.', 'author': 'PG App Daily', 'category': 'Habits'},
  {'quote': 'Dream boldly, plan practically, and take the next right step this morning.', 'author': 'PG App Daily', 'category': 'Purpose'},
  {'quote': 'Peace of mind begins when your everyday essentials are reliable and close at hand.', 'author': 'PG App Daily', 'category': 'Calm'},
  {'quote': 'Today is an ideal day to move closer to the life and career you envision.', 'author': 'PG App Daily', 'category': 'Optimism'},
];

DailyQuote getLocalQuoteForDate([DateTime? date]) {
  final d = date ?? DateTime.now();
  final dateKey =
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  final utcMidnight = DateTime.utc(d.year, d.month, d.day);
  final dayNumber = utcMidnight.millisecondsSinceEpoch ~/ 86400000;
  final index = dayNumber % offlineDailyQuotes.length;
  final item = offlineDailyQuotes[index];
  return DailyQuote(
    index: index,
    date: dateKey,
    quote: item['quote']!,
    author: item['author']!,
    category: item['category']!,
  );
}
