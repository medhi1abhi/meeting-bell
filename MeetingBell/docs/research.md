# MeetingBell - Stage 1 Research: macOS Calendar API (EventKit)

## Overview
EventKit is Apple's native framework for accessing and manipulating Calendar and Reminders data on macOS and iOS. It supports fetching events, monitoring updates, and managing alarms.

## Key Capabilities for MeetingBell
- Access native Calendar events and their details
- Query events in real-time or with polling
- Receive notifications on event changes using EventKit change observer patterns
- Manage alarms/alerts attached to events

## Next Steps
- Implement EventKit integration in the app to monitor upcoming meetings in the next 24 hours
- Combine EventKit change observation with periodic refresh for reliability
- Use EventStore and related native frameworks as needed for access and UI components
- Ensure appropriate permissions prompt for user access
- Keep reminder notifications local to the app rather than modifying calendar events

This concludes Stage 1 research and prepares us for the project setup and initial integration.
