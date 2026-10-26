package com.fuse.android.widget;

import android.content.Context;
import android.content.res.Configuration;
import android.util.TypedValue;
import android.view.ContextThemeWrapper;
import android.widget.CalendarView;
import android.widget.DatePicker;
import android.app.DatePickerDialog;
import android.widget.TextView;

public class FuseDatePicker {

    public static Context createContext(Context base, String localeId) {
        if (localeId == null || localeId.length() == 0)
            return base;

        java.util.Locale locale = java.util.Locale.forLanguageTag(localeId.replace('_', '-'));
        Configuration config = new Configuration(base.getResources().getConfiguration());
        config.setLocale(locale);

        ContextThemeWrapper wrapper = new ContextThemeWrapper(base, 0);
        wrapper.applyOverrideConfiguration(config);
        return wrapper;
    }

    public static String formatDate(Context context, long msSince1970InUtc, String dateFormat) {
        java.util.Calendar cal = java.util.Calendar.getInstance(
            java.util.TimeZone.getTimeZone("UTC"), java.util.Locale.getDefault());
        cal.setTimeInMillis(msSince1970InUtc);

        java.text.DateFormat formatter;
        if (dateFormat == null || dateFormat.length() == 0) {
            formatter = android.text.format.DateFormat.getMediumDateFormat(context);
        } else {
            try {
                formatter = new java.text.SimpleDateFormat(dateFormat, getLocale(context));
            } catch (IllegalArgumentException e) {
                formatter = android.text.format.DateFormat.getMediumDateFormat(context);
            }
        }

        // The value represents a date in UTC, so format it in UTC as well.
        formatter.setTimeZone(java.util.TimeZone.getTimeZone("UTC"));
        return formatter.format(cal.getTime());
    }

    public static DatePicker createDatePicker(Context context, String localeId) {
        java.util.Locale previous = java.util.Locale.getDefault();
        applyDefaultLocale(localeId);
        try {
            return new DatePicker(context);
        } finally {
            java.util.Locale.setDefault(previous);
        }
    }

    public static DatePickerDialog createDatePickerDialog(Context context,
            DatePickerDialog.OnDateSetListener listener, int year, int month, int dayOfMonth,
            String localeId) {
        java.util.Locale previous = java.util.Locale.getDefault();
        applyDefaultLocale(localeId);
        try {
            return new DatePickerDialog(context, listener, year, month, dayOfMonth);
        } finally {
            java.util.Locale.setDefault(previous);
        }
    }

    // The DatePicker spinner delegate reads Locale.getDefault() at construction time,
    // so apply the requested locale briefly while creating the native control.
    static void applyDefaultLocale(String localeId) {
        if (localeId == null || localeId.length() == 0)
            return;
        java.util.Locale.setDefault(java.util.Locale.forLanguageTag(localeId.replace('_', '-')));
    }

    public static void applyFirstDayOfWeek(DatePicker datePicker, int firstDayOfWeek) {
        if (datePicker == null || firstDayOfWeek < 1 || firstDayOfWeek > 7)
            return;

        datePicker.setFirstDayOfWeek(firstDayOfWeek);
    }

    public static void applyTint(DatePicker datePicker, TextView label, float r, float g, float b, float a) {
        if (label != null)
            applyLabelColor(label.getContext(), label, r, g, b, a);

        if (datePicker == null || a <= 0)
            return;

        CalendarView calendarView = datePicker.getCalendarView();
        if (calendarView == null)
            return;

        int color = toColor(r, g, b, a);
        calendarView.setSelectedWeekBackgroundColor(withAlpha(color, 0.2f));
        calendarView.setFocusedMonthDateColor(color);
        calendarView.setUnfocusedMonthDateColor(withAlpha(color, 0.4f));
        calendarView.setWeekSeparatorLineColor(withAlpha(color, 0.2f));
    }

    static void applyLabelColor(Context context, TextView label, float r, float g, float b, float a) {
        if (a > 0) {
            label.setTextColor(toColor(r, g, b, a));
            return;
        }

        TypedValue value = new TypedValue();
        if (context.getTheme().resolveAttribute(android.R.attr.textColorPrimary, value, true)) {
            if (value.resourceId != 0)
                label.setTextColor(context.getResources().getColorStateList(value.resourceId));
            else
                label.setTextColor(value.data);
        } else {
            label.setTextColor(android.graphics.Color.DKGRAY);
        }
    }

    static java.util.Locale getLocale(Context context) {
        Configuration config = context.getResources().getConfiguration();
        if (android.os.Build.VERSION.SDK_INT >= 24)
            return config.getLocales().get(0);
        else
            return config.locale;
    }

    static int toColor(float r, float g, float b, float a) {
        return android.graphics.Color.argb(toByte(a), toByte(r), toByte(g), toByte(b));
    }

    static int toByte(float value) {
        int v = (int)(value * 255.0f);
        return Math.max(0, Math.min(255, v));
    }

    static int withAlpha(int color, float alpha) {
        return (color & 0x00FFFFFF) | (toByte(alpha) << 24);
    }
}
