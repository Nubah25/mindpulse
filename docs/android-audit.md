# Android app audit (builds 44 and 45, December 2026)

How it was checked: the released build 44 and release builds of the fixes, on an Android 10 emulator (393×852 dp), against the live server with the demo accounts; plus reading all of `apps/mobile/lib`. File and line numbers are those of build 44 (`ef806af`). Files are under `apps/mobile/` unless another folder is named.

"Phone" under Tested means a release build on the emulator. "Test" means an automated test. No real phone was available.

| # | Screen | Problem | Steps to repeat | Cause (file:line) | Severity | Fix | Tested |
|---|---|---|---|---|---|---|---|
| 1 | Safe Box | Saved items are gone after the app is closed ("Nothing here yet") | Save a note, close the app, open it | The sign-in token (`lib/core/session.dart:21`) and the Safe Box key (`lib/features/safebox/safebox_store.dart:46`) used the same key store with different options. Every start moved the key away, `_secret()` (`:62`) made a new one, and `list()` (`:120`) hid the items it could no longer open | Critical | One shared key store; the key is made once per account; old keys are rescued; items that can't be opened are shown as such | Phone: force-close, restart, offline, update from build 44. Test: `safebox_test.dart` |
| 2 | Safe Box | Items of one account were visible to another on the same phone | Save, sign out, sign in as someone else | One folder and one key for the whole phone (`safebox_store.dart`) | High | A folder and key per account | Phone, Test |
| 3 | Safe Box | No progress, error or retry when saving; no way to open or edit an item | Save with the phone's storage full | `safebox_screen.dart`, `_AddSheet` | High | Validation, progress, "Try again", viewer, edit, "Discard?" | Phone (storage full), Test |
| 4 | Safe Box | An unencrypted full-size copy of a chosen photo stays in the app's cache | Add a photo, look in `cache/` | The photo picker makes two copies; only the smaller one was handled (`safebox_add.dart`, `_pickPhoto`) | High | Both copies are removed, also those left earlier | Test, Phone |
| 5 | Whole app | Opening the app without a connection shows the sign-in screen | Airplane mode, open the app | `lib/core/session.dart`, `SessionNotifier.build` returned nobody when the server didn't answer | High | Opens with the profile kept encrypted on the phone | Phone, Test |
| 6 | Whole app | Private files could be copied by a phone-to-phone transfer (Android 12+) | Read the manifest | `AndroidManifest.xml`: no data extraction rules | Medium | `data_extraction_rules.xml` leaves everything out | Build |
| 7 | Companion | Leaving while a reply arrives: error, and a support event in that reply may not be noticed on Home | Send a message, change tab at once | `lib/features/chat/chat_screen.dart`, `_send`: `setState` after the screen is gone | High | The reply is followed to its end; Home looks again for support events and opens Emergency Support as designed | Test |
| 8 | Companion | "New conversation" does nothing without a connection; loading errors have no retry | Airplane mode, tap New conversation | `chat_screen.dart`, `_newConversation`, `_loadLatest` | Medium | Message and Try again | Phone, Test |
| 9 | Medicines | Reminders with the medicine's name keep arriving after signing out | Add a medicine, sign out, wait | `lib/features/journal/voice_pending.dart:42`, `confirmSignOut` never cleared them | High | Signing out removes them; they return at sign-in | Phone, Test |
| 10 | Medicines | Taken / Skipped tapped in a reminder without a connection is lost | Airplane mode, tap Taken, reconnect | `lib/features/medicine/medicine_screen.dart:41` had no error handling | High | Kept on the phone for that day and account, sent when online (`dose_answers.dart`) | Phone, Test |
| 11 | Sign-up | Prescription files chosen at sign-up are never uploaded, and nothing says so | Sign up with a file | `lib/features/auth/signup_screen.dart:99`: the screen is replaced, then `ref.read` fails | High | What is needed is read first; a failed file is mentioned | Test |
| 12 | Weekly Progress | Answers saved offline could be sent under another account on the same phone | Answer offline, sign out, sign in as someone else, open Weekly Progress | `lib/features/weekly_progress/wp_api.dart:162`, one key for the whole phone | High | Kept per account | Test |
| 13 | Weekly Progress | Answers saved offline were only sent when the Weekly Progress page was opened, so support could come late | Answer offline, reconnect, stay on Home | `wp_progress.dart:28` | High | Sent as soon as there is a connection | Test |
| 14 | Games | Offline sessions, progress and MoodCanvas pictures were shared by all accounts on the phone | Play offline, sign in as someone else | `lib/features/games/games_api.dart:30`, `artworks.dart:28` | High | Kept per account; existing ones go to the first account seen, nothing is deleted | Test |
| 15 | Journal (voice) | Saving a voice note when the phone is full stays on "Saving…" for ever | Fill the storage, save | `lib/features/journal/voice_recorder.dart`, `_doSave`: no error handling around the file writes | High | Says so and keeps the recording to save again | Test |
| 16 | Journal | A long written entry can't be read in full | Write more than two lines, look under Past entries | `lib/features/journal/journal_screen.dart`, `_textCard`: two lines and no way to open it | Medium | Tap opens the whole entry | Test |
| 17 | Journal | Deleting an entry without a connection does nothing and says nothing | Airplane mode, delete | `journal_screen.dart`, `_delete`; `voice_entry.dart`, `_delete` | Medium | Message and Try again | Test |
| 18 | Music | "Copied" / "removed" / "already in the playlist" shown although the server refused or there was no connection | Airplane mode, copy a starter playlist | `lib/features/music/music_screen.dart`, `catchError((_) …)` in seven places | Medium | Success only after it succeeded, otherwise a message | Analysis only |
| 19 | Medicines, Progress, Monthly, Weekly, Journal, Games, screening | "Something went wrong" without a reason or a retry when offline | Airplane mode, open the screen | `friendlyError` (`lib/core/session.dart`) never recognised "offline"; error states had no button | Medium | "You're offline…" in English or Bangla, with Try again | Phone, Test |
| 20 | Emergency Support | "I've seen this" without a connection: the button just stops, no message | Airplane mode after opening it | `lib/features/support/emergency_screen.dart:53`, no `catch` | Medium | A message; the screen stays and Home keeps offering support | Analysis only |
| 21 | Emergency Support, helplines, Companion | If the phone app can't be opened, a Call button does nothing | Device without a phone app | `_call` in three files ignored the result | Medium | One shared `dial()`; shows the number to call | Phone (dialer opens) |
| 22 | Sheets on the tabs | "Get support now" covers Cancel in the Safe Box sheet (and the last row of other sheets) | Safe Box, Add something comforting | Sheets opened inside the tab area, under the floating button | Medium | Sheets open above it | Phone |
| 23 | Tabs and Home tiles | Back from Journal, Games, Music or a tab closes the app | Home, Journal, Back | `lib/features/home/home_shell.dart`: no back handling | Medium | Back goes Home first | Phone, Test |
| 24 | Safe Box | Microphone refused: the message talks about "the browser permission" | Deny the microphone, Record | `safebox_add.dart`: the web's text | Low | The phone's text | Phone |
| 25 | Sign-up, sign-in, screening | Form errors and two button labels only in English | Bangla, leave fields empty | Written in the code: `signup_screen.dart`, `auth_screen.dart`, `onboarding_screen.dart` | Low | In the shared texts, both languages | Phone |
| 26 | Settings | Forgetting Companion memory, or changing language offline: errors hidden; "nothing remembered" shown although it couldn't load | Airplane mode, Settings | `lib/features/settings/settings_screen.dart:24` | Low | Messages and Try again | Analysis only |
| 27 | Weekly Progress | The first-time reminder sheet closes as if saved when the server refused or there was no connection; closing it by hand while saving also closes the page below | Open Home as an existing user, go offline, tap Save in the sheet | `lib/features/weekly_progress/wp_widgets.dart:133`, `_close`: empty `catch`, then `pop` | Medium | Stays open with the reason; Save works again | Phone, Test |
| 28 | Whole app | Signed in, but the sign-in screen shows when the phone is slow (first start after a restart or an update) | Update the app on a slow phone, open it at once | `lib/core/session.dart:40`: the key store got 5 seconds, then the person counted as signed out | High | It may take 20 seconds (the app shows that it is opening); one that never answers still leads to sign-in | Test |
| 29 | Medicines | (Found when retesting row 10.) An answer kept offline is sent only when the medicine list reloads or the app restarts, not when the connection comes back | Airplane mode, tap Taken in a reminder, reconnect, keep the app open | `lib/features/medicine/medicine_screen.dart:49`: sending was part of loading the reminders | Medium | Sent every 15 seconds while waiting and when the app comes back (`dose_answers.dart`, `doseAnswersLoopProvider`) | Phone, Test |
| 30 | Sheets | The last button of a sheet (Save, Cancel) sits under Android's navigation bar, partly out of reach | Medicines, Edit; or Safe Box, Add (3-button navigation) | The app draws behind the bar and `useSafeArea` leaves the bottom of a sheet to the sheet; made worse for the sheets moved above the tabs in row 22 | Medium | Each sheet leaves the bar's height free (`sheetBottomInset`, `lib/core/widgets.dart`) | Phone, Test |
| 31 | Sign-in, sign-up | A field's error stays under it after it has been corrected | Submit empty, then fill in the email | `auth_screen.dart`, `signup_screen.dart`: the form was only checked on submit | Low | Checked again as you type after the first try | Phone |
| 32 | Settings | After "Delete my data", the account's MoodCanvas pictures, saved games and Weekly Progress answers stay on the phone | Delete the account, look in the app's files | `lib/features/settings/settings_screen.dart`, `_delete`: only the Safe Box and medicine answers were cleared | Medium | Everything kept on the phone for that account is removed (`forget_account.dart`) | Test |
| 33 | Settings (Bangla) | The weekly reminder day still shows "Sunday" after switching to Bangla | Settings, switch the language, look at Weekly reminder | `lib/features/weekly_progress/wp_widgets.dart`, `ReminderPicker`: the menu kept the text it was built with | Low | The menu is rebuilt when the language changes | Test |

