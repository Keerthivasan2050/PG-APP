package com.pgi.pgfinder.pg_finder

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone

class QuoteWidgetProvider : HomeWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action
        if (action == Intent.ACTION_DATE_CHANGED ||
            action == Intent.ACTION_TIME_CHANGED ||
            action == Intent.ACTION_TIMEZONE_CHANGED
        ) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, QuoteWidgetProvider::class.java))
            if (ids.isNotEmpty()) {
                onUpdate(context, manager, ids, getHomeWidgetPrefs(context))
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val todayKey = getTodayDateKey()
        val storedDate = widgetData.getString("quote_date", "")
        var quoteText = widgetData.getString("quote_text", null)
        var quoteCategory = widgetData.getString("quote_category", null)

        if (storedDate != todayKey || quoteText.isNullOrBlank()) {
            val offlineQuote = getOfflineQuoteForToday()
            quoteText = offlineQuote.first
            quoteCategory = offlineQuote.second
        }

        val displayDate = SimpleDateFormat("EEE, dd MMM", Locale.getDefault()).format(Calendar.getInstance().time)

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.quote_widget_layout).apply {
                setTextViewText(R.id.widget_quote, "“$quoteText”")
                setTextViewText(R.id.widget_date, displayDate)
                setTextViewText(R.id.widget_category, "${quoteCategory ?: "Inspiration"} • Daily Quote")

                val pendingIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java
                )
                setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun getHomeWidgetPrefs(context: Context): SharedPreferences {
        return context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
    }

    private fun getTodayDateKey(): String {
        val formatter = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        return formatter.format(Calendar.getInstance().time)
    }

    private fun getOfflineQuoteForToday(): Pair<String, String> {
        val cal = Calendar.getInstance()
        val utcCal = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply {
            clear()
            set(cal.get(Calendar.YEAR), cal.get(Calendar.MONTH), cal.get(Calendar.DAY_OF_MONTH))
        }
        val epochDay = utcCal.timeInMillis / 86_400_000L
        val idx = (((epochDay % OFFLINE_QUOTES.size) + OFFLINE_QUOTES.size) % OFFLINE_QUOTES.size).toInt()
        return OFFLINE_QUOTES[idx]
    }

    companion object {
        private val OFFLINE_QUOTES = listOf(
            "Every great journey begins from a place where you feel safe, rested, and inspired." to "Growth",
            "Small steps taken consistently in a new city build the foundation of an extraordinary career." to "Focus",
            "Your environment shapes your energy; choose spaces that nurture clarity and calm." to "Wellbeing",
            "Discipline on ordinary mornings turns ambitious dreams into everyday reality." to "Discipline",
            "A peaceful room at the end of a busy day is fuel for tomorrow’s breakthroughs." to "Balance",
            "Growth rarely feels comfortable at first, yet every unfamiliar street soon feels like home." to "Courage",
            "Invest your energy in learning deeply, building kindly, and resting well." to "Wisdom",
            "Opportunity rewards those who show up prepared, curious, and resilient." to "Success",
            "True independence starts when you take ownership of your daily habits and surroundings." to "Independence",
            "Keep your goals clear, your workspace tidy, and your mindset open to discovery." to "Clarity",
            "Even the tallest skyline was built one steady brick and one focused morning at a time." to "Persistence",
            "Surround yourself with people who celebrate effort and inspire higher standards." to "Community",
            "Good rest is not a pause from progress; it is the engine behind sustained excellence." to "Balance",
            "Challenges in a new city are simply invitations to discover how capable you truly are." to "Resilience",
            "Start today with gratitude for how far you have come and curiosity for where you are going." to "Mindset",
            "Consistency beats intensity when you are building a life you are proud to live." to "Habits",
            "Make time each evening to reflect, recharge, and reset for a brighter tomorrow." to "Calm",
            "Kindness toward neighbours and roommates turns shared spaces into lasting friendships." to "Community",
            "Let today’s effort be stronger than yesterday’s hesitation." to "Action",
            "Comfort and ambition belong together when your living space supports your focus." to "Focus",
            "Every skill you master today gives your future self more freedom tomorrow." to "Learning",
            "Progress is quiet: it happens in early alarms, focused study hours, and thoughtful choices." to "Discipline",
            "Do not wait for ideal conditions; create steady momentum right where you stand." to "Momentum",
            "Healthy routines in food, sleep, and study multiply everything else you do." to "Wellbeing",
            "Courage is packing your bags for a new chapter and trusting yourself to thrive." to "Courage",
            "Your budget sets boundaries, but your resourcefulness creates abundance." to "Mindset",
            "A supportive community can turn a challenging week into a shared victory." to "Community",
            "Focus on what you can improve today, and let small wins compound over months." to "Growth",
            "Great hospitality is built on trust, cleanliness, and genuine care for every resident." to "Hospitality",
            "Protect your peace as carefully as you protect your schedule." to "Balance",
            "New beginnings feel lighter when you plan wisely and step forward with confidence." to "Clarity",
            "Excellence is simply caring enough to get the small details right every single day." to "Craft",
            "Celebrate quiet progress—finished assignments, timely commutes, and peaceful sleep." to "Gratitude",
            "When your morning starts with purpose, the rest of the day aligns with ease." to "Purpose",
            "Adaptability is a superpower when navigating new campuses, offices, and neighbourhoods." to "Resilience",
            "Choose environments that respect your time, safety, and aspirations." to "Standards",
            "Success is rarely accidental; it grows out of daily preparation and quiet patience." to "Persistence",
            "A fresh morning brings twenty-four new hours to learn, build, and encourage someone." to "Optimism",
            "Strong foundations—health, shelter, and learning—make every dream achievable." to "Foundation",
            "Stay humble while learning, steady while working, and hopeful while waiting." to "Wisdom",
            "Your current address is a launchpad, not a limit." to "Ambition",
            "Clarity comes from action: compare your options, trust your values, and decide boldly." to "Action",
            "Every honest effort leaves you wiser, stronger, and better prepared than before." to "Growth",
            "Take pride in creating spaces where people feel welcomed, respected, and secure." to "Hospitality",
            "Momentum loves simplicity: pick one meaningful goal today and finish it well." to "Focus",
            "Even on rainy commutes or busy Mondays, your dedication is shaping your future." to "Persistence",
            "Balance hard work with warm meals, honest rest, and time with good friends." to "Balance",
            "A clear mind and a welcoming room can transform an entire week." to "Wellbeing",
            "Confidence grows every time you keep a promise you made to yourself." to "Discipline",
            "Look for places and people that help you become the best version of yourself." to "Standards",
            "Patience and persistence turn unfamiliar cities into chapters you will always cherish." to "Journey",
            "Build habits today that your future self will thank you for a year from now." to "Habits",
            "Dream boldly, plan practically, and take the next right step this morning." to "Purpose",
            "Peace of mind begins when your everyday essentials are reliable and close at hand." to "Calm",
            "Today is an ideal day to move closer to the life and career you envision." to "Optimism"
        )
    }
}
