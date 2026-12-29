# FloorLens

[![checks](https://github.com/Aim67TQ7/floorlens/actions/workflows/ci.yml/badge.svg)](https://github.com/Aim67TQ7/floorlens/actions/workflows/ci.yml)

An iPhone app for 3S and 5S workplace audits on the shop floor. A reviewer photographs a workstation, marks each inspected unit as pass or miss directly on the photo, and gets a scored report with a recovery list and a trend across visits. It is written in SwiftUI with no third-party dependencies and no backend.

## What is worth reading

**The person grades, not the model.** Apple Vision reads visible text on the device, and an optional on-device model can answer a question about the photo, but neither can change a grade. Every score traces to a mark a reviewer placed. That is a deliberate choice for audit work, where an unexplained score is worse than no score.

**Nothing leaves the phone.** There is no grading service, API key, sign-in or account. Photos and records stay in local storage.

**Scoring is separate and tested.** The scoring rules in [`App/Inspection.swift`](App/Inspection.swift) are covered by [`Tests/Scoring.swift`](Tests/Scoring.swift). A criterion a reviewer cannot judge is recorded as "Unable to verify" with a reason, instead of being counted as a defect.

**The project file is generated.** [`project.py`](project.py) writes the Xcode project, so the build configuration is reviewable as code.

## Build

Open `FloorLens.xcodeproj` in Xcode, choose your own development team under Signing & Capabilities, and run.

## License

MIT. See [LICENSE](LICENSE).

---

# User guide

The app has no grading service, API key, sign-in, credits or companion computer. Apple Vision reads visible text on the device. With iOS 27 and an available Apple Intelligence model, an optional button offers a question about the current photo. Recognized text and model output never change a grade. The reviewer is responsible for deciding whether a unit meets the standard and for marking every applicable unit.

## First assessment

1. Name the workstation. For repeat visits choose the saved name. Use the same task list, reference layout, area boundaries, camera angles and lighting each time. Add one to four photos. Keep sensitive records and personal information outside the frame.
2. Pick one or more reviews. The first three checks are shared between 3S and 5S. Record the reference standard or revision in the comments when relevant.
3. Tap Grade workspace. Open each criterion. Select Pass or Miss, then tap the photo at the unit you inspected. Use the photo selector to cover other views. Count each unit only once per criterion. Use Undo or the trash button to correct a mark.
4. Describe each miss precisely. For example, “Blue bin in the lower right has no identifier.” Confirm the complete count. If the view or reference standard is insufficient, choose Unable to verify and give the reason. An unreadable photo alone cannot establish a defect.
5. Review the recovery list and save. Open the report and select a criterion to inspect its numbered photo marks. Correct the findings and repeat the assessment to document changes. Previously saved reports retain their scores.

## Calculation

Each visual criterion earns 100 × passing marks / all marks. A criterion with no confirmed observations earns no score. Mode results are the arithmetic mean of the assessed criteria. A miss costs 100 / units in that criterion / scored criteria in that mode, in percentage points. Scores and point impacts use unrounded calculations and display up to two decimals.

For example, five labeled locations out of eight earn 62.5% for Standardize. With three other perfect visual criteria and Sustain unavailable, 5S earns 90.625% before rounding. Labeling one more location adds 3.125 percentage points if the coverage stays the same. Label all three and recheck the same eight locations to recover the full 9.375 points.

Sustain uses the most recent complete 5S assessment on each of the last three distinct prior assessment days at this workstation. A complete day requires all four visual criteria. Each day passes when every visual score reaches at least 90%. Sustain earns 100 × qualifying days / 3. Until three complete days exist it is excluded. This is a pilot consistency measure and does not establish adherence on days with no audit.

Daily trends compare the same name, mode, engine, rubric version and assessed criteria. Reviewers should check comparable scope and counts before drawing conclusions. Prior 1.0 records remain readable and have separate trends. Grades are based on reviewer evidence. The app cannot establish that every relevant unit was photographed or that a note is accurate.

## Data and testing

Reports and photos use protected app storage. Device backups follow the user's system settings. There is no team syncing or remote storage service in this version. Removing the app can remove local history. If you previously used an OpenRouter credential, revoke that old key in your provider account.

Open FloorLens.xcodeproj in Xcode 27 and run the FloorLens scheme. Use Command-U for simulator checks. From the project directory, run the scoring checks with

    swiftc App/Review.swift App/Record.swift Tests/Scoring.swift -o /tmp/flrules && /tmp/flrules