## Looked at and not a bug

- **Blank white app after changing the screen size on the emulator.** Right after `adb shell wm size 720x1280` the app drew nothing, while Android's own Settings drew normally. The log shows Flutter's Impeller renderer failing to link shaders on the emulator's software GPU (`Could not link shader program`); the same errors appear at the normal size, where everything draws. A cold restart at the small size drew normally. It looks like an emulator effect, but it should be checked once on a real phone.
- **"The weekly reminder was not saved (400)" in the log.** The generated API client reports a lost connection as code 400 with the network error inside (`packages/api-contract/dart/lib/api_client.dart:109`). `isOffline` sees through it, so the person gets the offline message. It came from the offline check of row 27.
- **Games: no "Get Support" in the top bar.** The brief asks for it, but it never existed there. The floating button was removed on request earlier (commit `4f9aaa1`). Not added, because it is a safety decision for the team.
- **Taken / Skipped tapped while the app is closed** is recorded (checked on the phone; the notification plugin hands the tap over at start).
- **Emergency Support after a weekly answer.** The safety question ends on the Thank You card, which offers support; Emergency Support opens when the person taps it. This is the recorded decision in the code, so it was left as it is, although the brief describes it as opening by itself.

## Release build 45d (`53f81d5`), final checks

- 15-minute walk on the Android 10 emulator as Ayesha: four rounds through Journal, Music, Safe Box, Medicines, Progress, Monthly check, the games list and all five tabs. 916 seconds, no crash, no ANR, no error from the app in the log.
- Companion Safe Box suggestion: "I feel hopeless today" shows "Something from your Safe Box | Beach day", and tapping it opens the photo. A sad message without risk words gets no card, as the server decides.
- Emergency Support from the Home banner shows a Safe Box item; "I've seen this" clears the waiting event on the server.
- Settings in Bangla: the weekly reminder day shows রবিবার (row 33).
- Updating from 45c to 45d kept the person signed in.
- 360×640 with 130% text: Home, Weekly Progress, Companion, Safe Box and Settings fit. Long texts wrap, and nothing is cut off except where the floating "Get support now" button covers content until you scroll.
- Automated: 330 tests pass, 3 skipped (they need a local server; skipped before this work too). `flutter analyze`: no errors or warnings.

## Suggestions (not built)

- Settings has no editing of the profile, emergency contacts or consent.
- Emergency Support without a connection shows 999 only; it could also show the helplines last seen, as the Companion's sheet does.
- Music has no "Add to Safe Box" for a playlist.
- "Stop taking this" removes a medicine without asking first.
- A reminder answered after midnight counts for the new day's dose, not the evening's.
- The server's own error messages are in English only.
- Text being written in the Journal is lost when leaving the page.
- The web portal has no "available on your phone" list of Safe Box titles. `apps/web/src/pages/patient/SafeBox.tsx` loads the titles but only uses them when removing an item. The app does send them.
- Home cards load one after another and push the tiles down; a tap at that moment can land on the wrong tile.
- "1 days" in some counters (no singular form).
- TalkBack can still reach the cards behind the game summary.
- In Settings, the "Get support now" button partly covers "Delete my data" at the end of the list (it can still be tapped).
- Right after adding a medicine, Home says "No doses today" until the next refresh.
- At 130% text on a small screen, "+ Add something comforting" in the Safe Box wraps to two lines that touch the button's edges (buttons have no top and bottom padding).
