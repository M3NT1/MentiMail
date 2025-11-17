# MentiMail - Architektúra Áttekintés

## Alkalmazás Architektúra

```
┌─────────────────────────────────────────────────────────────┐
│                      MentiMailApp                           │
│                    (SwiftUI App Entry)                      │
└─────────────────────────────────────────────────────────────┘
                            │
                            ↓
┌─────────────────────────────────────────────────────────────┐
│                       AppState                              │
│         (Global State: Zero Inbox, Selection, etc.)        │
└─────────────────────────────────────────────────────────────┘
                            │
        ┌───────────────────┼───────────────────┐
        ↓                   ↓                   ↓
┌──────────────┐   ┌──────────────┐   ┌──────────────┐
│ ContentView  │   │ SettingsView │   │  Commands    │
│ (Main UI)    │   │ (Preferences)│   │  (Menu Bar)  │
└──────────────┘   └──────────────┘   └──────────────┘
        │
        ├─────────────────────────────────────────────┐
        │                                             │
        ↓                                             ↓
┌──────────────┐                            ┌──────────────┐
│ SidebarView  │                            │ EmailManager │
│  - Accounts  │◄───────────────────────────│   (Logic)    │
│  - Folders   │                            └──────────────┘
│  - Smart     │                                    │
│  - Priority  │                    ┌───────────────┼───────────────┐
└──────────────┘                    ↓               ↓               ↓
        │                   ┌──────────────┐ ┌──────────────┐ ┌──────────────┐
        ↓                   │   Exchange   │ │    Gmail     │ │   Storage    │
┌──────────────┐           │   Service    │ │   Service    │ │   Manager    │
│ EmailListView│           └──────────────┘ └──────────────┘ └──────────────┘
│  - Filtering │                    │               │               │
│  - Sorting   │                    └───────────────┼───────────────┘
│  - Search    │                                    ↓
└──────────────┘                            ┌──────────────┐
        │                                   │   Keychain   │
        ↓                                   │   Manager    │
┌──────────────┐                           └──────────────┘
│EmailDetailVw │
│  - Content   │
│  - Actions   │
│  - Attachmts │
└──────────────┘
```

## Data Flow

```
┌─────────────────────────────────────────────────────────────┐
│                      User Actions                           │
└─────────────────────────────────────────────────────────────┘
                            │
                            ↓
┌─────────────────────────────────────────────────────────────┐
│                     EmailManager                            │
│  @Published var accounts: [EmailAccount]                   │
│  @Published var emails: [EmailMessage]                     │
│  @Published var smartFolders: [SmartFolder]                │
└─────────────────────────────────────────────────────────────┘
                            │
        ┌───────────────────┼───────────────────┐
        ↓                   ↓                   ↓
┌──────────────┐   ┌──────────────┐   ┌──────────────┐
│ API Services │   │   Storage    │   │ Notification │
│  - Exchange  │   │  - Defaults  │   │   Manager    │
│  - Gmail     │   │  - Keychain  │   │              │
└──────────────┘   └──────────────┘   └──────────────┘
        │                   │                   │
        └───────────────────┼───────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│                     SwiftUI Views                           │
│              (Automatic UI Update via Combine)              │
└─────────────────────────────────────────────────────────────┘
```

## Models Hierarchy

```
EmailAccount
├── id: UUID
├── name: String
├── emailAddress: String
├── accountType: AccountType (Exchange/Gmail)
├── exchangeServer: String?
└── exchangeDomain: String?

EmailMessage
├── id: UUID
├── accountId: UUID
├── subject: String
├── sender: EmailAddress
├── recipients: [EmailAddress]
├── body: String
├── date: Date
├── isRead: Bool
├── priority: EmailPriority ────┐
├── folder: EmailFolder         │
├── snoozedUntil: Date?         │
└── attachments: [Attachment]   │
                                │
EmailPriority (Enum) ←──────────┘
├── AZONNALI (Urgent & Important)
├── SÜRGŐS (Urgent)
├── FONTOS (Important)
├── TODO
├── INFO
└── none

SmartFolder
├── id: UUID
├── name: String
├── rules: [FilterRule] ────────┐
├── iconName: String            │
└── color: String               │
                                │
FilterRule ←────────────────────┘
├── field: FilterField (from/to/subject/body)
├── condition: FilterCondition (contains/equals/etc)
└── value: String
```

## Priority Matrix System

