# Poe o app na tela inicial da Fire TV (entrada de TV e banner). Roda a cada pacote.
import shutil, pathlib
raiz = pathlib.Path(__file__).resolve().parent.parent
base = raiz / "android/build"
(base / "res/drawable").mkdir(parents=True, exist_ok=True)
shutil.copy(raiz / "nativo/tv_banner.png", base / "res/drawable/tv_banner.png")
m = base / "src/main/AndroidManifest.xml"
t = m.read_text()
if "GodotAppTvLauncher" not in t:
    bloco = '''        <activity-alias
            android:name=".GodotAppTvLauncher"
            android:targetActivity=".GodotApp"
            android:exported="true"
            android:banner="@drawable/tv_banner"
            android:icon="@drawable/tv_banner"
            android:label="@string/godot_project_name_string">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LEANBACK_LAUNCHER" />
            </intent-filter>
        </activity-alias>

    </application>'''
    assert t.count("</application>") == 1
    t = t.replace("    </application>", bloco).replace('android:icon="@mipmap/icon"', 'android:icon="@mipmap/icon"\n        android:banner="@drawable/tv_banner"', 1)
    m.write_text(t)
