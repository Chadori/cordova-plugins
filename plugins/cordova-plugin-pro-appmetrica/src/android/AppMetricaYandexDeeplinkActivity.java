package com.chadorivirtual.chadori.mobile.appmetrica;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;

import androidx.annotation.Nullable;

import io.appmetrica.analytics.AppMetrica;

public class AppMetricaYandexDeeplinkActivity extends Activity {

    private void routeToMainActivity(final Intent sourceIntent) {
        Intent launchIntent = getPackageManager().getLaunchIntentForPackage(getPackageName());
        if (launchIntent == null) {
            finish();
            return;
        }

        if (sourceIntent != null && sourceIntent.getData() != null) {
            launchIntent.setData(sourceIntent.getData());
        }

        launchIntent.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        startActivity(launchIntent);
        finish();
    }

    @Override
    protected void onCreate(@Nullable final Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        if (savedInstanceState == null) {
            AppMetrica.reportAppOpen(this);
        }

        routeToMainActivity(getIntent());
    }

    @Override
    protected void onNewIntent(final Intent intent) {
        super.onNewIntent(intent);
        AppMetrica.reportAppOpen(intent);
        routeToMainActivity(intent);
    }
}