```
                    FONTOS (Important)
                          ↑
          ┌───────────────┼───────────────┐
          │               │               │
          │  Q2: FONTOS   │  Q1: AZONNALI│
          │               │               │
   Nem    │  "Schedule"   │  "Do Now"    │  Sürgős
  sürgős  │               │               │  (Urgent)
          ├───────────────┼───────────────┤
          │               │               │
          │  Q4: INFO     │  Q3: SÜRGŐS  │
          │               │               │
          │  "Eliminate"  │  "Delegate"  │
          │               │               │
          └───────────────┼───────────────┘
                          ↓
                  Nem fontos (Not Important)

PriorityMatrix.suggestPriority()
├── Urgency Score (0-10)
│   ├── Keyword detection
│   ├── Email age
│   └── Flag status
│
└── Importance Score (0-10)
    ├── Keyword detection
    ├── Sender importance
    └── Direct recipient
```

## Service Integration Points

### Exchange Service
```
ExchangeService
├── authenticate(username, password)
│   └── Microsoft Graph API / EWS
├── fetchEmails(folder)
│   └── GET /me/mailFolders/{folder}/messages
├── sendEmail(message)
│   └── POST /me/sendMail
└── moveEmail(message, toFolder)
    └── PATCH /me/messages/{id}
```

### Gmail Service
```
GmailService
├── authenticate()
│   └── OAuth 2.0 Flow
│       ├── 1. Authorization URL
│       ├── 2. User consent
│       └── 3. Exchange code for token
├── fetchEmails(folder)
│   └── GET /gmail/v1/users/me/messages
└── sendEmail(message)
    └── POST /gmail/v1/users/me/messages/send
```

## Storage Strategy

```
┌─────────────────────────────────────────────────────────────┐
│                    UserDefaults                             │
│  - App preferences                                          │
│  - Account metadata (no passwords!)                         │
│  - Smart Folder definitions                                 │
│  - Email metadata (cache)                                   │
└─────────────────────────────────────────────────────────────┘
                            │
                            ↓
┌─────────────────────────────────────────────────────────────┐
│                    Keychain                                 │
│  - Account passwords                                        │
│  - OAuth tokens                                             │
│  - Sensitive credentials                                    │
└─────────────────────────────────────────────────────────────┘
                            │
                            ↓
┌─────────────────────────────────────────────────────────────┐
│          Future: Core Data (for large datasets)            │
│  - Full email bodies                                        │
│  - Attachments                                              │
│  - Advanced queries                                         │
└─────────────────────────────────────────────────────────────┘
```

## Zero Inbox Workflow

```
┌─────────────┐
│ New Email   │
│   Arrives   │
└──────┬──────┘
       │
       ↓
┌─────────────────────────────────────┐
│ Is it urgent AND important?         │
└──┬──────────────────────────────┬───┘
   │ Yes                          │ No
   ↓                              ↓
┌─────────────┐          ┌─────────────────┐
│  AZONNALI   │          │ Further triage  │
│  Priority   │          │  (see matrix)   │
└──────┬──────┘          └────────┬────────┘
       │                          │
       ↓                          ↓
┌─────────────────────────────────────┐
│ Can be done in < 2 minutes?        │
└──┬──────────────────────────────┬───┘
   │ Yes                          │ No
   ↓                              ↓
┌─────────────┐          ┌─────────────────┐
│  Do it now  │          │  Set Snooze or  │
│  & Archive  │          │  Keep in Inbox  │
└─────────────┘          └─────────────────┘
       │                          │
       └────────┬─────────────────┘
                ↓
      ┌─────────────────┐
      │  Zero Inbox!    │
      │  ✅ Clean       │
      └─────────────────┘
```

## Performance Optimizations for M1/M2/M3

1. **Native ARM64 Compilation**
   - Swift generates optimized ARM assembly
   - No Rosetta translation layer

2. **SwiftUI + Metal**
   - Hardware-accelerated rendering
   - Efficient GPU usage

3. **Combine Framework**
   - Efficient reactive programming
   - Minimal overhead for state updates

4. **Lazy Loading**
   - Load emails on-demand
   - Virtual scrolling for large lists

5. **Background Processing**
   - Async/await for network calls
   - Non-blocking UI operations

## Security Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Keychain Services                       │
│  - AES-256 encryption                                       │
│  - Secure Enclave (M1/M2/M3)                               │
└─────────────────────────────────────────────────────────────┘
                            │
                            ↓
┌─────────────────────────────────────────────────────────────┐
│                  OAuth 2.0 / Modern Auth                    │
│  - No password storage in app                               │
│  - Token-based authentication                               │
│  - Automatic token refresh                                  │
└─────────────────────────────────────────────────────────────┘
                            │
                            ↓
┌─────────────────────────────────────────────────────────────┐
│                     HTTPS/TLS                               │
│  - All API calls encrypted                                  │
│  - Certificate pinning (future)                             │
└─────────────────────────────────────────────────────────────┘
```

---

## Next Steps

1. Implement Exchange/Gmail OAuth flows
2. Add Core Data for scalability
3. Optimize for iPad (Universal app)
4. Add CloudKit sync
5. Implement ML-based priority suggestions
