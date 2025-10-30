import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/stock_events.dart';
import '../services/events_service.dart';

// Get all events for a symbol
final eventsProvider = FutureProvider.family<List<StockEvent>, String>((ref, symbol) async {
  return EventsService.getEventsForSymbol(symbol);
});

// Get upcoming events for a symbol
final upcomingEventsProvider =
    FutureProvider.family<List<StockEvent>, String>((ref, symbol) async {
  return EventsService.getUpcomingEventsForSymbol(symbol);
});

// Get past events for a symbol
final pastEventsProvider = FutureProvider.family<List<StockEvent>, String>((ref, symbol) async {
  return EventsService.getPastEventsForSymbol(symbol);
});

// Get events by type
final eventsByTypeProvider = FutureProvider.family<List<StockEvent>, (String, String)>(
  (ref, params) async {
    return EventsService.getEventsByType(params.$1, params.$2);
  },
);

// Add event
final addEventProvider = FutureProvider.family<bool, (String, StockEvent)>(
  (ref, params) async {
    final result = await EventsService.addEvent(params.$1, params.$2);
    if (result) {
      ref.invalidate(eventsProvider(params.$1));
      ref.invalidate(upcomingEventsProvider(params.$1));
      ref.invalidate(pastEventsProvider(params.$1));
    }
    return result;
  },
);

// Update event
final updateEventProvider = FutureProvider.family<bool, (String, StockEvent)>(
  (ref, params) async {
    final result = await EventsService.updateEvent(params.$1, params.$2);
    if (result) {
      ref.invalidate(eventsProvider(params.$1));
      ref.invalidate(upcomingEventsProvider(params.$1));
      ref.invalidate(pastEventsProvider(params.$1));
    }
    return result;
  },
);

// Delete event
final deleteEventProvider = FutureProvider.family<bool, (String, String)>(
  (ref, params) async {
    final result = await EventsService.deleteEvent(params.$1, params.$2);
    if (result) {
      ref.invalidate(eventsProvider(params.$1));
      ref.invalidate(upcomingEventsProvider(params.$1));
      ref.invalidate(pastEventsProvider(params.$1));
    }
    return result;
  },
);
