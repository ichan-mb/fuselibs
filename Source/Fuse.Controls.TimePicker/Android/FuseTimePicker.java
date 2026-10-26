package com.fuse.android.widget;

import android.content.Context;
import android.content.res.Configuration;
import android.util.TypedValue;
import android.view.ContextThemeWrapper;
import android.widget.TextView;

public class FuseTimePicker {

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

    public static String formatTime(Context context, long msSince1970InUtc, boolean is24HourView) {
        java.util.Calendar cal = java.util.Calendar.getInstance(
            java.util.TimeZone.getTimeZone("UTC"), java.util.Locale.getDefault());
        cal.setTimeInMillis(msSince1970InUtc);

        String skeleton = is24HourView ? "Hm" : "hm";
        String pattern = android.text.format.DateFormat.getBestDateTimePattern(
            getLocale(context), skeleton);
        java.text.SimpleDateFormat formatter =
            new java.text.SimpleDateFormat(pattern, getLocale(context));
        formatter.setTimeZone(java.util.TimeZone.getTimeZone("UTC"));
        return formatter.format(cal.getTime());
    }

    public static void applyTint(TextView label, float r, float g, float b, float a) {
        if (label != null)
            applyLabelColor(label.getContext(), label, r, g, b, a);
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
}
