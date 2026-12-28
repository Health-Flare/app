Feature: Vitals over time
  As someone tracking a long-term condition
  I want to plot any vitals together over my whole history
  So that I can see what changed around the same time

  # UNVERIFIED (TODO): agent-written from the request for vitals history.
  # Remove each @unverified tag once the scenario has been read and agreed.
  #
  # Rules
  # 1. Each chosen vital gets its own chart and its own scale. The charts are
  #    stacked and share one time axis. Two units never share a chart: the
  #    scales could be stretched until any two lines seemed to match.
  # 2. "All time" starts at the earliest reading of the chosen vitals and ends
  #    today. It is the range the screen opens on.
  # 3. The screen shows readings side by side. It never says that one vital
  #    affects another, and it gives no correlation score.
  # 4. Units follow the vital charts in Insights: the profile's unit if one is
  #    set, otherwise the unit of the most recent reading.
  # 5. Nothing here changes a saved reading.

  Background:
    Given a profile named "Sarah" exists and is active

  # ---------------------------------------------------------------------------
  # Opening it
  # ---------------------------------------------------------------------------

  @unverified
  Scenario: Open from the Vitals tab
    Given "Sarah" last logged a weight, and has older heart rate readings
    When I open Track > Vitals
    And I tap "See over time"
    Then the "Vitals over time" screen opens
    And "Weight" is the only vital chosen
    And the range is "All time"

  @unverified
  Scenario: Open from the Vitals card in Insights
    Given the Vitals card in Insights is showing "Blood Pressure"
    When I tap "See full history"
    Then the "Vitals over time" screen opens
    And "Blood Pressure" is the only vital chosen
    And the range is "All time"

  @unverified
  Scenario: No way in until there is something to plot
    Given "Sarah" has no vital entries
    When I open Track > Vitals
    Then "See over time" is not shown

  # ---------------------------------------------------------------------------
  # Choosing vitals
  # ---------------------------------------------------------------------------

  @unverified
  Scenario: Only vitals with readings are offered
    Given "Sarah" has weight, height and blood pressure readings
    And she has no other vital entries
    When I open "Vitals over time"
    Then I can choose from "Blood Pressure", "Weight" and "Height"
    And no other vital is offered

  @unverified
  Scenario: Plot weight, height and blood pressure together
    Given "Sarah" has weight, height and blood pressure readings
    When I open "Vitals over time"
    And I choose "Weight", "Height" and "Blood Pressure"
    Then I see three charts stacked one above the other
    And each chart is labelled with its vital and unit
    And each chart's scale fits its own readings
    And the same date is at the same position across all three charts

  @unverified
  Scenario: Every vital can be chosen at once
    Given "Sarah" has readings for all 10 vitals
    When I choose all 10
    Then I can scroll through 10 charts
    And the dates stay in view while I scroll

  @unverified
  Scenario: Remove a vital from the plot
    Given "Weight" and "Height" are plotted
    When I turn off "Height"
    Then only the weight chart is shown

  @unverified
  Scenario: Nothing chosen
    Given only "Weight" is plotted
    When I turn off "Weight"
    Then I see "Choose a vital to see it over time"

  # ---------------------------------------------------------------------------
  # Time range
  # ---------------------------------------------------------------------------

  @unverified
  Scenario: All time covers the whole history
    Given "Sarah" has weight readings from "2021-03-04" to today
    And she has height readings from "2024-06-01" to today
    When I plot "Weight" and "Height" for "All time"
    Then both charts run from 4 March 2021 to today
    And every weight and height reading is inside the chart
    And the height chart is empty before 1 June 2024

  @unverified
  Scenario: Dates show the year when the range needs it
    Given "Sarah" has weight readings across more than one calendar year
    When I plot "Weight" for "All time"
    Then the dates along the bottom include the year

  @unverified
  Scenario Outline: Narrow the range
    Given "Sarah" has weight readings going back five years
    When I plot "Weight"
    And I choose "<range>"
    Then only readings from the last <days> days are plotted

    Examples:
      | range   | days |
      | 1 year  | 365  |
      | 90 days | 90   |
      | 30 days | 30   |

  @unverified
  Scenario: Changing the range keeps the chosen vitals
    Given "Weight" and "Height" are plotted for "All time"
    And "Sarah" has no height readings in the last 90 days
    When I choose "90 days"
    Then the weight chart shows the last 90 days
    And the height chart says "No readings in this range"

  # ---------------------------------------------------------------------------
  # Reading the charts
  # ---------------------------------------------------------------------------

  @unverified
  Scenario: Compare readings around one date
    Given "Weight" and "Blood Pressure" are plotted
    When I touch a date on either chart
    Then a line marks that date on both charts
    And each chart shows its reading closest to that date
    And each reading shows the date it was logged

  @unverified
  Scenario: Blood pressure shows both numbers
    When I plot "Blood Pressure"
    Then one chart shows a systolic line and a diastolic line
    And the two lines can be told apart without relying on colour

  @unverified
  Scenario: Flares are shaded across every chart
    Given "Sarah" had a flare from 1 to 9 May 2025
    When I plot "Weight" and "Temperature" for "All time"
    Then 1 to 9 May 2025 is shaded on both charts
    And the shading is labelled "Flare period"

  @unverified
  Scenario: A single reading is still shown
    Given "Sarah" has one height reading
    When I plot "Height"
    Then the reading is shown as one dot with no line

  @unverified
  Scenario: A long history keeps its highs and lows
    Given "Sarah" has 5000 heart rate readings over five years
    And the highest is 171 BPM and the lowest is 44 BPM
    When I plot "Heart Rate" for "All time"
    Then the chart still reaches 171 BPM and 44 BPM
    And readings are not replaced by an average

  @unverified
  Scenario: Readings in mixed units are plotted in one unit
    Given "Sarah" logged a weight of 150 lbs in 2024
    And her most recent weight is 68.5 kg
    When I plot "Weight" for "All time"
    Then the chart is labelled in kg
    And the 150 lbs reading is plotted as 68.0 kg
    And her saved reading is still 150 lbs

  @unverified
  Scenario: The screen does not claim a link between vitals
    Given "Weight" and "Blood Pressure" are plotted
    Then nothing on the screen says one affects the other
    And no correlation score is shown

  # ---------------------------------------------------------------------------
  # Profiles and accessibility
  # ---------------------------------------------------------------------------

  @unverified
  Scenario: Only the active profile's readings are plotted
    Given "Sarah" and "Ethan" both have weight readings
    When I plot "Weight" for "Sarah"
    Then none of Ethan's readings are plotted

  @unverified
  Scenario: Each chart has a text summary
    Given "Sarah" has 42 weight readings from 4 March 2021 to 28 December 2026
    And the lowest is 64.1 kg, the highest is 71.2 kg and the latest is 68.3 kg
    When I plot "Weight" for "All time"
    Then the text under the chart reads "42 readings, 4 Mar 2021 to 28 Dec 2026. Lowest 64.1 kg, highest 71.2 kg, latest 68.3 kg."
    And a screen reader reads the vital's name and that text for the chart

  @unverified
  Scenario: The screen works at 200% text size
    Given my text size is 200%
    When I plot "Weight", "Height" and "Blood Pressure"
    Then no label is cut off or overlaps another
