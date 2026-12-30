# Native activity contract

Use Flutter MethodChannel victory_view/activity/v1 and the standard codec. Implement supported returning a Boolean, start and update accepting the same map, and end with the bet ID string. The last three return null on success or a platform error. Each bet has an independent ID. Missing implementations leave ordinary in-app tracking available.

Example payload

    {"id":"123","title":"DraftKings · Single bet","chip":"10/18","summary":"Brandon Miller · PTS O 17.5 · 10/18 · Q2","rows":[{"name":"Miller","label":"PTS O 17.5","value":"10/18","standing":"chasing","fraction":0.5556}]}

Rows are ordered. A spread value is the raw score differential. Singles show actual score with the next winning integer for overs. Parlays count currently qualifying selections. Live results are provisional. Stale selections do not count. Stale means a fetch failed or data expired. The payload includes all rows. Each platform chooses how many fit.

## Android

MainActivity handles permission and routes calls. TrackingService owns one notification per bet, using the first as its foreground notification while the Flutter activity remains attached. TicketNotification uses ordinary notifications on API 36 and requests promotion on API 37+ with BigTextStyle and six rows plus an overflow count. Samsung controls promotion and clipping. A successful method call does not prove promotion. The earlier prototype had the developer option for all apps enabled.

Dart schedules network updates. This service does not create a headless engine, keep a wake lock or guarantee delivery during sleep. Removing the task stops the service. OS time limits apply. Start tracking near game time. Editing a pinned ticket stops its activity. The public notification can show details on the lock screen. If Android stops the tracking service, the next failed update clears the pinned state and the user can start it again.

## iOS handoff

On macOS configure signing for Runner and a widget extension, add Live Activities support, implement the channel in the Flutter engine lifecycle and render the supplied data using SwiftUI and ActivityKit. Test permission denial, locked display and end. Keep ESPN and condition logic in Dart. Treat remote APNs updates as separate work if suspension prevents refresh. No server is configured.

- https://docs.flutter.dev/platform-integration/platform-channels
- https://developer.android.com/develop/ui/views/notifications/live-update
- https://developer.apple.com/documentation/activitykit
