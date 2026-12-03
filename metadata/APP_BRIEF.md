<!-- gf-brief source=1e27f920d78de14a1c6363901cc2d891eba6536401039513c4c1e85fca8cbb56 written=2026-10-21T12:15:51+03:00 -->
# Shuttle
## What it is
Shuttle is a private diary for one person. You write a line to open today, then seat that day on a single timeline, with an optional photo or voice note. The year counts every filed day, and earlier years that share the same month and day can be read together. The diary stays on this device.

## Launch and onboarding
A cold launch shows a spinner on a dark screen until the diary is ready.

If the introduction has not been finished, three paging screens appear, with page dots. Each page has an illustration.

1. Title: "A private diary of days." Body: "Shuttle keeps a diary on this device. You write a line to open today, then seat the day on one timeline." Button: "Next". "Skip" is also shown.
2. Title: "Open, then seat." Body: "Opening starts today. Seating files an optional photo or voice note. The year counts every filed day." Button: "Next". "Skip" is also shown.
3. Title: "The year becomes a record." Body: "Open the year to read density. Earlier years that share this date show up together." Button: "Continue". "Skip" is also shown.

"Next" moves to the next page. "Continue" and "Skip" both finish the introduction and open the home screen. The introduction can be shown again from Settings.

After the introduction, the home screen is the only root. It is always dark.

## Screens
### Today
There is no tab bar. The home screen is headed "TODAY", then today's date as an eight-digit number, then one of these lines:

- "Today is closed. Write a line, then open the day."
- "Today is open. Seat it from the studio."

Under that, a count and the words "days filed this year".

A horizontal row of controls:

- "Year" plus the count of days filed this year. Opens the Year screen.
- "On this day" plus a count. Opens On this day.
- "Log". Opens the Log.
- "Gallery". Opens the Gallery.
- "Settings". Opens Settings.

Below that is the timeline. Before anything is filed and today is closed, it shows an illustration, "Nothing is filed yet.", "Write a line and open the day. It lands on the rail, then you seat it into the year.", and "Open today". That button opens today. If the line field is empty, the line used is "A first day on the timeline."

Once there is an open day or a filed day, cards replace that empty page. An open day is labelled "Open day" and shows the date and the line (or "Open day" again if the line is empty). Tapping it puts the cursor in "Line for today". Filed cards are labelled "Filed", show the date and the line (or "Seated pass" if the line is empty), and only the latest six filed days appear. Tapping a filed card opens the Log.

If the diary cannot be read, the message appears with "Retry".

### Studio
On the same home screen, a card titled "STUDIO".

- A field with the placeholder "Line for today". The keyboard offers "Done", which dismisses the keyboard.
- "Photo", which becomes "Photo ready" after a picture is chosen. Opens the system photo picker. The spoken label is "Choose a photo". While a photo is saving, a progress indicator is labelled "Saving photo".
- "Voice", which becomes "Stop" while recording and "Voice ready" after a note is kept. The spoken label is "Record a voice note" or "Stop recording". The first tap asks for the microphone.
- "Open Settings" appears beside those chips only after the microphone has been refused. It opens the system Settings app.
- "Open today" while today is closed. It is disabled until the line has text that is not only spaces, and it is also disabled while a photo is saving. Tapping it opens today and clears the field. Spoken hint: "Opens today".
- The same button reads "Seat today" while today is open. It files the open line, plus a photo or voice note if one is ready. Spoken hint: "Files this day on the timeline".
- A second "Seat today" is shown only while today is not open. Spoken hint: "Seating needs an open day". If today is still closed, the studio shows "Today is closed. Write a line, then open the day."
- "Undo last". Spoken label: "Undo the latest filing". Removes the latest filing and can leave that day open again.

Other studio messages, when they apply:

- "The photo did not load. Try another image."
- "The photo did not save. Try another image."
- "The voice note did not save. Record it again."
- "This day is already open. Seat it on the timeline before you open another."
- "Midnight closed an open day. That day stays unfinished. Write a line to open today."
- "The diary could not be saved. Try the action again."

Leaving the app stops a recording in progress.

