import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:home_widget/home_widget.dart';
import '../constants/daily_quotes.dart';

class HomeWidgetService {
  static const String androidWidgetName = 'QuoteWidgetProvider';

  Future<void> syncDailyQuote([DailyQuote? quote]) async {
    if (kIsWeb || !Platform.isAndroid) return;
    final q = quote ?? getLocalQuoteForDate();
    try {
      await HomeWidget.saveWidgetData<String>('quote_text', q.quote);
      await HomeWidget.saveWidgetData<String>('quote_author', q.author);
      await HomeWidget.saveWidgetData<String>('quote_category', q.category);
      await HomeWidget.saveWidgetData<String>('quote_date', q.date);
      await HomeWidget.updateWidget(
        androidName: androidWidgetName,
        qualifiedAndroidName:
            'com.pgi.pgfinder.pg_finder.$androidWidgetName',
      );
    } catch (_) {
      // Safe no-op on environments without widget support
    }
  }
}
