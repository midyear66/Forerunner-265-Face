# Garmin Forerunner 265 Watch Face

A custom Connect IQ watch face concept for the Garmin Forerunner 265. The visual direction takes inspiration from **Data Lover** by Pete (Peter) De Decker, while defining a focused set of at-a-glance metrics.

## Design direction

- Black background; a single teal-to-blue step-goal arc across the top.
- Large digital clock with the date.
- Current temperature only, battery remaining, current heart rate, recovery hours, and a heart-rate-over-time graph.
- Lightweight, responsive rendering with low battery use; keep animations and background work to a minimum.

The generated visual concept is only a starting point for the look and feel. It is not a functional implementation and does not establish that every requested metric can be obtained on the Forerunner 265.

## Deliberately excluded

Do not include sunrise or sunset, daily high or low temperature, current weather condition, or Body Battery (including the displayed value 51). Do not calculate or display the Rest/Sleep contributing values associated with Body Battery.

## Open decisions and feasibility

See [PROJECT_SPEC.md](PROJECT_SPEC.md) for unresolved design choices, data-source questions, and Garmin SDK/API feasibility items that need investigation before implementation.

## Source scaffold

The Monkey C project is in `source/`, with `manifest.xml` and `monkey.jungle` targeting the Forerunner 265. Its layout follows the user-provided reference: date, large clock with temperature, a battery/heart-rate/recovery row, and a rolling 6-hour heart-rate graph (kept in the face's own storage, because the system history Connect IQ exposes covers only a few hours and is cleared on restart). A single arc from 10 o'clock to 2 o'clock shows step-goal progress, shading from teal to blue as the goal nears; there are no other arcs. Unavailable values are handled with dashes or an empty graph. Touch-and-hold on the heart-rate graph opens the watch's native heart-rate page (Connect IQ cannot open the Broadcast Heart Rate screen directly).

The Connect IQ SDK Manager and Monkey C VS Code extension are installed on the development machine. The project compiled successfully for `fr265` with SDK 9.1.0. Run **Monkey C: Build Current Project** in VS Code to build it; the current launcher icon is a temporary SDK sample icon and will be replaced during visual polish. Simulator preview is in progress; hardware review is pending.
