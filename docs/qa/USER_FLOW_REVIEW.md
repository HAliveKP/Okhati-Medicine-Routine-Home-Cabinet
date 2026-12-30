# User flow review

## Changes made

- Refreshed the blue and slate navigation, due-dose cards, medicine entry fields and account deletion confirmation using the supplied reference screens.
- Connected family creation, invitations, member management, dependent profiles and MediGuide. Family alerts show missed doses, low stock and expired medicines, with per-profile preferences.
- Replaced the history download demo with a date-range PDF export. Weekly insights now use recorded statistics and offer a schedule review after at least five consistent late logs.
- Added a Bikram Sambat display setting and a user-initiated read-aloud button for due medicines. Added a real notifications view in place of the lock-screen preview.
- Added Firebase Messaging registration and family alert functions. Shared schedules with a saved time zone can be checked after the 60-minute grace period. Stock and expiry notifications use generic text without medicine names.

## Walkthrough and remaining checks

| Flow | Verification and feedback |
| --- | --- |
| Onboarding and sign-in | Widget and integration tests cover navigation and form behavior. Real Google sign-in requires the configured platform OAuth clients. |
| Today and cabinet | Widget tests cover dose actions, search and filters. Verify notification permissions, camera OCR and system back behavior on Android hardware. |
| Family | Firebase emulator tests cover invitation and ownership transactions. Verify push delivery with two signed-in devices and deployed Functions. |
| History and insights | PDF export and schedule review are connected to stored records. Verify PDF printing and Nepali font rendering on a device. |
| Accessibility | Controls include labels and reduced-motion navigation. Check screen reader focus, text scaling and speech quality on physical devices. |

No Android device or installed AVD was available during this review. A complete hands-on device walkthrough remains outstanding.

## Deployment and operational notes

The Firebase Functions and Firestore rules must be deployed to the intended project before family sharing and push alerts work remotely. Configure the Gemini secret used by `aiProxy` and enable FCM/APNs for the target platforms. Web push is not configured. Existing medicine records acquire a time zone when edited. Until then, the device's missed-dose checker remains responsible for those records.

Before clinical or production use, review reminder accuracy across time-zone changes, test delivery after app termination, audit security rules and validate retention and consent requirements. The scheduled functions currently scan family records and need load testing at the expected scale.
