# MeetingBell - Final Design Document

## Target Platform and App Type
- Native macOS desktop application
- Built with native macOS frameworks for a lightweight, native feel
- Primary UX is a menu bar app with a dedicated settings window

## Reminder Behavior
- Default reminder time settable by user; initial default 1 minute before meetings
- Reminder lead time configurable from 1 to 30 minutes
- Sound alert duration configurable from 1 to 60 seconds
- Users can enable or disable sound alerts
- Users can choose one custom audio file for reminder playback
- If a custom file is missing or unavailable, the app should fall back to a system sound

## User Interface
- Single, minimal settings screen
- Controls on the settings screen:
  - Numeric reminder time input with stepper controls
  - Toggle switch for enabling/disabling sound alerts
  - Numeric sound duration input with stepper controls
  - Segmented control to choose refresh cadence of 1 hour or 2 hours
  - File picker to select one custom reminder sound
  - Clear custom sound action
  - Test alert button to preview sound
  - Permission and monitoring status rows for Calendar and Notifications

## Notification and Event Monitoring
- Use EventKit to monitor calendar events and fetch upcoming meetings in the next 24 hours
- Use both EventKit change observation and periodic refresh to keep reminder data current
- Periodic refresh should be user-configurable between 1 hour and 2 hours
- Trigger local notifications for reminders without writing alarms back to calendar events
- Support in-app sound playback for reminders while the app is running

## App Architecture
- Run as a lightweight menu bar app
- Open settings in a dedicated settings scene
- Persist user settings locally using app storage or user defaults
- Support sandbox-safe access to one user-selected reminder sound file

## Future Considerations
- Multi-platform support for other operating systems
- Integration with to-do lists or agenda views
- Auto-start at login option
- Preferences pane for advanced settings

---

The above design is aligned with the current implemented direction and serves as the official design reference document for ongoing development.
