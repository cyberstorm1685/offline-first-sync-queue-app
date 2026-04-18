# Offline Sync App

A Flutter offline-first notes app that supports cached reads, offline writes, queued sync, retries, and duplicate-safe syncing using Hive as local persistence and a mock API as the remote backend.

## Overview

This project demonstrates a mini offline-first sync queue system where:
- Notes are loaded from local storage immediately.
- Users can add notes while offline.
- Likes are also queued while offline.
- Actions are persisted across app restarts.
- Pending actions are synced later when the app is able to reach the backend.
- Retry behavior is safe and idempotent, so the same action is not applied twice.

## Features

- Local-first UX with instant cached reads.
- Offline note creation.
- Offline like/unlike support.
- Persistent queue using Hive.
- Periodic background sync.
- Idempotency-safe create flow.
- Retry handling for transient failures.
- Debug logs for queue size, sync flow, and storage events.

## Tech Stack

- Flutter
- Hive / Hive Flutter
- BLoC
- Mock API service

## Architecture

The app follows a simple offline-first architecture:

1. UI reads cached data from Hive immediately.
2. User actions are saved locally first.
3. Each offline action is added to a durable queue.
4. A periodic sync service processes pending queue items.
5. On success, the queue item is removed.
6. On failure, the queue item stays in the queue for retry.

### Data flow

- UI -> BLoC -> Repository -> Hive + Queue
- SyncService -> Repository -> Hive Queue -> API -> Hive update

## Offline Strategy

The app prioritizes local data over network calls for a smooth user experience.

- Cached notes are shown instantly on launch.
- Remote refresh happens in the background.
- Offline writes are stored locally first.
- Queue state survives app restarts because it is stored in Hive.

This makes the app usable even when the network is unavailable.

## Sync Strategy

The sync service runs periodically and processes queue items one by one.

- Create actions are sent to the API.
- Like/unlike actions are also synced.
- Success removes the queue item.
- Failure leaves the item in the queue for later retry.

The app also prints logs for:
- queue size,
- sync start,
- sync success,
- sync failure,
- local storage updates.

## Conflict Strategy

This project uses a last-write-wins style approach for simplicity.

Why:
- The app is a small offline-first demo.
- Notes are mostly independent.
- The local copy is updated first, and the latest synced result is stored back.

For create actions, the local temporary ID is replaced by the server ID after successful sync to prevent duplicate logical notes.

## Retry Behavior

The app supports retrying failed operations using the persisted queue.

- A transient failure does not delete the queue item.
- The item is retried on the next sync cycle.
- Idempotency keys prevent duplicate processing.
- The same create action is not applied twice.

This is important for reliable sync in real-world offline-first apps.

## Verification Evidence

I verified the app with the following test cases.

### Test Case 1: Offline Add Note
Scenario:
- Airplane mode ON.
- Added two notes offline.
- Restarted the app.

Expected:
- Notes remain visible from Hive cache.
- Queue size becomes 2.
- Logs show items being added to queue.

Evidence:
- Screenshot: `test case 1`
- Logs screenshot: `test case1_logs.png`

### Test Case 2: Offline Like/Save
Scenario:
- Airplane mode ON.
- Liked an existing note offline.
- Restored network.
- Waited for periodic sync.

Expected:
- Like action is added to queue.
- Queue drains to 0 after sync.
- Like is synced successfully.

Evidence:
- Screenshot: `test case 2`
- Logs screenshot: `test case2_logs.png`

### Test Case 3: Retry Scenario
Scenario:
- Simulated temporary API failure.
- Added a note.
- Observed failed sync.
- Removed the failure.
- Waited for the next sync cycle.

Expected:
- First sync fails.
- Queue item remains pending.
- Retry later succeeds.
- Queue size returns to 0.
- No duplicate note is created.

Evidence:
- Before screenshot: `test case 3`
- Before logs: `test case3_before_logs.png`
- After logs: `test csae3_after_logs.png`

## Observed Logs

Examples of the key logs observed during testing:

- `SYNC: performSync start`
- `REPO: getPendingQueue`
- `HIVE: getQueue start | raw count=0`
- `HIVE: getQueue result count=0`
- `SYNC: queue count=0`
- `UI: building list count=3`

These logs confirm local persistence, queue processing, and successful sync behavior.

## Limitations

- Sync is periodic rather than fully event-driven.
- Conflict resolution is basic and uses last-write-wins.
- Retry handling is simple and currently designed for a single retry demonstration.
- The remote backend is mocked, so this is a feature simulation rather than a production backend integration.

## Next Steps

- Add exponential backoff for retries.
- Add a stronger conflict resolution policy.
- Add unit tests for queue deduplication and idempotency keys.
- Add connectivity detection for more intelligent sync triggers.
- Replace the mock API with a real backend such as Firebase.

## AI Prompt Log

### Prompt 1
- Prompt: Build an offline-first Flutter app with cached reads, offline writes, queue-based sync, and retry support.
- Key response summary: Suggested Hive for persistence, BLoC for state management, queue-based offline writes, and periodic sync.
- Decision: Accepted.
- Why: Matched assignment requirements and provided a workable offline-first structure.

### Prompt 2
- Prompt: Fix Hive map casting error and make parsing safe.
- Key response summary: Recommended converting dynamic maps to `Map<String, dynamic>` safely before parsing.
- Decision: Accepted.
- Why: This resolved the `_Map<dynamic, dynamic>` cast crash.

### Prompt 3
- Prompt: Fix duplicate note creation after sync.
- Key response summary: Recommended replacing the local note ID with the server ID and deleting the old record.
- Decision: Accepted.
- Why: This prevented duplicate logical notes after sync.

## Run Instructions

1. Install dependencies:
```bash
flutter pub get
```

2. Run the app:
```bash
flutter run
```

3. Optional clean build:
```bash
flutter clean
flutter pub get
flutter run
```

## Submission Notes

This repo includes:
- Source code.
- Verification screenshots.
- Log evidence.
- AI Prompt Log.
- README with architecture, tradeoffs, limitations, and next steps.