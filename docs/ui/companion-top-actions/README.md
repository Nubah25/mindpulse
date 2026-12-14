# Companion: Helpline and Safe Box at the top, no games — before and after

`before-*` is the Companion as it was; `after-*` is the new layout.

**Web** (`*-web-*`): captured from the running web portal in Chromium, signed in as the demo patient.
Widths: `desktop` 1440 px, `tablet` 768 px, `mobile` 393 px; light and dark. `*-helplines` shows the
"Talk to a Helpline" modal open.

**Phone** (`*-phone-*`): rendered from Flutter widget tests with the real Roboto, Material Icons and
Hind Siliguri fonts — not screenshots from a device. Sizes: `393` = 393 × 852 dp, `360` = 360 × 640 dp;
`text130` = 130 % system text; `bangla` = app language Bangla; `*-helplines` = the helpline sheet open.
In the test renderer, text on filled buttons that uses a font weight the loaded fonts don't include is
drawn as blocks (e.g. the sheet's "Call" buttons); on a phone it renders normally.

What changed:

- **Before:** on the web, "Start BreathSync", "Open my Safe Box" and "Talk to a helpline" were chips
  under the chat (and below the fold on a phone-width screen). On the phone there were no shortcuts,
  and the app-wide floating "Get support now" button covered the message box and the send button.
- **After:** a fixed support bar under the header on both — "Talk to a Helpline" (teal) and
  "Open My Safe Box" (lavender), equal width, never over the conversation. No game options on the
  Companion. The helpline modal/sheet lists the admin helplines with Call buttons, the trusted contact
  and Open Emergency Support. On a phone-width web screen the chat now fills the screen down to the tab
  bar. The phone chat got a new header, bubbles, typing indicator and composer, and Bangla renders
  with the bundled Hind Siliguri font.

Regenerate the phone renders:
`cd apps/mobile && flutter test tool/screenshots/companion_shots_test.dart --update-goldens --dart-define=SHOT_STAGE=after`
