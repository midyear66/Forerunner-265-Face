# Project Specification: Forerunner 265 Watch Face

## Goal

Define a custom Garmin Connect IQ watch face for the Garmin Forerunner 265. The design should present the requested metrics clearly while remaining lightweight, responsive, and considerate of battery life.

## Confirmed decisions

- **Target device:** Garmin Forerunner 265.
- **Visual reference:** Data Lover by Pete (Peter) De Decker.
- **Palette:** Black background; one step-goal arc across the top, teal shading to blue.
- **Primary element:** Large digital clock.
- **Include:** Date; current temperature only; remaining battery; current heart rate; recovery hours; heart-rate-over-time graph.
- **Performance:** Minimize animation, background work, and unnecessary redraws; prioritize responsive, low-battery behavior.
- **Concept status:** The generated concept is a visual starting point only, not a functional implementation or proof of API availability.

## Exclusions

- Sunrise and sunset.
- Daily high and low temperature.
- Current weather condition.
- Body Battery, including the value 51.
- Rest/Sleep calculations that contribute to Body Battery.

## Unresolved questions

These items require decisions or technical investigation before implementation:

1. **Arc meanings:** Resolved — one arc, 10 to 2 o'clock, showing step-goal progress (teal → blue).
2. **Layout, labels, and graph:** What is the exact placement and labeling of each item? What time window, sampling, and presentation should the heart-rate graph use? Confirm the data is available at the needed granularity.
3. **Weather:** Resolved — current temperature from `Weather.getCurrentConditions()` (Garmin weather synced from the phone for its location), converted to the watch's units; shown as "--" when missing or older than 2 hours.
4. **Garmin SDK/API feasibility:** Verify the Forerunner 265's Connect IQ capabilities, watch-face data access, update constraints, and supported APIs for every requested metric.
5. **Recovery hours:** Define the intended recovery metric and confirm how it can be accessed on this device through an allowed Connect IQ API or another supported data path.

## Initial technical findings (December 2026)

- Garmin lists the Forerunner 265 as a 416×416 round AMOLED device with Connect IQ API level 5.2.
- Garmin's current API documentation lists `ActivityMonitor.Info.timeToRecovery` on the Forerunner 265, in hours; the value may be `null`.
- `ActivityMonitor.getHeartRateHistory()` and `HeartRateIterator` are supported on the Forerunner 265, so a sampled graph is feasible. The API returns samples accumulated up to the last power cycle; the precise sample cadence and useful graph window still need device testing.
- Current weather conditions are available through `Toybox.Weather`, but Garmin says weather updates are typically every 15 minutes, require a data connection (usually a paired phone), and may not be available in every region. The face must tolerate a missing value.
- Battery percentage is available from `System.getSystemStats().battery`.

These findings establish API availability, not runtime behavior on the user's watch. The new source scaffold uses a provisional one-hour heart-rate plot and displays Celsius; both choices can be revised after confirming preferences and testing on hardware.

## Starter implementation status

The repository now contains a Monkey C watch-face scaffold targeted to `fr265`. The user-provided visual reference now guides the layout: date above the large clock and temperature, a compact battery/heart-rate/recovery row, and a labeled heart-rate graph below. A single arc across the top (10 o'clock to 2 o'clock) shows progress toward the daily step goal, filling clockwise and shading from teal to blue as the goal nears; it is capped at 100%. There are no other arcs. The heart-rate graph is a rolling 6-hour window; the face stores its own binned history because the system history available to Connect IQ is shorter than that and is cleared on a power cycle. The initial layout remains subject to simulator and hardware review.

## Implementation constraints

- Keep the display readable at a glance, with the clock visually dominant.
- Keep rendering and data refresh work small; avoid continuous animation and frequent background processing.
- Handle unavailable, stale, or permission-dependent data gracefully once data sources are selected.
- Do not treat the visual concept as a specification of exact layout or as evidence that a metric is technically available.

## Acceptance criteria for a later implementation

- Targets the Forerunner 265 and uses the confirmed black and multicolor visual direction.
- Presents the clock, date, current temperature, battery remaining, current heart rate, recovery hours, and heart-rate-over-time graph, subject to verified API/data availability and resolved design questions.
- Omits every item listed under Exclusions, including Body Battery-related Rest/Sleep calculations.
- Meets the lightweight, responsive, low-battery design intent.
- Documents any metric that cannot be supported and presents its unavailable state clearly.
