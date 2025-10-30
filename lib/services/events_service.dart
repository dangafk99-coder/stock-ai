import 'package:flutter/foundation.dart';
import '../models/stock_events.dart';
import 'cache_service.dart';

class EventsService {
  static const String _kEventsKey = 'stock_events';

  /// Get all events for a symbol
  static Future<List<StockEvent>> getEventsForSymbol(String symbol) async {
    try {
      final data = await CacheService.get('${_kEventsKey}_$symbol');
      if (data == null) return [];

      if (data is List) {
        return data
            .map((item) => StockEvent.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error loading events: $e');
      return [];
    }
  }

  /// Get upcoming events for a symbol
  static Future<List<StockEvent>> getUpcomingEventsForSymbol(String symbol) async {
    final allEvents = await getEventsForSymbol(symbol);
    final now = DateTime.now();
    return allEvents.where((e) => e.eventDate.isAfter(now)).toList()
      ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
  }

  /// Get past events for a symbol
  static Future<List<StockEvent>> getPastEventsForSymbol(String symbol) async {
    final allEvents = await getEventsForSymbol(symbol);
    final now = DateTime.now();
    return allEvents.where((e) => e.eventDate.isBefore(now)).toList()
      ..sort((a, b) => b.eventDate.compareTo(a.eventDate));
  }

  /// Add event
  static Future<bool> addEvent(String symbol, StockEvent event) async {
    try {
      final events = await getEventsForSymbol(symbol);
      events.add(event);
      await _saveEvents(symbol, events);
      return true;
    } catch (e) {
      debugPrint('Error adding event: $e');
      return false;
    }
  }

  /// Update event
  static Future<bool> updateEvent(String symbol, StockEvent event) async {
    try {
      final events = await getEventsForSymbol(symbol);
      final index = events.indexWhere((e) => e.id == event.id);

      if (index >= 0) {
        events[index] = event;
        await _saveEvents(symbol, events);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error updating event: $e');
      return false;
    }
  }

  /// Delete event
  static Future<bool> deleteEvent(String symbol, String eventId) async {
    try {
      final events = await getEventsForSymbol(symbol);
      events.removeWhere((e) => e.id == eventId);
      await _saveEvents(symbol, events);
      return true;
    } catch (e) {
      debugPrint('Error deleting event: $e');
      return false;
    }
  }

  /// Get events by type
  static Future<List<StockEvent>> getEventsByType(
    String symbol,
    String eventType,
  ) async {
    final allEvents = await getEventsForSymbol(symbol);
    return allEvents.where((e) => e.eventType == eventType).toList();
  }

  /// Get events for date range
  static Future<List<StockEvent>> getEventsInDateRange(
    String symbol,
    DateTime startDate,
    DateTime endDate,
  ) async {
    final allEvents = await getEventsForSymbol(symbol);
    return allEvents
        .where((e) =>
            e.eventDate.isAfter(startDate) && e.eventDate.isBefore(endDate))
        .toList()
      ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
  }

  // Private helper
  static Future<void> _saveEvents(String symbol, List<StockEvent> events) async {
    try {
      final jsonData = events.map((e) => e.toJson()).toList();
      await CacheService.save('${_kEventsKey}_$symbol', jsonData);
    } catch (e) {
      debugPrint('Error saving events: $e');
    }
  }
}
