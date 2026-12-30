package moe.quill.nanotes;

import android.content.Intent;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.text.InputType;
import android.util.Log;
import android.widget.FrameLayout;

import androidx.activity.ComponentActivity;
import androidx.activity.EdgeToEdge;
import androidx.activity.OnBackPressedCallback;
import androidx.activity.SystemBarStyle;
import androidx.browser.customtabs.CustomTabsIntent;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

import org.json.JSONException;
import org.json.JSONObject;

import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;

import moe.quill.nativeui.BloodView;

/** Holds the Blood window. The app itself is in blood/. */
public final class MainActivity extends ComponentActivity {
    private static final int BACKGROUND = 0xFF09090B;
    private static boolean ready;
    private BloodView view;

    @Override
    protected void onCreate(Bundle state) {
        EdgeToEdge.enable(this, SystemBarStyle.dark(Color.TRANSPARENT), SystemBarStyle.dark(Color.TRANSPARENT));
        super.onCreate(state);
        try {
            prepare();
        } catch (IOException | JSONException e) {
            throw new IllegalStateException("Can't set up the app's folder", e);
        }
        view = new BloodView(this, this::told, false);
        // The app reads this before anything else.
        say("HOME=" + getFilesDir() + "\nNANOTES_CONFIG=" + getFilesDir() + "/config\nNANOTES_FONTS=" + getFilesDir()
                + "/fonts\nTMPDIR=" + getCacheDir());
        view.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE
                | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);
        FrameLayout root = new FrameLayout(this);
        root.setBackgroundColor(BACKGROUND);
        root.addView(view);
        // Keep the window clear of the bars, the notch and the keyboard.
        ViewCompat.setOnApplyWindowInsetsListener(root, (v, insets) -> {
            Insets edge = insets.getInsets(WindowInsetsCompat.Type.systemBars()
                    | WindowInsetsCompat.Type.displayCutout() | WindowInsetsCompat.Type.ime());
            v.setPadding(edge.left, edge.top, edge.right, edge.bottom);
            return WindowInsetsCompat.CONSUMED;
        });
        setContentView(root);
        getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
            @Override
            public void handleOnBackPressed() {
                say("back");
            }
        });
    }

    /** Puts the app's files where it looks for them. */
    private void prepare() throws IOException, JSONException {
        if (ready) return;
        File files = getFilesDir();
        File config = new File(files, "config");
        File fonts = new File(files, "fonts");
        Files.createDirectories(config.toPath());
        Files.createDirectories(fonts.toPath());
        for (String name : new String[] {"Inter-Regular.ttf", "Inter-Medium.ttf", "Inter-SemiBold.ttf", "Inter-MediumItalic.ttf"}) {
            try (InputStream in = getAssets().open(name)) {
                Files.copy(in, new File(fonts, name).toPath(), StandardCopyOption.REPLACE_EXISTING);
            }
        }
        // The WebView app kept only the server's address, so start from that.
        File settings = new File(config, "settings.json");
        String server = getSharedPreferences("shell", MODE_PRIVATE).getString("server_origin", null);
        if (server != null && !settings.exists()) {
            Files.write(settings.toPath(), new JSONObject().put("syncUrl", server).toString().getBytes(StandardCharsets.UTF_8));
        }
        ready = true;
    }

    private void say(String word) {
        view.send(word.getBytes(StandardCharsets.UTF_8));
    }

    private void told(byte[] bytes) {
        String[] said = new String(bytes, StandardCharsets.UTF_8).split("\n", 2);
        if (said[0].equals("leave")) {
            moveTaskToBack(true);
        } else if (said[0].equals("trouble") && said.length == 2) {
            Log.e("nanotes", said[1]);
        } else if (said[0].equals("open") && said.length == 2) {
            open(Uri.parse(said[1]));
        } else if (said[0].equals("install") && said.length == 2) {
            InstallResult.install(this, new File(said[1]));
        }
    }

    /** Only web addresses leave the app. */
    private void open(Uri link) {
        String scheme = link.getScheme();
        if (!"https".equalsIgnoreCase(scheme) && !"http".equalsIgnoreCase(scheme)) return;
        try {
            new CustomTabsIntent.Builder().build().launchUrl(this, link);
        } catch (RuntimeException noTabs) {
            try {
                startActivity(new Intent(Intent.ACTION_VIEW, link));
            } catch (RuntimeException noBrowser) {
                // Nothing on this phone opens web pages.
            }
        }
    }

    @Override
    protected void onPause() {
        say("pause");
        super.onPause();
    }
}
