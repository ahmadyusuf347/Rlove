# Dijalankan otomatis oleh GitHub Actions setelah `flutter create`.
import os, re

# 1) Manifest: izin INTERNET (wajib untuk build release) + nama aplikasi
p = 'android/app/src/main/AndroidManifest.xml'
s = open(p, encoding='utf-8').read()
if 'android.permission.INTERNET' not in s:
    s = s.replace('<application', '    <uses-permission android:name="android.permission.INTERNET"/>\n    <application', 1)
s = re.sub(r'android:label="[^"]*"', 'android:label="Rlove"', s, count=1)
open(p, 'w', encoding='utf-8').write(s)
print('AndroidManifest dipatch')

# 2) Gradle: minSdk >= 23 (syarat Firestore) + matikan lint release
CFG = {
    'android/app/build.gradle.kts': ('maxOf(23, flutter.minSdkVersion)',
        '    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }\n'),
    'android/app/build.gradle': ('Math.max(23, flutter.minSdkVersion)',
        '    lint {\n        checkReleaseBuilds false\n        abortOnError false\n    }\n'),
}
for f, (minsdk, lint) in CFG.items():
    if not os.path.exists(f):
        continue
    t = open(f, encoding='utf-8').read()
    t = re.sub(r'minSdk(Version)?\s*=?\s*flutter\.minSdkVersion', 'minSdk = ' + minsdk, t)
    if 'checkReleaseBuilds' not in t:
        t = re.sub(r'(\nandroid\s*\{\n)', lambda m: m.group(1) + lint, t, count=1)
    open(f, 'w', encoding='utf-8').write(t)
    print('gradle dipatch:', f)
