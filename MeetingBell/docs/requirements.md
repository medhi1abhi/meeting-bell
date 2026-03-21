# MeetingBell - Requirements

## Target Platform
- Native Calendar app on macOS

## App Type
- Native macOS desktop application
- Primary experience should run from the macOS menu bar
- Settings should open in a dedicated settings window

## Reminder Behavior
- Default reminder time: 1 minute before meeting
- Customizable reminder time by user from 1 to 30 minutes
- Reminder time should use whole-minute input
- Sound alerts can be enabled or disabled by user
- Sound alert duration should be configurable from 1 second to 60 seconds
- Users should be able to choose one custom sound file for reminder playback
- System sound should be used as fallback if no custom sound is configured

## Integration
- Initially no to-do list integration (consider later)

## User Interface
- Minimal settings UI focused on reminders before meetings
- Settings should expose:
  - Reminder time input with numeric entry and step control
  - Sound enable toggle
  - Sound duration input
  - Refresh cadence selector
  - Custom sound file picker
  - Test alert action
  - Calendar and notification permission status

## Other
- No agenda or meeting summary view required
- No to-do view required
- No auto-start at login requirement for current version
- Calendar data should be fetched for the next 24 hours
- Calendar monitoring should refresh on both EventKit changes and periodic background refresh
