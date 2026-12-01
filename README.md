# SpendWise frontend

Flutter 3.22+ / Dart 3.4+ client using Riverpod, GoRouter, Dio, secure token storage, fl_chart, and INR formatting.

## Run on an Android phone with USB

1. On the phone, open **Settings → About phone** and tap **Build number** seven times to enable Developer options.
2. Open **Settings → Developer options** and turn on **USB debugging**.
3. Connect the phone to the PC with a data cable and tap **Allow** on the "Allow USB debugging?" prompt.
4. Start the API first (see [backend/README.md](../backend/README.md)).

From this directory, install dependencies and confirm the phone is listed:

```powershell
flutter pub get
flutter devices
```

Run the app on the phone, using its device ID if more than one device is connected:

```powershell
flutter run -d <device-id> --dart-define=API_BASE_URL=http://<pc-lan-ip>:8081/api/v1
```

Find the PC's LAN IPv4 address with `ipconfig`. Do not use `localhost` as the API host on a physical phone; it points back to the phone itself. The Android cleartext HTTP setting is enabled for debug builds only.

### Wireless debugging

The same commands work over Wi-Fi. Pair and connect the phone with `adb` (Wireless debugging in Developer options), keep the phone and PC on the same network, and allow inbound connections to the API port through Windows Firewall on the private network.

## Run in the browser

```powershell
flutter run -d chrome --web-port 5173
```

## What's in the app

- **Home:** this month's income, spending, balance, budget, and recent expenses.
- **Activity:** add, search, filter, edit, and delete expenses, with a switch to spending insights.
- **Budgets:** monthly overall and per-category budgets with threshold alerts.
- **Profile:** your details, salary record, password change, and sign-out.

For the complete feature reference, see [APP_FUNCTIONALITY.md](../APP_FUNCTIONALITY.md).
