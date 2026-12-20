// powitanie na gorze listy przystankow, zalezy od godziny
String getGreeting(DateTime time) {
  int hour = time.hour;
  if (hour >= 4 && hour < 18) {
    return 'Dzień dobry';
  }
  if (hour >= 18 && hour < 23) {
    return 'Dobry wieczór';
  }
  return 'Dobranoc';
}
