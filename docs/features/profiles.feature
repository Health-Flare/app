Feature: Profile Management
  As a primary user
  I want to create and manage profiles for myself and my dependants
  So that health data is organised per person and easy to switch between

  # ---------------------------------------------------------------------------
  # Background
  # ---------------------------------------------------------------------------

  Background:
    Given the app is installed and launched for the first time
    And no profiles exist

  # ---------------------------------------------------------------------------
  # Creating a profile
  # ---------------------------------------------------------------------------

  Scenario: Create the first profile with a name only
    When I navigate to the create profile screen
    And I enter "Sarah" as the profile name
    And I save the profile
    Then a profile named "Sarah" is created
    And "Sarah" becomes the active profile
    And I am taken to the dashboard for "Sarah"

  Scenario: Create a profile with all optional fields
    When I navigate to the create profile screen
    And I enter "Dad" as the profile name
    And I enter "1952-04-10" as the date of birth
    And I choose a photo from the library as the avatar
    And I save the profile
    Then a profile named "Dad" is created with the date of birth and avatar stored

  Scenario: Adding another profile closes the form and starts its welcome steps
    Given profiles named "Sarah", "Dad" and "Mum" exist
    When I open the profile switcher and tap "Add profile"
    And I enter "Sam" as the profile name
    And I save the profile
    Then a profile named "Sam" is created and becomes the active profile
    And the New profile form closes
    And the welcome steps for "Sam" stay on screen

  Scenario: Cannot create a profile without a name
    When I navigate to the create profile screen
    And I leave the profile name empty
    And I attempt to save the profile
    Then I see a validation error indicating that a name is required
    And no profile is created

  # ---------------------------------------------------------------------------
  # Switching profiles
  # ---------------------------------------------------------------------------

  Scenario: Switch between profiles
    Given the following profiles exist:
      | Name    |
      | Sarah   |
      | Dad     |
    And "Sarah" is the active profile
    When I open the profile switcher
    And I select "Dad"
    Then "Dad" becomes the active profile
    And the active profile name "Dad" is visible in the persistent header

  Scenario: Active profile name is always visible
    Given a profile named "Sarah" exists and is active
    When I navigate to any screen in the app
    Then the name "Sarah" is displayed in the persistent profile indicator

  # ---------------------------------------------------------------------------
  # Editing a profile
  # ---------------------------------------------------------------------------

  Scenario: Edit a profile name
    Given a profile named "Sarah" exists
    When I open the profile settings for "Sarah"
    And I change the name to "Sarah J"
    And I save the changes
    Then the profile is now named "Sarah J"
    And the active profile indicator shows "Sarah J"

  Scenario: Edit a profile date of birth
    Given a profile named "Dad" exists with no date of birth
    When I open the profile settings for "Dad"
    And I enter "1952-04-10" as the date of birth
    And I save the changes
    Then the profile "Dad" now has a date of birth of "1952-04-10"

  # Temperature unit (issue #83). A display preference only: readings are
  # stored exactly as entered and converted when shown.

  Scenario: A new profile shows temperatures as they were logged
    Given I have created a profile named "Sarah"
    When I edit the profile "Sarah"
    Then the temperature unit is set to "As logged"

  Scenario Outline: Choose a temperature unit for a profile
    When I edit the profile "Sarah"
    And I set the temperature unit to "<unit>"
    And I save the changes
    Then "Sarah"'s temperature unit is "<unit>"
    And the setting is still "<unit>" after restarting the app

    Examples:
      | unit      |
      | °C        |
      | °F        |
      | As logged |

  Scenario: Each profile has its own temperature unit
    Given "Sarah"'s temperature unit is "°C"
    And "Dad"'s temperature unit is "°F"
    When I switch to "Dad"
    Then temperatures are shown in °F
    When I switch to "Sarah"
    Then temperatures are shown in °C

  Scenario: Changing the temperature unit does not change saved readings
    Given "Sarah" logged a temperature of 100.4 °F
    When I set "Sarah"'s temperature unit to "°C"
    Then the reading is shown as 38.0 °C
    And the saved reading is still 100.4 °F
    When I set "Sarah"'s temperature unit back to "°F"
    Then the reading is shown as 100.4 °F

  Scenario: The temperature unit carries over in a backup
    Given "Sarah"'s temperature unit is "°F"
    When I export a backup and import it on another device
    Then "Sarah"'s temperature unit is "°F"

  # Height unit (issue #86). This setting affects display only.

  Scenario: A new profile shows heights as they were logged
    Given I have created a profile named "Sarah"
    When I edit the profile "Sarah"
    Then the height unit is set to "As logged"

  Scenario Outline: Choose a height unit for a profile
    When I edit the profile "Sarah"
    And I set the height unit to "<unit>"
    And I save the changes
    Then "Sarah"'s height unit is "<unit>"
    And the setting is still "<unit>" after restarting the app

    Examples:
      | unit      |
      | cm        |
      | in        |
      | As logged |

  Scenario: The height unit carries over in a backup
    Given "Sarah"'s height unit is "in"
    When I export a backup and import it on another device
    Then "Sarah"'s height unit is "in"

  # UNVERIFIED (TODO): agent-written from the request to let people turn off
  # the change line on vital cards (symptoms_and_vitals.feature). Display only.

  @unverified
  Scenario: The change line is on until someone turns it off
    Given "Sarah"'s profile was created before this setting existed
    When I edit the profile "Sarah"
    Then "Show change since last measure" is on
    And it is also on for a new profile

  @unverified
  Scenario: Turn off the change line
    Given a weight card for "Sarah" shows a change line
    When I turn off "Show change since last measure" for "Sarah"
    And I save the changes
    Then no vital card for "Sarah" shows a change or a last measure
    And every reading is still shown and unchanged
    And the setting is still off after restarting the app

  @unverified
  Scenario: The change line is set per profile
    Given "Show change since last measure" is off for "Sarah" and on for "Dad"
    When I switch to "Dad"
    Then his vital cards show the change line

  @unverified
  Scenario: The change line setting carries over in a backup
    Given "Show change since last measure" is off for "Sarah"
    When I export a backup and import it on another device
    Then the setting is still off for "Sarah"

  Scenario: Change a profile avatar
    Given a profile named "Sarah" exists with no avatar
    When I open the profile settings for "Sarah"
    And I take a photo using the camera as the avatar
    And I save the changes
    Then the profile "Sarah" displays the new photo as its avatar

  # ---------------------------------------------------------------------------
  # Deleting a profile
  # ---------------------------------------------------------------------------

  Scenario: Delete a profile with confirmation
    Given the following profiles exist:
      | Name    |
      | Sarah   |
      | Dad     |
    And "Sarah" is the active profile
    When I open the profile settings for "Dad"
    And I choose to delete the profile "Dad"
    Then I am shown a confirmation dialog warning that all data for "Dad" will be removed
    When I confirm the deletion
    Then the profile "Dad" is permanently deleted
    And all health data associated with "Dad" is removed
    And "Sarah" remains the active profile

  Scenario: Deleting a profile removes every kind of entry it owns
    Given a profile named "Dad" exists
    And "Dad" has symptoms, vitals, medications, doses, meals, sleep, activity,
      fluids, bowel entries, flares, check-ins, appointments, conditions,
      tracked symptoms and journal entries
    When I delete the profile "Dad"
    Then none of those entries remain on this device
    And they are not included in any backup made afterwards
    And every other profile's entries are unchanged

  Scenario: Deleting a profile is all or nothing
    Given a profile named "Dad" exists with health data
    When deleting "Dad" fails part way through
    Then "Dad" and all of their data are still on this device

  Scenario: Updating removes data left behind by earlier deletes
    Given an earlier version deleted a profile but kept some of its entries
    When I update to this version
    Then the entries that belong to no profile are removed
    And every remaining profile's entries are unchanged

  Scenario: A new profile starts empty even after a profile was deleted
    Given I deleted my newest profile, "Dad"
    And an earlier version left some of "Dad"'s entries on this device
    And I have closed and reopened the app
    When I add a profile named "Sam"
    Then "Sam" has no entries

  Scenario: A profile added from a backup starts with only its own data
    Given I deleted a profile and some of its entries are still on this device
    When I add missing data from a backup that has a profile named "Sam"
    Then "Sam" has only the entries from the backup

  Scenario: Cancel profile deletion
    Given a profile named "Dad" exists
    When I open the profile settings for "Dad"
    And I choose to delete the profile "Dad"
    And I cancel the confirmation dialog
    Then the profile "Dad" still exists
    And no data is removed

  Scenario: Cannot delete the only remaining profile
    Given only one profile named "Sarah" exists
    When I open the profile settings for "Sarah"
    Then the delete option is disabled or not visible
    And I cannot delete "Sarah"

  # ---------------------------------------------------------------------------
  # Default and remembered profile
  # ---------------------------------------------------------------------------

  Scenario: Single profile is always active
    Given only one profile named "Sarah" exists
    When I close and reopen the app
    Then "Sarah" is still the active profile without any selection required

  Scenario: Last used profile is remembered across sessions
    Given the following profiles exist:
      | Name    |
      | Sarah   |
      | Dad     |
    And I switch to "Dad" as the active profile
    When I close and reopen the app
    Then "Dad" is the active profile

  # ---------------------------------------------------------------------------
  # Dependant attribution on entry screens
  # ---------------------------------------------------------------------------

  Scenario: Every data entry screen shows whose record is being updated
    Given the following profiles exist:
      | Name  |
      | Sarah |
      | Dad   |
    And "Dad" is the active profile
    When I open any of the following screens:
      | Screen                |
      | Add symptom           |
      | Add meal              |
      | Add medication        |
      | Add vital             |
      | Add journal entry     |
      | Add condition         |
      | Quick log sheet       |
    Then each screen shows "Logging for Dad" or "Adding to Dad's record"
    And this label is visible before any save action is taken

  Scenario: Attribution label uses the profile name, not a pronoun
    Given "Dad" is the active profile
    When I open the add symptom screen
    Then the screen says "Logging for Dad"
    And not "Logging for you" or "Logging for me"

  Scenario: Attribution label is visible without scrolling
    Given "Dad" is the active profile
    When I open any data entry form
    Then the attribution label is visible in the initial viewport
    And the user does not need to scroll to see it

  Scenario: Dashboard heading confirms whose feed is being viewed
    Given the following profiles exist:
      | Name  |
      | Sarah |
      | Dad   |
    And "Dad" is the active profile
    When I am on the dashboard
    Then the dashboard heading or subheading confirms "Dad's" name
    And I cannot mistake the feed for Sarah's

  Scenario: Switching profile while a data entry form is open prompts to discard the draft
    Given "Sarah" is the active profile
    And I have opened the add symptom screen and entered "Knee pain"
    When I switch to the "Dad" profile from the profile switcher
    Then I see a confirmation dialog with two equally visible options:
      | Option           |
      | Discard entry    |
      | Keep editing     |
    And the dialog makes clear the entry has not been saved

  Scenario: Confirming profile switch while a form is open discards the draft
    Given "Sarah" is the active profile
    And I have opened the add symptom screen and entered "Knee pain"
    When I switch to "Dad" and tap "Discard entry"
    Then "Dad" becomes the active profile
    And the draft entry is discarded
    And no entry is saved to Sarah's or Dad's record

  Scenario: Cancelling profile switch while a form is open preserves the draft
    Given "Sarah" is the active profile
    And I have opened the add symptom screen and entered "Knee pain"
    When I switch to "Dad" and tap "Keep editing"
    Then I remain on Sarah's add symptom screen
    And the text "Knee pain" is still in the entry field
    And "Sarah" is still the active profile

  Scenario: Saving an entry attributes it only to the profile active at save time
    Given "Dad" is the active profile
    When I open the add meal screen
    And I enter "Chicken soup"
    And I tap "Add to profile"
    Then the meal entry is saved to Dad's record
    And the entry does not appear in any other profile's history

  Scenario: Profile switcher is accessible without leaving a data entry form
    Given "Sarah" is the active profile
    And I have opened the add medication screen
    Then the profile switcher is reachable without closing the form or losing my place in navigation

  # ---------------------------------------------------------------------------
  # Wrong-profile recovery: moving an entry to another profile
  # ---------------------------------------------------------------------------

  Scenario: An existing entry can be moved to another profile
    Given profiles "Sarah" and "Dad" exist
    And "Sarah" is the active profile
    And Sarah's record has a symptom entry "Sore knee after walking"
    When I open that entry
    And I tap "Move to another profile"
    And I choose "Dad"
    Then the entry now belongs to Dad's record
    And the entry no longer appears in Sarah's history
    And the entry keeps its original date, time, and details

  Scenario: Moving an entry shows which profile it went to
    Given profiles "Sarah" and "Dad" exist
    When I move one of Sarah's entries to "Dad"
    Then a confirmation appears saying the entry was moved to "Dad"
    And I am returned to the screen I came from

  Scenario: The move action lists every profile except the current one
    Given profiles "Sarah", "Dad", and "Mia" exist
    And "Sarah" is the active profile
    When I tap "Move to another profile" on one of Sarah's entries
    Then I see "Dad" and "Mia" as destinations
    And I do not see "Sarah"

  Scenario: The move action is hidden when only one profile exists
    Given only the profile "Sarah" exists
    When I open one of Sarah's entries
    Then no "Move to another profile" action is shown

  Scenario: Moving an entry clears any flare link
    Given "Sarah" has an active flare
    And a symptom entry linked to that flare
    When I move that symptom entry to "Dad"
    Then the entry no longer references Sarah's flare

  Scenario: Every kind of entry can be moved
    Given profiles "Sarah" and "Dad" exist
    Then the "Move to another profile" action is available on:
      | Entry type      | Where                      |
      | Journal         | journal detail screen      |
      | Meal            | meal detail screen         |
      | Symptom         | symptom edit screen        |
      | Vital           | vital edit screen          |
      | Sleep           | sleep edit screen          |
      | Activity        | activity edit screen       |
      | Medication dose | dose edit screen           |
      | Appointment     | appointment detail screen  |

  # Moving never loses data. The person sees what will change before
  # anything happens, edits in progress are saved first, and if the move
  # fails the entry stays where it was. (#77)

  Scenario: The move is confirmed before anything changes
    Given profiles "Sarah" and "Dad" exist
    When I choose "Move to another profile" on one of Sarah's entries
    And I pick "Dad"
    Then I'm asked "Move to Dad?" with Cancel and Move
    When I tap "Cancel"
    Then the entry is still in Sarah's record

  Scenario: Edits in progress are saved before the entry moves
    Given I'm editing one of Sarah's symptom entries
    And I have changed its notes without saving
    When I move it to "Dad"
    Then the entry in Dad's record has the changed notes

  Scenario: Text typed on an appointment is kept when it moves
    Given I'm viewing one of Sarah's appointments
    And I've typed outcome notes without tapping "Save outcome"
    And I've typed a question and a medication change without adding them
    When I move the appointment to "Dad"
    Then Dad's appointment has the outcome notes, the question, and the change
    And the appointment's status is unchanged

  Scenario: An edit that can't be saved blocks the move
    Given I'm editing one of Sarah's symptom entries
    And I have cleared the symptom name
    When I try to move it to "Dad"
    Then the entry stays in Sarah's record, unchanged
    And I see "Fix the highlighted fields first, then move it again."

  Scenario: A failed move leaves the entry where it was
    Given moving one of Sarah's entries to "Dad" fails
    Then the entry is still in Sarah's record
    And I see "Couldn't move this entry. It's still in Sarah's record."
    And the screen stays open

  Scenario: The confirmation says when a flare link will be dropped
    Given one of Sarah's entries is linked to her flare
    When I pick "Dad" as the move target
    Then the confirmation says "It will no longer be part of Sarah's flare."

  # Doses point at a medication, and medications belong to one profile. On
  # the target, a dose joins the medication with the same name. If there
  # isn't one, the move adds it to the target's medications first, in the
  # same step, and says so up front. (#77)

  Scenario: A dose moves to a profile that has the same medication
    Given profiles "Sarah" and "Dad" exist
    And both Sarah and Dad have "Ibuprofen" in their medications
    And Sarah's record has an Ibuprofen dose logged at 12:00 rated "Helped a little"
    When I move that dose to "Dad"
    Then the dose appears in Dad's Ibuprofen history
    And it keeps its time, amount, status, rating, and notes
    And it no longer appears in Sarah's Ibuprofen history

  Scenario: Medication names match regardless of capitals and spacing
    Given Sarah has "Ibuprofen" and Dad has " ibuprofen" in their medications
    When I move one of Sarah's Ibuprofen doses to "Dad"
    Then the dose appears in Dad's ibuprofen history

  Scenario: The confirmation says which medication the dose joins
    Given both Sarah and Dad have "Metformin" in their medications
    When I pick "Dad" as the target for one of Sarah's Metformin doses
    Then the confirmation says "It will be logged under Dad's Metformin."

  Scenario: Moving a dose to someone without that medication adds it
    Given profiles "Sarah" and "Mia" exist
    And only Sarah has "Metformin 500 mg, twice daily" in her medications
    When I pick "Mia" as the target for one of Sarah's Metformin doses
    Then the confirmation says Metformin will be added to Mia's medications
    When I tap "Move"
    Then Mia's medications include "Metformin 500 mg, twice daily"
    And the dose appears in Mia's Metformin history
    And Sarah's Metformin and its notes are unchanged
    And Sarah's notes on Metformin are not copied to Mia

  Scenario: A moved dose prefers the target's active medication
    Given Dad has a discontinued "Ibuprofen" and an active "Ibuprofen"
    When I move one of Sarah's Ibuprofen doses to "Dad"
    Then the dose is linked to Dad's active Ibuprofen

  Scenario: Moving a dose clears any flare link
    Given one of Sarah's doses is linked to her active flare
    When I move that dose to "Dad"
    Then the dose no longer references Sarah's flare

  Scenario: An appointment moves with its questions and outcome
    Given Sarah's record has an appointment "Rheumatology follow-up" with Dr. Chen
    And it has a question marked as discussed and outcome notes
    When I move that appointment to "Dad"
    Then the appointment appears in Dad's appointments
    And it keeps its title, provider, date, questions, and outcome notes

  Scenario: Medication changes on a moved appointment keep their text
    Given one of Sarah's appointments has the medication change "Start methotrexate 10 mg weekly"
    And that change is linked to Sarah's methotrexate
    When I move that appointment to "Dad"
    Then the change still reads "Start methotrexate 10 mg weekly"
    And it is no longer linked to Sarah's medication

  # ---------------------------------------------------------------------------
  # First launch / onboarding
  # ---------------------------------------------------------------------------

  Scenario: First launch prompts profile creation
    Given the app has just been installed and launched for the first time
    When the app loads
    Then I am shown an onboarding screen prompting me to create my first profile
    And I am not shown any empty data screens until at least one profile exists

  # ---------------------------------------------------------------------------
  # Opt-in tracking
  # ---------------------------------------------------------------------------

  Scenario: Cycle tracking is off until the profile turns it on
    Given I am editing Sarah's profile
    Then cycle tracking is off
    And Quick Log does not offer a Cycle chip

  Scenario: Turning on cycle tracking is stored on that profile only
    Given I am editing Sarah's profile
    When I turn on cycle tracking
    And I save the profile
    Then Sarah's profile has cycle tracking enabled
    And other profiles are unchanged

  Scenario: Bowel and bladder tracking is off until the profile turns it on
    Given I am editing Sarah's profile
    Then bowel and bladder tracking is off
    And Quick Log does not offer a Bowel chip
    And no bowel or bladder entry is created from ordinary text

  Scenario: Turning on bowel tracking is stored on that profile only
    Given I am editing Sarah's profile
    When I turn on bowel and bladder tracking
    And I save the profile
    Then Sarah's profile has bowel tracking enabled
    And Quick Log may suggest a Bowel chip when the text is about a bowel or bladder event

  # ---------------------------------------------------------------------------
  # Profile pictures (#105)
  # ---------------------------------------------------------------------------
  # Kept like meal photos (meals.feature, "Where photos are kept").

  Scenario: A profile picture stays after the app is updated
    Given "Sarah" has a profile picture
    When the app is updated
    Then Sarah's profile still shows her picture

  Scenario: Changing or removing a profile picture deletes the old file
    Given "Sarah" has a profile picture
    When I choose a new picture, remove it, or delete Sarah's profile
    Then the old picture is deleted from the phone

  Scenario: Deleting a profile says its photos go too
    Given the profiles "Sarah" and "Dad" exist
    When I choose to delete the profile "Dad"
    Then the confirmation says "All health data recorded for Dad, including photos, will be permanently removed from this device. Photos not saved anywhere else will be lost. This cannot be undone."

  Scenario: A picture is previewed before the profile is saved
    When I pick a picture in the profile sheet
    Then the avatar shows it straight away
    And nothing is copied into the app until I save
