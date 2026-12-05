# App

> Frontend applications (mobile & web) for Fullsterkur.ai.

<br />
<details>
  <summary>Table of Contents</summary>
  <ol>
    <li><a href="#tech-stack">Tech Stack</a></li>
    <li><a href="#getting-started">Getting Started</a>
      <ul>
        <li><a href="#prerequisites">Prerequisites</a></li>
        <li><a href="#installation">Installation</a></li>
        <li><a href="#running-the-app">Running the App</a></li>
      </ul>
    </li>
    <li><a href="#project-structure">Project Structure</a></li>
  </ol>
</details>

---

## Tech Stack

| <img src="https://raw.githubusercontent.com/github/explore/main/topics/flutter/flutter.png" width="60" /> | <img src="https://raw.githubusercontent.com/github/explore/main/topics/dart/dart.png" width="60" /> |
|:---:|:---:|
| **Flutter**<br>Cross-platform UI toolkit. Lets us ship the app to both Android and iOS from a single codebase. | **Dart**<br>Language Flutter is built on. Strong typing and fast hot-reload speed up development. |

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- [Dart SDK](https://dart.dev/get-dart) (bundled with Flutter)
- Android Studio or Xcode, for running on an emulator/simulator or physical device

### Installation

1. Clone the repo
   ```
   git clone https://github.com/fullsterkur-ai/mobile.git
   cd mobile
   ```
2. Install dependencies
   ```
   flutter pub get
   ```
3. Prepare environment
   ```
   dart .githooks/setup.dart
   ```

### Running the App

```
flutter run --dart-define-from-file config.json
```

To run on a specific device:

```
flutter devices
flutter run -d [device_id] --dart-define-from-file config.json
```

---

## See Also

- [Main repository README](https://github.com/fullsterkur-ai/J26-SE-342): project overview, architecture, components, and team
- [DEVELOPMENT.md](https://github.com/fullsterkur-ai/J26-SE-342/blob/main/DEVELOPMENT.md): coding conventions and branching/merging strategy

<p align="right">(<a href="#mobile">back to top</a>)</p>


## Contribution workflow

Follow [Best Practices for Git Branching](https://medium.com/@sambhav18/best-practices-for-git-branching-0af90c1faf37).
Use short-lived `feature/<purpose>` or `bugfix/<purpose>` branches from the team's integration branch. Reserve `hotfix/<purpose>` for production emergencies and `release/<version>` for release preparation.

Keep commits focused and use descriptive `feat:`, `fix:`, or `chore:` messages. Open a pull request describing the problem, resulting behavior, and validation. Merge after review and passing CI, then remove the merged branch. Keep existing user records and source datasets intact unless a migration is explicitly part of the change.
