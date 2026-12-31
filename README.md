> **Note:** To access all shared projects, get information about environment setup, and view other guides, please visit [Explore-In-HMOS Index](https://github.com/Explore-In-HMOS/hmos-index).
>
> **Catalog:** See this project with related samples on the [catalog website](https://explore-in-hmos.github.io/projects/how-to-build-rich-notification-center/), or [browse all samples](https://explore-in-hmos.github.io/). New here? Read the [introduction article](https://medium.com/huawei-developers/600-open-source-samples-for-building-harmonyos-apps-24bbb370caf6).

# How to Build Rich Notification Center

This app is a wearable notification hub that creates grouped notifications with NotificationKit, adds inline actions for reply, dismiss, and snooze, captures quick-reply input, and manages message priority without opening another app.

# Preview

<div>
  <img src="screenshots/1.png" width="24%">
  <img src="screenshots/2.png" width="24%">
  <img src="screenshots/3.png" width="24%">
</div>

# Use Cases

- Request notification permission from a wearable app
- Create notification slots for priority-based routing
- Publish grouped message notifications
- Create custom notification layouts with `NotificationTemplate`
- Add inline notification actions with `NotificationActionButton`
- Capture quick replies with `NotificationUserInput`
- Read active notification sound and vibration behavior with `NotificationFlags`
- Identify app bundle metadata with `NotificationCommonDef.BundleOption`
- Dismiss, snooze, and clear notifications from the watch UI

# Technology

## Stack

- **Languages**: ArkTS, ArkUI
- **Frameworks**: HarmonyOS SDK 6.0.1(21)
- **Tools**: DevEco Studio 6.0.1
- **Libraries**:
    - `@kit.ArkUI`
    - `@kit.ArkTS`
    - `@kit.AbilityKit`
    - `@kit.BasicServicesKit`
    - `@kit.NotificationKit`

# Directory Structure

```
entry/
|   src/
|       main/
│   module.json5
│
├───ets
│   ├───entryability
│   │       EntryAbility.ets
│   │
│   ├───entrybackupability
│   │       EntryBackupAbility.ets
│   │
│   ├───model
│   │     	NotificationModule.ets
│   └───pages
│     		Index.ets
```

# Constraints and Restrictions

## Supported Device

* Huawei Watch 5
* HarmonyOS wearable emulator

# License

**How to Build Rich Notification Center** is distributed under the terms of the MIT License. See the [LICENSE](LICENSE) for more information