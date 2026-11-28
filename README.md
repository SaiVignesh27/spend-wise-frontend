# SpendWise frontend

Flutter 3.22+ / Dart 3.4+ client using Riverpod, GoRouter, Dio, secure token storage, fl_chart, and INR formatting.

## Run on an Android phone

Install Flutter and the Android SDK, enable Wireless debugging on the phone, and pair/connect it to the PC with Android Debug Bridge (`adb`). Keep both devices on the same Wi-Fi network. Start the backend first and make sure Windows Firewall allows inbound connections to port `8080` on the private network.

From this directory, install dependencies and confirm Flutter sees the paired phone:

```powershell
flutter pub get
flutter devices
```

Run the app using the phone's device ID and the PC's Wi-Fi IPv4 address (find it with `ipconfig`):

```powershell
flutter run -d <device-id> --dart-define=API_BASE_URL=http://<pc-wifi-ip>:8081/api/v1
```

Do not use `localhost` as the API host on a physical phone; that address points back to the phone. The Android cleartext HTTP setting is enabled for debug builds only.

## Navigation and roles

Regular users can manage their own expenses, budgets, salary records, and insights. Expenses and insights share one Activity destination with an in-page switch. Administrators can use the navigation drawer or bottom navigation to view the platform overview and create accounts. The responsive admin overview highlights recent account activity, monthly growth, budget health, spending/category trends, top spending accounts, and recent activity; its shortcuts open user and Activity views. Selecting an account in the overview or directory opens that user's expenses. Admin Activity requires a selected account and scopes both expenses and insights to it. Administrators can add, edit, or delete expenses only for another selected account. Admin profile contains account details and sign-out, but no personal salary form. System back returns through the previously selected sections; at the home section it asks before exiting.

The app supports email sign-in, token refresh, expense and budget management, salary history, spending charts, and an administrator dashboard/user directory. Users can create an account from the sign-up screen; administrators can also provision regular accounts from the protected user directory. UPI expenses capture the app used for payment, and budgets use the same category options as expenses.

For the complete user, administrator, API, security, and data functionality reference, see the project-level [APP_FUNCTIONALITY.md](../APP_FUNCTIONALITY.md).
