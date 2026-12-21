package ps202.launcher;

import android.app.Activity;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.os.Bundle;
import android.os.SystemClock;
import android.provider.Settings;
import android.view.Gravity;
import android.view.KeyEvent;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;

/** Minimal home screen: launches RetroArch once per boot;
 *  when you quit RetroArch it shows a few big buttons (gamepad friendly). */
public class Home extends Activity {
    private Button first;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        LinearLayout l = new LinearLayout(this);
        l.setOrientation(LinearLayout.VERTICAL);
        l.setGravity(Gravity.CENTER);
        l.setBackgroundColor(Color.rgb(10, 40, 110));
        l.setPadding(60, 20, 60, 20);
        TextView t = new TextView(this);
        t.setText("RetroArch Boot");
        t.setTextSize(30);
        t.setTextColor(Color.WHITE);
        t.setGravity(Gravity.CENTER);
        l.addView(t);
        first = button(l, "Play (RetroArch)", new View.OnClickListener() {
            public void onClick(View v) { openRetroArch(); } });
        button(l, "Wi-Fi", new View.OnClickListener() {
            public void onClick(View v) { open(new Intent(Settings.ACTION_WIFI_SETTINGS)); } });
        button(l, "Android settings", new View.OnClickListener() {
            public void onClick(View v) { open(new Intent(Settings.ACTION_SETTINGS)); } });
        setContentView(l);
        first.requestFocus();
    }

    private Button button(LinearLayout l, String label, View.OnClickListener action) {
        Button p = new Button(this);
        p.setText(label);
        p.setTextSize(24);
        p.setFocusable(true);
        p.setOnClickListener(action);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.topMargin = 12;
        l.addView(p, lp);
        return p;
    }

    @Override
    protected void onResume() {
        super.onResume();
        // auto-start RetroArch only once per boot (boot time in minutes as the key)
        long bootTime = (System.currentTimeMillis() - SystemClock.elapsedRealtime()) / 60000L;
        SharedPreferences sp = getSharedPreferences("boot", MODE_PRIVATE);
        if (sp.getLong("boot_time", -1) != bootTime) {
            sp.edit().putLong("boot_time", bootTime).commit();
            openRetroArch();
        } else {
            first.requestFocus();
        }
    }

    private void openRetroArch() {
        Intent i = getPackageManager().getLaunchIntentForPackage("com.retroarch");
        if (i != null) open(i);
    }

    private void open(Intent i) {
        try {
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            startActivity(i);
        } catch (Exception e) { /* app missing: stay here */ }
    }

    @Override
    public boolean onKeyDown(int code, KeyEvent e) {
        if (code == KeyEvent.KEYCODE_BUTTON_A || code == KeyEvent.KEYCODE_BUTTON_START) {
            View v = getCurrentFocus();
            if (v != null) { v.performClick(); return true; }
        }
        if (code == KeyEvent.KEYCODE_BACK || code == KeyEvent.KEYCODE_BUTTON_B) return true;
        return super.onKeyDown(code, e);
    }
}
