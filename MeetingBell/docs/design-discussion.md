# MeetingBell - Design Discussions

## macOS Native Calendar Access
- Research available APIs/frameworks for accessing the native Calendar app events on macOS.
- Determine best way to monitor upcoming meetings in near real-time.
- Current direction: EventKit change observation plus periodic refresh for resilience.

## Notification and Sound Alert
- Plan how to implement sound alert lasting 1 to 60 seconds.
- Define how users can customize reminder time in the UI.
- Support one user-selected custom sound file with system sound fallback.

## App Architecture
- Menu bar app chosen as the primary experience for timely reminders.
- Settings open in a dedicated window instead of a full main app interface.
- Use efficient periodic refresh in addition to event-driven calendar updates.

## Future Considerations
- Multi-platform support strategy for other OS.
- Potential integration with to-do lists in future versions.

## UI Flow for Settings Screen
- Single settings screen with minimal controls:
  - Control to set default reminder time before meetings using numeric input plus stepper
  - Toggle to enable/disable sound alerts
  - Control to customize sound alert duration (1-60 seconds)
  - Control to choose periodic refresh cadence (1 hour or 2 hours)
  - Control to select and clear one custom sound file
  - Test alert button to preview the sound
  - Permission and monitoring status display

## Notes
- Additional features like app auto-start at login and preferences pane for future extensions are deferred for now.
- The app should not add alarms back into calendar events; reminders are handled locally.
