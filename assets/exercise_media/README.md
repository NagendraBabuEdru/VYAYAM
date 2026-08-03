# Exercise media (3D animation clips)

Drop animated **GIF** or **WebP** clips in this folder and the workout player
will show them automatically during the session — no code changes needed.
Exercises without a clip fall back to the built-in animated figure.

## File naming

Name each file as the lowercase step name with non-letters replaced by `_`:

| Step name in app      | File name                  |
|-----------------------|----------------------------|
| Bodyweight squats     | `bodyweight_squats.gif`    |
| Knee push-ups         | `knee_push_ups.gif`        |
| Cat-cow               | `cat_cow.gif`              |
| Bicep curls           | `bicep_curls.gif`          |
| Plank hold            | `plank_hold.gif`           |
| Glute bridges         | `glute_bridges.gif`        |

(Rule: lowercase, every run of spaces/punctuation becomes one `_`.)

After adding files, rebuild the app (`flutter build apk --release`).

## Where to get the 3D anatomy clips (the MuscleWiki/YouTube style)

Those clips are pre-rendered 3D animations sold as stock packs:

- **GymVisual** (gymvisual.com) — the canonical source of exactly this style;
  thousands of licensed GIF/video clips of a 3D figure with red highlighted
  muscles. Paid, one-time license.
- **Envato Elements / GraphicRiver** — search "3D exercise animation"; cheaper,
  smaller packs, subscription-based licensing.
- **wger.de** (open source) — free CC-BY-SA exercise images (line-art style,
  not 3D). Attribution required if shipped.

⚠️ Licensing: for private testing on your own phone, any downloaded GIF works.
Before publishing to the Play Store, only bundle media you have a license for.
