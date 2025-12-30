import 'package:device_calendar/device_calendar.dart';
import 'package:flutter/services.dart';

class CalendarService {
  final DeviceCalendarPlugin _deviceCalendarPlugin = DeviceCalendarPlugin();

  Future<bool> requestPermissions() async {
    try {
      var permissionsGranted = await _deviceCalendarPlugin.hasPermissions();
      if (permissionsGranted.isSuccess && !permissionsGranted.data!) {
        permissionsGranted = await _deviceCalendarPlugin.requestPermissions();
        if (!permissionsGranted.isSuccess || !permissionsGranted.data!) {
          return false;
        }
      }
      return true;
    } on PlatformException catch (e) {
      print("Calendar Permission Error: $e");
      return false;
    }
  }

  Future<List<Event>> fetchTodayEvents() async {
    if (!await requestPermissions()) return [];

    try {
      // 1. Get Calendars
      final calendarsResult = await _deviceCalendarPlugin.retrieveCalendars();
      if (!calendarsResult.isSuccess || calendarsResult.data == null) {
        return [];
      }

      final calendars = calendarsResult.data!;
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      List<Event> allEvents = [];

      // 2. Fetch events from each calendar (Filtering writable or default usually best, but fetch all for now)
      for (var calendar in calendars) {
        final eventsResult = await _deviceCalendarPlugin.retrieveEvents(
          calendar.id,
          RetrieveEventsParams(startDate: startOfDay, endDate: endOfDay),
        );

        if (eventsResult.isSuccess && eventsResult.data != null) {
          allEvents.addAll(eventsResult.data!);
        }
      }

      // Sort by start time
      allEvents.sort((a, b) => a.start!.compareTo(b.start!));
      return allEvents;
    } catch (e) {
      print("Fetch Calendar Error: $e");
      return [];
    }
  }
}
