# MentiMail

Modern, high-performance email client for macOS optimized for Apple Silicon (M1/M2/M3).

## Features

- 📧 **Exchange & Gmail Support**
  - Custom Exchange server configuration (server, domain, credentials)
  - Gmail OAuth integration
  
- 🏷️ **Smart Folders**
  - Custom filter rules
  - Automatic organization
  
- ✅ **Priority System**
  - AZONNALI (Immediate)
  - SÜRGŐS (Urgent)
  - FONTOS (Important)
  - TODO
  - INFO
  
- ⏰ **Snooze Feature**
  - Postpone emails for later review
  - Custom snooze times
  
- 🎯 **Zero Inbox Mode**
  - Archive processed emails
  - Clean, focused inbox view
  - Works with both Exchange and Gmail
  
- 🧠 **Priority Matrix**
  - Based on the Reddit productivity system
  - Automatic categorization suggestions

## Tech Stack

- **Language**: Swift 5.9+
- **UI Framework**: SwiftUI + AppKit
- **Architecture**: MVVM + Combine
- **Email Protocols**: 
  - EWS (Exchange Web Services)
  - Gmail API
- **Storage**: Core Data + Keychain
- **Minimum OS**: macOS 13.0 (Ventura)

## Build Requirements

- Xcode 15.0+
- macOS 13.0+
- Apple Silicon (M1/M2/M3) or Intel

## Installation

1. Clone the repository
2. Open `MentiMail.xcodeproj` in Xcode
3. Build and run (⌘+R)

## Architecture

```
MentiMail/
├── App/                    # App entry point
├── Models/                 # Data models
├── ViewModels/            # Business logic
├── Views/                 # SwiftUI views
├── Services/              # Email services (Exchange, Gmail)
├── Managers/              # Core managers (Storage, Keychain)
├── Utilities/             # Helper functions
└── Resources/             # Assets, localization
```

## License

MIT License