### Year
Title: "Year". "Close" dismisses it.

A count, then "Days filed in this calendar year. Each cell is one day. A brighter cell holds more than one filing." Then "Streak" with a number, and "Earlier dates" with a number.

If nothing is filed this year: an illustration, "No rows yet.", "Seat an open day and this year gains a cell.", and "Close".

Otherwise, months that contain a filing are listed, newest first, plus the current month. Each month is titled with the month name and year. Weekday letters follow the device calendar. Each day is a cell with the day number. A filled cell is a filed day. Tapping a cell selects it. Above the months, the selected day shows its eight-digit date and every line stored for that day, or "No line is filed on this day."

### On this day
Title: "On this day". "Close" dismisses it.

If nothing from an earlier year shares this month and day: "No earlier year shares this date." and "When a past year has a filing on this month and day, it glows here." plus "Close".

If the diary failed to load and the list is empty: "On this day did not load.", the load message, and "Retry".

When matches exist: a count, "Earlier filings on this month and day.", then one card per earlier filing. Each card shows the eight-digit date and the line, or "Filed day." if the line is empty. Tapping a card expands the date and time, "Photo attached" or "No photo on this filing", and "Voice note attached" or "No voice note on this filing". Tapping again collapses it.

"Add today's reflection" writes a line that begins "Looking back:" followed by the first earlier filing's line. It updates today's open line, or opens today if today is still closed. The button then reads "Reflection added" and does nothing further until you leave and return.

### Log
Title: "Log". "Close" dismisses it.

If nothing is filed: an illustration, "Nothing is filed yet.", "Open a day on the hub. The mark shows up here.", and "Close".

If the diary failed to load and the list is empty: "The log did not load.", the load message, and "Retry".

Otherwise one card per day, newest first. A seated day is labelled "Filed". A day that is still open is labelled "Open". The card shows the eight-digit date and the line. Tapping expands the date and time, "Photo attached" or "No photo attached", and "Voice note attached" or "No voice note". If that card is today's still-open line, it also says "Seat today from the studio to file this line." Tapping again collapses it.

### Gallery
Title: "Gallery". "Close" dismisses it.

If nothing seated has a photo or voice note: an illustration, "No seated media yet.", "Seat a day with a photo or a voice note. It stays on this device and shows up here.", and "Close".

If the diary failed to load and the gallery is empty: "Gallery did not load.", the load message, and "Retry".

Otherwise a two-column grid. A photo shows the picture. A voice-only filing shows a waveform. Each cell shows the eight-digit date. A voice note has "Play voice", or "Voice muted" when playback is off in Settings. "Voice muted" does nothing. "Play voice" plays the note. If it cannot play: "That voice note would not play. It may have been removed."

### Settings
Title: "Settings". "Close" dismisses it.

Section "This diary":

- "Haptics when a pass seats" — a switch. On by default. A short haptic plays when a day opens or seats successfully.
- "Play voice notes" — a switch. On by default. Off makes Gallery show "Voice muted".
- "On device" — the size of the diary on this device.

Section "Guide":

- "Show the introduction again" — closes Settings and returns to the three introduction pages.

Section "Support":

- "Contact" — opens the contact page in the browser.
- "Support" — opens the support page in the browser.

"Reset this diary", with the footer "Reset removes every line, photo, and voice note from this device." Tapping it asks "Reset this diary?" with "Every caption, photo, and voice note on this device will be deleted." Confirm with "Reset this diary", or "Cancel". After a reset the diary is empty and the introduction is not shown again. If the reset fails: section "Diary file", "The reset did not finish writing. Try again.", and "Retry".

If the diary could not be read, the same "Diary file" section shows the load message and "Retry". Those messages are "The diary file was unreadable. Shuttle restored the previous copy." or "The diary could not be read. Shuttle started a new thread. Your previous file is kept aside."

