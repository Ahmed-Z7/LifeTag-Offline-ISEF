# Life Tag – Offline ISEF Demo

This is the Life Tag prototype (QR bracelet → PIN → medical profile → guardian alert → live chat), adapted to run with **no internet and no mobile signal**. One laptop is the whole server. The phones connect to it over a local Wi-Fi network.

It is built from `Prototypes/lifeTag_(current)` in the main Life Tag repo. The original project is unchanged.

```
          Wi-Fi router or hotspot (no internet needed)
  ┌──────────────────────┬────────────────────────┬──────────────────────┐
  Laptop                 Helper phone             Guardian phone
  start-offline-demo     scans the bracelet QR    Life Tag Guardian app
  website + API + DB     http://<laptop-ip>:5094/A7K92M   (polls the laptop)
```

## What you need

| Item | Notes |
|---|---|
| Windows laptop | Install the **.NET 8 SDK** once, while you still have internet: https://dotnet.microsoft.com/download/dotnet/8.0 |
| Wi-Fi network | A pocket/travel router is recommended. It needs no SIM and no internet. Windows Mobile Hotspot can also work. |
| Helper phone | Any phone with a camera and a browser |
| Guardian phone | Android, with the Guardian APK installed (see step 3) |

Nothing else is required. You don't need a database server, Node.js or Firebase. The website is already built into `Backend/LifeTag.Api/wwwroot`, and the database is a local file that is created automatically.

## Setup (do this once, at home, with internet)

1. **Get the code.** Download the ZIP from GitHub (Code → Download ZIP) or `git clone` it, then unzip it to e.g. `D:\LifeTag-Offline`.
2. **Install the .NET 8 SDK** from the link above.
3. **Install the Guardian app on the Android phone.** Open this repo's **Releases** page on the phone, download `LifeTag-Guardian-offline.apk` from "Guardian app APK (latest build)", and install it (allow "install unknown apps"). Open the app once while online, so its fonts get cached.
4. **Do a first run** of `start-offline-demo.ps1` while online (right-click → *Run with PowerShell*). The first run downloads the .NET packages; later runs work offline. Approve the firewall prompt.

## At the booth (no internet)

1. Turn on the router. Connect the **laptop and both phones** to its Wi-Fi.
   - On the phones, **turn mobile data off**. When Android says "Wi-Fi has no internet", choose **Stay connected / Keep Wi-Fi**.
   - Tip: in the router settings, reserve a fixed IP for the laptop (e.g. `192.168.8.10`) so the printed QR codes never change.
2. On the laptop, run **`start-offline-demo.ps1`** and keep its window open. It prints the address, e.g. `Life Tag is reachable at http://192.168.8.10:5094`.
3. The browser opens **http://localhost:5094/demo-qr.html**, which shows QR codes for the 5 demo bracelets with the laptop's real address. Print them or show them on screen. Pick the address that belongs to the router's Wi-Fi.
4. **Guardian phone:** open the app → on the login screen tap **Server: …** at the bottom → enter the laptop address (e.g. `http://192.168.8.10:5094`) → **Test** → **Save**. Log in with `guardian@lifetag.demo` / `demo1234`.
   Keep the phone **plugged in to charge**, so Android doesn't put the app to sleep.

## Demo script

1. The helper scans bracelet **A7K92M** → enters PIN **1234** → sees Omar Hassan's medical profile.
2. The helper taps **Send Emergency Alert**. The alert is sent even if location is not available.
3. Within about 3 seconds the guardian phone rings and opens the SOS screen → **Acknowledge**.
4. The helper's page changes to **Guardian Responded – Open Chat**, and both sides chat.
5. The guardian closes the session.

Other things you can show: the owner dashboard at `http://<laptop-ip>:5094/signin` (`owner@lifetag.demo` / `demo1234`), editing the medical info, turning PIN protection on or off, reporting the bracelet stolen, and the admin panel at `/admin`.

**Reset between judges:** stop the server (Ctrl+C), run `reset-demo.ps1`, then start it again.

## Demo accounts

| Who | Login | Password |
|---|---|---|
| Bracelet owner (website) | owner@lifetag.demo | demo1234 |
| Guardian (mobile app) | guardian@lifetag.demo | demo1234 |
| Bracelets | A7K92M (demo profile), B4X83N, C6P59R, D2T74W, E8V36Y | PIN 1234 |

The unused bracelets (B4X83N …) show the "claim a new bracelet" flow: scan → PIN → sign up → fill in the medical profile.

## About location

Phone browsers only give GPS to **HTTPS** sites, and the offline server is plain HTTP. So by default the alert is sent **without** location, and the chat shows "Location unavailable". To show real GPS on **your own** helper phone:

1. In Chrome open `chrome://flags/#unsafely-treat-insecure-origin-as-secure`.
2. Enter `http://192.168.8.10:5094` (your laptop address), set it to **Enabled**, and relaunch Chrome.

GPS works without internet. The map tiles won't load offline, but the coordinates are still sent to the guardian.

## What changed compared with the online prototype

- **Backend** (`Backend/`): it uses a local **SQLite** file instead of the online SQL Server, and creates the tables and demo data on start. It listens on the network at `0.0.0.0:5094` and serves the React website itself, so the QR, website and API share one address. Firebase is optional and skipped when there is no key file. A new endpoint, `GET /api/emergency/pending/guardian/{id}`, lets the app pick up alerts without FCM. There are also `/api/health`, `/api/demo/addresses` and `/api/demo/qr` for the QR page.
- **Website** (`Frontend/`): fonts are bundled, so there are no Google Fonts calls. API calls use the same address (`npm run build:offline`). The alert no longer requires location. There is also a printable `demo-qr.html`.
- **Guardian app** (`lifetag_mobile/`): the server address can be changed in the app (login screen and Settings). HTTP to the laptop is allowed. A 3-second poller replaces Firebase push and opens the same SOS alarm and acknowledge screens.
- **Not included on purpose:** the database password, the Firebase service-account key, and any online URLs as defaults.

## Switching back to online

In `Backend/LifeTag.Api/appsettings.json`, set `Database:Provider` to `SqlServer` and fill in `ConnectionStrings:SqlServer`. Put `firebase-service-account.json` next to it if you want push notifications. In the app, choose **Server → Online**.

## Rebuilding

- Website changes: run `rebuild-website.ps1` (needs Node.js 20+).
- Guardian APK: every push to `main` that touches `lifetag_mobile/` builds a new APK with GitHub Actions and publishes it to the **guardian-apk-latest** release. You can also build it locally with `flutter build apk --release`, which needs the Android SDK.

## Troubleshooting

| Problem | Fix |
|---|---|
| The phone can't open the QR link | Check that the phone is on the same Wi-Fi, mobile data is off, and the address matches what the server printed. Make sure the firewall rule was approved (re-run the start script as administrator). |
| The guardian app says "Connection failed" | Settings → Server → **Test**. Use `http://` (not https) and port `5094`. |
| The guardian doesn't ring | Keep the app open or recently used and the phone charging. Make sure the guardian is linked to bracelet A7K92M (home screen). A pending alert expires after 2 minutes, so press **Retry Alert**. |
| Old data from the last judge | Run `reset-demo.ps1`. |
