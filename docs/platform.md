# Native activity contract

Use Flutter MethodChannel victory_view/activity/v1 and the standard codec. Implement supported returning a Boolean, start and update accepting the same map, and end with no arguments. The last three return null on success or a platform error. Only one activity is pinned. Missing implementations leave ordinary in-app tracking available.

Example payload

    {"title":"Evening","chip":"0/3","summary":"0/3 met · Live · P2 8:22","rows":[{"name":"Miller","label":"PTS O 17.5","value":"10"},{"name":"Miller","label":"3PM O 1.5","value":"—"},{"name":"CHA","label":"Spread +4.5","value":"-2"}]}

Rows are ordered. A spread value is the raw score differential. The chip counts only met final conditions. Stale means a fetch failed or data expired. The payload includes all rows. Each platform chooses how many fit.

## Android

MainActivity handles permission and routes calls. TrackingService owns the ongoing notification while the Flutter activity remains attached. TicketNotification requests promotion with BigTextStyle and six rows plus an overflow count. Samsung controls promotion and clipping. A successful method call does not prove promotion. The earlier prototype had the developer option for all apps enabled.

Dart schedules network updates. This service does not create a headless engine, keep a wake lock or guarantee delivery during sleep. Removing the task stops the service. OS time limits apply. Start tracking near game time. Editing a pinned ticket stops its activity. The public notification can show details on the lock screen. If Android stops the tracking service, the next failed update clears the pinned state and the user can start it again.

## iOS handoff

On macOS configure signing for Runner and a widget extension, add Live Activities support, implement the channel in the Flutter engine lifecycle and render the supplied data using SwiftUI and ActivityKit. Test permission denial, locked display and end. Keep ESPN and condition logic in Dart. Treat remote APNs updates as separate work if suspension prevents refresh. No server is configured.

- https://docs.flutter.dev/platform-integration/platform-channels
- https://developer.android.com/develop/ui/views/notifications/live-update
- https://developer.apple.com/documentation/activitykit
