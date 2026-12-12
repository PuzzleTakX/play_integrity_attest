# Play Integrity example

Run `flutter pub get`, then `flutter run` for a UI/debug smoke test.
Enter your backend base URL and linked numeric Cloud project number in the UI.
The example fetches `/nonce`, obtains a classic token, posts `{token}` to `/verify`
and displays only the server's `ok`/`reason` result.

Debug builds permit local HTTP via the debug-only manifest. Release builds require
HTTPS. No server address, project number, key or token is hardcoded or persisted.

برای تست پذیرش معتبر، applicationId و امضای انتشار را تنظیم کنید و نسخه را از
Google Play Internal testing روی گوشی واقعی نصب کنید. `flutter run` فقط برای
تست رابط و عیب‌یابی است. راهنمای کامل در [README اصلی](../README.md) است.
