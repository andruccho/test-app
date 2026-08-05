package com.example.goodbyeworld;

import android.app.Activity;
import android.content.pm.PackageInfo;
import android.graphics.Color;
import android.os.Bundle;
import android.view.Gravity;
import android.widget.TextView;

public class MainActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        String version = "?";
        try {
            PackageInfo pi = getPackageManager().getPackageInfo(getPackageName(), 0);
            version = pi.versionName + " (code " + pi.getLongVersionCode() + ")";
        } catch (Exception e) {
            version = "unavailable";
        }

        TextView tv = new TextView(this);
        tv.setText("Goodbye World\n\nv" + version);
        tv.setTextSize(28);
        tv.setGravity(Gravity.CENTER);
        tv.setTextColor(Color.WHITE);
        tv.setBackgroundColor(Color.parseColor("#B71C1C"));
        setContentView(tv);
    }
}
