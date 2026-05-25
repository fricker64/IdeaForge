# IdeaForge TODO

## Idea View / Workflow Settings

- [ ] Add a settings wheel (gear icon) inside the Idea view
- [ ] Leverage the Idea OOP structure so workflows can be actively edited and created within the Idea itself
- [ ] Once a workflow is created, it persists and is easily configurable from the Idea view
- [ ] Replace the current sectioned/clunky layout with a calendar-style schedule view
- [ ] Support "time-oriented" vs "task-oriented" viewing modes
- [ ] Daily breakdown — show what today looks like for the plan, with ability to dive deeper
- [x] Apple Calendar integration — export plan schedule to Apple Calendar via EventKit
    - [ ] Format calendar event such that it's one event across many days, rather than many instances of the same event (which is currently the case)
    - [ ] Allow me to remove all instances of the event from my calendar within the app

### Future Sections

- [ ] **Idea Engineer** section
- [ ] **Idea View** section
- [ ] **Settings** section

---

## Theming

- [x] Add theme/accent switching to app settings
- [x] Create 6 accent themes: Jade Garden, Mario 64, Ocean, Sunset, Midnight, Pastel Pink

---

## Skill Profiles & Plan Personalisation

- [ ] Skill evaluation tool — assess what skills the user already has so plans can lean on existing strengths
- [ ] Support multiple profiles (e.g. different skill sets for different domains)
- [ ] Plans should adapt to the user's known skills but also surface opportunities to learn a new skill when it's a reasonable or better path
- [ ] Integrate skill profiles into plan generation/refinement so the AI factors them in

---

## Live QA Feedback Loop

- [ ] In-app feedback mode — partition the app into sections so I can give targeted feedback per area
- [ ] Feedback goes to a server that collects notes until I hit "Complete"
- [ ] On complete, a pipeline processes the feedback into actionable prompts/edits scoped to the relevant app partitions
- [ ] Claude stays aware of incoming feedback and can act on it autonomously
- [ ] Live progress view in the app — see where Claude is at with developing features in real time
- [ ] Notification when Claude finishes so I can deploy the new version to my phone via `xcodebuild` / Xcode CLI

---

## Habit Tracker (Separate Project)

- [ ] Design a standalone habit tracker app
- [ ] IdeaForge should be able to create habits that feed into the habit tracker
- [ ] _Note: scaffold this as a separate project (get Claude to help spin it up)_

---

## Widget

- [ ] Build an iOS home screen / lock screen widget for IdeaForge

---

## Android Port

- [ ] Port IdeaForge to Android

---

## Legacy Features

- [ ] **Default Prompt Template** — no longer fits the current flow (Idea -> Pipeline directly), but may still have value
  - [ ] Move to a "Legacy Features" section in the app
  - [ ] Keep accessible but out of the main workflow path
