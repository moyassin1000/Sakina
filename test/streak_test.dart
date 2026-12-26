import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/settings.dart';

void main() {
  final settings = Settings.I;

  DateTime day(DateTime fromToday, int offset) =>
      DateTime(fromToday.year, fromToday.month, fromToday.day).add(Duration(days: offset));

  const obligatoryPrayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

  Map<String, bool> completedPrayers([int count = 5]) => {
        for (final prayer in obligatoryPrayers.take(count)) prayer: true,
      };

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await settings.load();
    settings
      ..streak = 0
      ..streakDay = ''
      ..prayedDay = ''
      ..prayedToday = {};
  });

  test('extends the streak when yesterday was complete and the dates are consecutive', () async {
    final today = DateTime.now();
    final yesterday = day(today, -1);
    final twoDaysAgo = day(today, -2);
    settings
      ..streak = 4
      ..streakDay = Settings.dayKey(twoDaysAgo)
      ..prayedDay = Settings.dayKey(yesterday)
      ..prayedToday = completedPrayers();

    await settings.save();

    expect(settings.streak, 5);
    expect(settings.streakDay, Settings.dayKey(yesterday));
    expect(settings.prayedDay, Settings.dayKey(today));
    expect(settings.prayedToday, isEmpty);
  });

  test('does not preserve a streak across days when the app missed a full day', () async {
    final today = DateTime.now();
    final twoDaysAgo = day(today, -2);
    final threeDaysAgo = day(today, -3);
    settings
      ..streak = 7
      ..streakDay = Settings.dayKey(threeDaysAgo)
      ..prayedDay = Settings.dayKey(twoDaysAgo)
      ..prayedToday = completedPrayers();

    await settings.save();

    expect(settings.streak, 0);
    expect(settings.streakDay, isEmpty);
    expect(settings.prayedDay, Settings.dayKey(today));
  });

  test('resets the streak when yesterday did not include all five prayers', () async {
    final today = DateTime.now();
    final yesterday = day(today, -1);
    final twoDaysAgo = day(today, -2);
    settings
      ..streak = 7
      ..streakDay = Settings.dayKey(twoDaysAgo)
      ..prayedDay = Settings.dayKey(yesterday)
      ..prayedToday = completedPrayers(4);

    await settings.save();

    expect(settings.streak, 0);
    expect(settings.streakDay, isEmpty);
    expect(settings.prayedDay, Settings.dayKey(today));
  });

  test('starts a new streak at one when yesterday was the first complete day', () async {
    final today = DateTime.now();
    final yesterday = day(today, -1);
    settings
      ..streak = 0
      ..streakDay = ''
      ..prayedDay = Settings.dayKey(yesterday)
      ..prayedToday = completedPrayers();

    await settings.save();

    expect(settings.streak, 1);
    expect(settings.streakDay, Settings.dayKey(yesterday));
  });

  test('does not count unrelated entries as obligatory prayers', () async {
    final today = DateTime.now();
    final yesterday = day(today, -1);
    settings
      ..streak = 6
      ..streakDay = Settings.dayKey(day(today, -2))
      ..prayedDay = Settings.dayKey(yesterday)
      ..prayedToday = {'fajr': true, 'dhuhr': true, 'asr': true, 'maghrib': true, 'other': true};

    await settings.save();

    expect(settings.streak, 0);
    expect(settings.streakDay, isEmpty);
  });

  test('a prayer marked just after midnight is kept in the new day', () async {
    final today = DateTime.now();
    final yesterday = day(today, -1);
    settings
      ..streak = 4
      ..streakDay = Settings.dayKey(day(today, -2))
      ..prayedDay = Settings.dayKey(yesterday)
      ..prayedToday = {'dhuhr': true, 'asr': true, 'maghrib': true, 'isha': true};

    await settings.markPrayed('fajr', true);

    expect(settings.prayedDay, Settings.dayKey(today));
    expect(settings.prayedToday, {'fajr': true});
    expect(settings.streak, 0);
  });

  test('does not roll or clear prayer progress twice on the same day', () async {
    final today = DateTime.now();
    settings
      ..streak = 3
      ..streakDay = Settings.dayKey(day(today, -1))
      ..prayedDay = Settings.dayKey(today)
      ..prayedToday = completedPrayers(2);

    await settings.save();

    expect(settings.streak, 3);
    expect(settings.prayedToday, completedPrayers(2));
  });
}