## Features
- A private diary kept on this device.
- Opening today with a written line, then seating the day.
- An optional photo from the photo library, attached when the day is seated.
- An optional voice note, attached when the day is seated.
- A timeline of the open day and the latest filed days.
- A year of filed days, with a streak and brighter cells when a day was filed more than once.
- On this day, for earlier years that share this month and day, plus a reflection written onto today.
- A log of open and filed days.
- A gallery of seated photos and voice notes.
- Undo of the latest filing.
- Haptics when a pass seats.
- Playback of voice notes, which can be turned off.
- A visible on-device size.
- The introduction can be shown again.
- Reset of every line, photo, and voice note on this device.
- Contact and Support pages.

## Behaviours that can look like bugs
- "Open today" in the studio stays disabled until "Line for today" contains something other than spaces, and while a photo is still saving. Type a line, or wait until saving finishes.
- The empty-home "Open today" does continue with an empty field. It files the line "A first day on the timeline."
- The extra "Seat today" while today is closed does not file anything. It shows "Today is closed. Write a line, then open the day." Write a line and tap the primary "Open today", then "Seat today".
- Opening today a second time while it is already open does not start another day. It shows "This day is already open. Seat it on the timeline before you open another."
- After a day is seated, today reads "Today is closed. Write a line, then open the day." again. A new line can open the same date again, so one day can hold more than one filing and its year cell gets brighter.
- The timeline keeps only the latest six filed cards. Older days remain in the Log and the Year.
- "Undo last" with nothing filed does nothing visible. After a filing, it removes the latest one. If that was the only filing for the day, the day is open again.
- If a day is left open past midnight, the next launch shows "Midnight closed an open day. That day stays unfinished. Write a line to open today." That unfinished day is not seated. Write a new line and open today.
- "Add today's reflection" changes to "Reflection added" and stays disabled for the rest of that visit. Close On this day and open it again to use it once more. The written line starts with "Looking back:".
- "Voice muted" in the Gallery does nothing until "Play voice notes" is turned on in Settings.
- "Open Settings" appears only after the microphone is refused. Recording needs the system permission, or the day can still be seated with a line or a photo.
- "Photo ready" and "Voice ready" are dropped if you open today again. Choose them after the day is open, then seat it.
- Leaving the app stops a voice recording before it is attached.
- "Show the introduction again" returns to the three pages even though the diary is already there. "Continue" or "Skip" returns home.
- A failed diary read can show "Retry" on Today, the Log, the Gallery, On this day, or Settings. "Retry" reloads the diary.

## Starter content and resume
None on a device installed from the App Store. The diary starts empty.

An open day is still there when you come back, until you seat it or midnight closes it. The line is filled back into "Line for today". A photo or voice note chosen but not yet seated is kept until you open the day again or seat it. "Undo last" can reopen the latest filing.

## Permissions
Microphone. Asked the first time you tap "Voice". The system usage description is: "Shuttle records a short voice note when you choose to seat one on today's pass. The recording stays on this device."

If that is refused, "Open Settings" appears in the studio. The app does not ask again in its own words.

Photos are chosen in the system photo picker. The app does not ask for camera access.

## Absent
Login or accounts, in-app purchase, ads, analytics, a public or shared user-generated feed, an account-deletion flow, and an App Tracking Transparency prompt. Lines, photos, and voice notes are written by the person and stay on this device. "Reset this diary" deletes that local diary. It is not an account deletion.

## Data and support
The diary, photos, and voice notes stay on this device. The introduction, the Gallery empty state, and Settings ("On device") say so. There is no sign-in.

Settings has "Contact" and "Support". Each opens its page in the browser.

## Scanning and health
None. The app does not scan barcodes or QR codes. It does not show health, medical, or product-health information.

## Platform
There is no region lock. Dates are eight-digit year-month-day numbers. Month names, weekday letters, counts, and the on-device size follow the device locale and calendar.

The app is dark only. It runs on iPhone and iPad. iPhone supports portrait and both landscapes. iPad is portrait only, full screen. Minimum iOS version is 17.0.

An Apple Watch companion exists. It is a static card, not the diary. The card a person sees is titled "Seat", with the kicker "TODAY" and the line "Today is open. Seat it to file this day." It does not open, seat, or edit the phone diary.

## Category
Lifestyle
