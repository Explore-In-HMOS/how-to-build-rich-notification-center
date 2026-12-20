# How to Build Rich Notification Center

HarmonyOS smart watch codelab for Notification Kit: a "Notify Hub" screen lists four sample messages with priorities (Critical, High, Normal, Muted), filter chips (All, Priority, Quiet) and per-message Reply and Snooze buttons. Each button publishes a multi-line notification in a group, routed to a slot by priority, with action buttons (Reply with a `NotificationUserInput` quick-reply field, Snooze, Dismiss) whose `WantAgent`s send common events back to the page; the page then marks the message replied, dismissed or snoozed (republished after 10 s). Bottom actions request notification permission, publish a digest that uses the `downloadTemplate` template when `isSupportTemplate` allows it, and clear everything; the header shows the active notification count, groups and sound/vibration flags. Part of the [Explore-In-HMOS sample catalog](https://github.com/Explore-In-HMOS/hmos-index).

## Project

| | |
|---|---|
| Platform | Smart wearable (HarmonyOS watch), `deviceTypes: ["wearable"]` |
| Language | ArkTS with ArkUI, Stage model, single page (`pages/Index`) |
| SDK | Target HarmonyOS 6.0.0(20), compatible 5.1.0(18) (`build-profile.json5`) |
| Kits | Notification Kit (`notificationManager`), Ability Kit (`wantAgent`), Basic Services Kit (`commonEventManager`) |
| Permissions | `ohos.permission.INTERNET` (declared, not used); notification permission is requested at runtime with `requestEnableNotification` |
| Bundle | `com.hmosdemos.wearable.how_to_build_rich_notification_center` |
| Tested on | Huawei Watch 5, HarmonyOS wearable emulator |

## Layout

| Path | Role |
|---|---|
| `entry/src/main/ets/pages/Index.ets` | Whole hub: `HubMessage` list, slots, publish, digest, clear, `WantAgent` creation, common event subscriber and `handleActionEvent`, UI builders |
| `entry/src/main/ets/model/NotificationModule.ets` | Helpers: bundle option, quick-reply input, action buttons, digest template, flag summary |

## How the notification loop works

- `bootstrap()` runs on `aboutToAppear`: subscribe to the three action events, add the `SOCIAL_COMMUNICATION`, `SERVICE_INFORMATION` and `CONTENT_INFORMATION` slots, read active notifications. The subscriber is removed in `aboutToDisappear`.
- Action buttons use `SEND_COMMON_EVENT` agents with actions `com.hmosdemos.richnotificationwatch.action.REPLY|DISMISS|SNOOZE` and `messageId` in the parameters; request codes are offset per action (2000, 3000, 4000 + id) so agents do not collide.
- `BUNDLE_NAME` in `Index.ets` is `com.hmosdemos.richnotificationwatch`, which does not match `AppScope/app.json5`; the open-app `WantAgent` and the digest's bundle text use it, so tapping a notification body does not open this app until the constant matches the real bundle name.
- Snooze and the event loop live in the page; if the page is gone, action events are not handled.
- The header text "HarmonyOS 6.0.1(21)" is hard-coded and does not reflect the device.

## Build and run

1. Open the repository root in DevEco Studio 6.0 or later (SDK 6.0.0(20)); the first sync runs `ohpm install`.
2. Signing: `signingConfigs` in `build-profile.json5` is empty on purpose. Use File > Project Structure > Signing Configs > Automatically generate signature, or a manual profile with the watch UDID.
3. Build: Build > Build Hap(s), or `hvigorw assembleHap --mode module -p product=default` with the DevEco command line tools.
4. Run on a watch or the emulator, then tap Allow before publishing. Device setup: [Run on a Smart Wearable](https://github.com/Explore-In-HMOS/hmos-index/blob/main/docs/GETTING_STARTED.md#5-run-on-a-smart-wearable).

## Conventions

- Write "HarmonyOS", never "HarmonyOS NEXT" or "Harmony OS", in code, strings and docs.
- The first line of `README.md` is the catalog index note; keep it first. README titles use "How To ..." with every word capitalized.
- Request notification permission before every publish (the code does this in `publishRichMessage` and `publishTemplateDigest`).
- Keep notification ids equal to message ids so `cancel(messageId)` matches.
- Never commit signing material (`*.p12`, `*.cer`, `*.p7b`).
- License: MIT, `Copyright (c) <year> Explore-In-HMOS`.
