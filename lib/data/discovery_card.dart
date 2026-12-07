Map _g(String id, String title, String sub, List<(String, String)> cards) => {
  'id': id, 'title': title, 'sub': sub,
  'cards': [for (final (i, t) in cards) {'id': i, 'title': t, 'image': 'asset:ill/${_image(i)}.png'}],
};

final discoveryGroups = [
  _g('travel-together', 'Travel Together', 'Good trips begin with good company.', [('school-reunion', 'School Reunion'), ('alumni-getaway', 'Alumni Getaway'), ('riding-adventures', 'Riding Adventures'), ('campus-crew', 'Campus Crew'), ('friends-reunited', 'Friends Reunited'), ('create-your-crew', 'Create Your Crew')]),
  _g('trip-ideas', 'Trip Ideas', 'You do not need a long holiday to travel.', [('weekend-nearby', 'Weekend Nearby'), ('next-weekend', 'Next Weekend'), ('long-weekend', 'Long Weekend'), ('couple-escape', 'Couple Escape'), ('after-office', 'After Office'), ('one-night-away', 'One Night Away')]),
  _g('make-a-memory', 'Make a Memory', 'Turn special moments into journeys.', [('birthday-escape', 'Birthday Escape'), ('anniversary-away', 'Anniversary Away'), ('surprise-parents', 'Surprise Your Parents'), ('celebrate-win', 'Celebrate a Win'), ('farewell-getaway', 'Farewell Getaway'), ('just-because', 'Just Because')]),
  _g('chase-the-moment', 'Chase the Moment', 'Some experiences cannot wait.', [('sunrise', 'Chase the Sunrise'), ('sunset', 'Sunset Escape'), ('stars', 'Under the Stars'), ('monsoon', 'Monsoon Magic'), ('clouds', 'Above the Clouds'), ('bonfire', 'Bonfire Nights')]),
  _g('escape-the-everyday', 'Escape the Everyday', 'Sometimes doing nothing is the perfect plan.', [('digital-detox', 'Digital Detox'), ('mindful', 'Mindful Escape'), ('do-nothing', 'Do Nothing Weekend'), ('me-time', 'Me Time'), ('wild', 'Into the Wild'), ('reset', 'Reset & Recharge')]),
  _g('lets-go', 'Let’s Go!', 'Find my escape.', [('nature', 'Nature'), ('adventure', 'Adventure'), ('romantic', 'Romantic'), ('luxury', 'Luxury'), ('peace', 'Peace'), ('surprise', 'Surprise Me')]),
];
String _image(String id) {
  if (id.contains('couple') || id.contains('anniversary') || id == 'romantic') return 'couple';
  if (id.contains('parents')) return 'family';
  if (id.contains('riding') || id == 'adventure') return 'riders';
  if (id.contains('school') || id.contains('alumni') || id.contains('crew') || id.contains('friends')) return 'group';
  if (id.contains('next')) return 'next';
  if (id.contains('long')) return 'long';
  if (id == 'after-office' || id == 'one-night-away' || id == 'stars') return 'tonight';
  if (id == 'me-time' || id == 'digital-detox' || id == 'mindful') return 'solo';
  return 'weekend';
}
