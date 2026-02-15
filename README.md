# Lessons PoC — Offline-First Architecture with Sync & Conflict Resolution

A **technical Proof of Concept (Sprint Zero)** demonstrating an offline-first Flutter architecture with clean architecture, synchronization engine, change log system, and conflict resolution.

---

## Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Folder Structure](#folder-structure)
3. [Data Flow](#data-flow)
4. [Sync Flow](#sync-flow)
5. [Conflict Resolution Strategy](#conflict-resolution-strategy)
6. [Technical Assumptions](#technical-assumptions)
7. [How to Run](#how-to-run)
8. [How to Test the PoC Scenario](#how-to-test-the-poc-scenario)

---

## Architecture Overview

The project follows **strict Clean Architecture** with three layers:

```
┌─────────────────────────────────────────────────┐
│              PRESENTATION LAYER                 │
│   ┌─────────┐    ┌───────────┐   ┌──────────┐  │
│   │   UI    │───▶│   BLoC    │──▶│ UseCases │  │
│   │ (Pages) │◀───│  (State)  │◀──│ (Domain) │  │
│   └─────────┘    └───────────┘   └──────────┘  │
├─────────────────────────────────────────────────┤
│                DOMAIN LAYER                     │
│   ┌──────────┐  ┌──────────┐  ┌─────────────┐  │
│   │ Entities │  │ UseCases │  │ Repository  │  │
│   │(Lesson,  │  │(GetAll,  │  │ Interfaces  │  │
│   │ ChangeLog)│  │ Add, …) │  │ (abstract)  │  │
│   └──────────┘  └──────────┘  └─────────────┘  │
├─────────────────────────────────────────────────┤
│                 DATA LAYER                      │
│   ┌───────────┐  ┌─────────┐  ┌────────────┐   │
│   │  Local DS │  │ Remote  │  │   Sync     │   │
│   │  (Hive)   │  │ DS(Fake)│  │   Engine   │   │
│   └───────────┘  └─────────┘  └────────────┘   │
│   ┌────────────────────────────────────────┐    │
│   │     Repository Implementations         │    │
│   └────────────────────────────────────────┘    │
└─────────────────────────────────────────────────┘
```

### Layer Rules

| Rule | Enforced? |
|------|-----------|
| Presentation never imports Data layer directly | ✅ |
| Domain layer is pure Dart (no Flutter imports) | ✅ |
| All UI actions go through UseCases | ✅ |
| No sync logic in Presentation | ✅ |
| Repository interfaces defined in Domain | ✅ |
| Implementations are in Data layer only | ✅ |
| Dependency Injection via GetIt | ✅ |

---

## Folder Structure

```
lib/
├── core/
│   ├── di/
│   │   └── injection_container.dart    # GetIt DI setup
│   ├── enums/
│   │   ├── change_operation.dart       # create, update, delete
│   │   └── sync_status.dart            # pending, syncing, synced, failed
│   ├── error/
│   │   └── failures.dart               # Failure types (Cache, Server, Sync)
│   └── usecases/
│       └── usecase.dart                # Base UseCase<T, Params> interface
│
├── features/
│   └── lessons/
│       ├── domain/
│       │   ├── entities/
│       │   │   ├── lesson.dart              # Lesson entity (pure Dart)
│       │   │   └── change_log_entry.dart    # ChangeLogEntry entity
│       │   ├── repositories/
│       │   │   ├── lesson_repository.dart        # Abstract LessonRepository
│       │   │   └── change_log_repository.dart    # Abstract ChangeLogRepository
│       │   └── usecases/
│       │       ├── get_lessons.dart
│       │       ├── add_lesson.dart
│       │       ├── update_lesson.dart
│       │       ├── delete_lesson.dart
│       │       ├── sync_lessons.dart
│       │       └── get_change_log.dart
│       │
│       ├── data/
│       │   ├── models/
│       │   │   ├── lesson_model.dart             # Hive model + JSON mapping
│       │   │   ├── lesson_model.g.dart           # Hive TypeAdapter
│       │   │   ├── change_log_entry_model.dart   # Hive model
│       │   │   └── change_log_entry_model.g.dart # Hive TypeAdapter
│       │   ├── datasources/
│       │   │   ├── local_data_source.dart         # Abstract local DS interfaces
│       │   │   ├── hive_local_data_source.dart    # Hive implementations
│       │   │   ├── remote_data_source.dart        # Abstract remote DS interface
│       │   │   └── fake_remote_data_source.dart   # Fake server (in-memory)
│       │   ├── repositories/
│       │   │   ├── lesson_repository_impl.dart     # Offline-first repo
│       │   │   └── change_log_repository_impl.dart # Change log repo
│       │   └── sync/
│       │       └── sync_engine.dart               # Core sync engine
│       │
│       └── presentation/
│           ├── bloc/
│           │   ├── lesson_bloc.dart    # BLoC (delegates to UseCases)
│           │   ├── lesson_event.dart   # Events (Load, Add, Update, Delete, Sync)
│           │   └── lesson_state.dart   # States (Initial, Loading, Loaded, Error, Syncing)
│           └── pages/
│               ├── lesson_list_page.dart      # Screen 1: List + sync button
│               ├── add_edit_lesson_page.dart   # Screen 2: Add / Edit form
│               └── change_log_page.dart        # Debug view: Change Log
│
└── main.dart   # Entry point
```

---

## Data Flow

### Create a Lesson (Offline)

```
UI ─▶ AddLessonEvent
      ─▶ LessonBloc._onAddLesson()
         ─▶ AddLesson UseCase
            ─▶ LessonRepository.addLesson()
               ─▶ LessonRepositoryImpl:
                  1. Generate UUID localId
                  2. Set syncStatus = pending
                  3. Save to Hive (local)
                  4. Create ChangeLogEntry (operation=create)
                  5. Save log entry to Hive
               ◀── Return Lesson entity
            ◀── Right(Lesson)
         ◀── Reload lessons
      ◀── Emit LessonLoaded(lessons)
UI ◀── Rebuild with updated list
```

### Update / Delete follow the same pattern:
- **Update**: Bumps `revision`, sets `syncStatus = pending`, logs `ChangeOperation.update`
- **Delete**: Sets `deletedAt` timestamp (soft delete), logs `ChangeOperation.delete`

---

## Sync Flow

### Manual Sync Trigger

```
UI ─▶ SyncLessonsEvent
      ─▶ LessonBloc._onSyncLessons()
         ─▶ SyncLessons UseCase
            ─▶ LessonRepository.syncLessons()
               ─▶ SyncEngine.synchronize()
                  │
                  ├── 1. Fetch unsynced ChangeLogEntries (ordered by timestamp)
                  │
                  ├── 2. For each entry:
                  │   ├── CREATE/UPDATE:
                  │   │   ├── Set local syncStatus = syncing
                  │   │   ├── Push to FakeRemoteDataSource
                  │   │   ├── If conflict detected → resolve (last-write-wins)
                  │   │   ├── Update local with remoteId + syncStatus = synced
                  │   │   └── Mark ChangeLogEntry as synced
                  │   │
                  │   └── DELETE:
                  │       ├── Push delete to remote
                  │       ├── Hard-delete from local storage
                  │       └── Mark ChangeLogEntry as synced
                  │
                  └── 3. Retry any failed entries once
               ◀── SyncReport(success, failed, conflicts)
            ◀── Right(successCount)
         ◀── Reload lessons + change log
      ◀── Emit LessonLoaded(lessons, changeLog, syncMessage)
UI ◀── Show SnackBar with sync result
```

---

## Conflict Resolution Strategy

### Strategy: **Field-Level Merge** with **Last-Write-Wins (LWW) Fallback**

When the Sync Engine pushes an update and the server detects a conflict (another client edited the same lesson), the engine performs a **field-level three-way merge** using the original server state as the common ancestor:

#### Field-Level Merge Rules

For each field (`title`, `content`), the engine compares three versions:

| Local Changed? | Server Changed? | Result |
|:-:|:-:|---|
| Yes | No | **Keep local** — only the local client modified this field |
| No | Yes | **Keep server** — only the server/other client modified this field |
| Yes | Yes | **LWW** — both changed the same field; `updatedAt` decides the winner |
| No | No | **Keep as-is** — no change from either side |

#### Merge Example

| Version | Title | Content |
|---------|-------|---------|
| Original Server (baseline) | `"Math 101"` | `"Algebra basics"` |
| Local Edit | `"Math 101 – Updated"` | `"Algebra basics"` |
| Server (other client) Edit | `"Math 101"` | `"Algebra basics [server-updated]"` |
| **Merged Result** | `"Math 101 – Updated"` | `"Algebra basics [server-updated]"` |

The local title change is preserved, and the server content change is also preserved — no data is lost.

#### When is LWW Used?

LWW is used as a **fallback** in two cases:

1. When the original server baseline is not available (no common ancestor).
2. When both sides modified the **same** field — `updatedAt` timestamp decides the winner.

| Condition | Winner |
|-----------|--------|
| `local.updatedAt >= server.updatedAt` | **Local** |
| `local.updatedAt < server.updatedAt` | **Server** |

#### Change Log: Merge Entries

When a merge occurs, a dedicated `merge` entry is recorded in the Change Log with:
- Operation type: **merge** (purple icon in UI)
- Payload: the final merged lesson JSON
- Automatically marked as synced

### Fake Server Conflict Simulation

The `FakeLessonRemoteDataSource` simulates field-level conflicts by:
1. ~15% chance of conflict on updates
2. When triggered, the server modifies the lesson's **content** (appends `[server-updated]`) while leaving the **title** unchanged
3. The server returns both the modified lesson (`serverLesson`) and the original pre-conflict lesson (`originalServerLesson`) as the merge baseline
4. The sync engine then applies field-level merge using the three versions

---

## Technical Assumptions

1. **Single entity type (Lesson)** — sufficient to prove the architecture pattern; additional entities follow the same structure.

2. **Hive for local storage** — chosen for simplicity and no native dependencies. Can be swapped for Drift/SQLite by implementing the `LessonLocalDataSource` interface.

3. **Fake Remote Data Source** — an in-memory map simulating a REST API. Implements the `LessonRemoteDataSource` interface, which can be replaced with a real HTTP client (e.g., Dio) without changing any other layer.

4. **Manual sync only** — the user presses the sync button. Automatic periodic sync can be added later without architectural changes.

5. **Soft delete** — deleted lessons are marked with a `deletedAt` timestamp. They are hard-deleted from local storage only after successful remote sync.

6. **No authentication** — out of scope for this PoC.

7. **Change Log as source of truth for sync** — the sync engine replays unsynced change log entries. This ensures no operation is lost even if the app crashes.

8. **Revision field** — monotonically increasing integer per entity, used alongside `updatedAt` for conflict detection.

---

## How to Run

```bash
# Install dependencies
flutter pub get

# Run the app
flutter run

# Run analysis
flutter analyze

# Run tests
flutter test
```

---

## How to Test the PoC Scenario

1. **Add a lesson offline** — Tap the `+` button, fill in title and content, save. The lesson appears with a "Pending" sync badge.

2. **Edit a lesson offline** — Tap a lesson in the list, modify the title or content, save. The badge shows "Pending".

3. **Delete a lesson offline** — Long-press a lesson, confirm deletion. The lesson disappears from the list (soft-deleted in storage).

4. **View the Change Log** — Tap the 🕒 (history) icon in the app bar. All create/update/delete operations are listed with their sync status.

5. **Run sync manually** — Tap the 🔄 (sync) icon in the app bar. A progress indicator appears. After completion, a SnackBar shows the result (e.g., "Synced 3 item(s) successfully").

6. **Observe conflict resolution (field-level merge)** — After sync, some lessons may have been modified by the fake server (~15% chance on updates). The server changes the **content** while your local change affects the **title**. The sync engine merges both changes automatically. Check the Change Log (🕒 icon) for purple "MERGE" entries showing the merged result in the payload.

7. **Observe failure handling** — The fake server has a ~10% failure rate. Failed items show a "Failed" badge and can be retried on the next sync.

---

## Dependencies

| Package | Purpose |
|---------|---------|
| `flutter_bloc` | State management (BLoC pattern) |
| `equatable` | Value equality for entities and states |
| `hive` / `hive_flutter` | Local key-value database |
| `get_it` | Dependency injection (service locator) |
| `dartz` | Functional types (`Either<Failure, T>`) |
| `uuid` | UUID generation for local IDs and change log entries |

---

## Future Improvements (Out of Scope)

- Replace `FakeLessonRemoteDataSource` with a real REST API client
- Add automatic periodic sync
- Add connectivity detection (online/offline toggle)
- Extend field-level merge to more entity fields and nested objects
- Add unit and integration tests
- Add pagination for large datasets
- Support multiple entity types
