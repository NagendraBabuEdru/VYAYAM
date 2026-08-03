# Vyayam — Product & Build Plan

**Vyayam** ("exercise" in Sanskrit) — an all-ages movement & wellness companion.
Tagline: **"Busy life? We'll do the remembering."**
Signature feel: **voice-guided, hands-free, warm** — the app *talks* you through
sessions so you never stare at the screen.

## Vision
Movement for every age — kids, youth/adults, women, seniors. One shared engine,
different "modes" (content + tone) per age group. **v1 is tuned to Youth/Adults;**
other modes ship later without a rewrite.

## Structure: age = profile, pillars = navigation
- **Onboarding (set once):** age group, gender, goal, body stats → builds a
  personalization profile (calorie/protein/water targets via Mifflin-St Jeor).
- **Daily app = 4 pillars (bottom nav):**
  1. 💪 **Exercise** — routines with reps, sets, weights, focus areas, voice cues
  2. 🥗 **Nutrition** — calorie/protein/water targets, veg & non-veg meal plan, tips
  3. ⏰ **Daily Rhythm** — water / snack / workout / sleep reminders (local notifications)
  4. 🧘 **Mind & Yoga** — voice-guided morning & wind-down flows

## Differentiators (why it won't feel generic)
- Voice-first, screen-optional guided player (the core hook)
- Context-aware, kind-toned reminders (never nagging)
- Forgiving streaks (rest days don't punish)
- All-ages roadmap: Kids / Women's cycle-aware / Seniors modes
- Gender treated as a starting suggestion, always customizable — not a cage

## Architecture (lib/)
```
theme/app_theme.dart        design tokens, per-pillar accents
models/                     profile.dart, routine.dart (ExerciseStep, Routine)
data/                       routine_data.dart, nutrition_data.dart (seed content)
services/                   storage (shared_preferences), notifications, tts (voice)
providers/app_state.dart    profile + streak + reminders (ChangeNotifier)
screens/                    onboarding, home shell, exercise (+player), nutrition,
                            rhythm, yoga
```
Seed content lives in `data/` now; move to JSON assets / remote later — the guided
player never changes.

## Status — DONE
- ✅ Onboarding (incl. equipment/home-weights step) → personalized profile
- ✅ 4-pillar navigation; coral brand palette; dark "stage" hero cards
- ✅ Voice-guided player: dark full-width stage, volumetric animated figure
  performing each move with worked muscles glowing red, timer overlay
- ✅ Media pipeline: drop GIF/WebP clips in `assets/exercise_media/` (named by
  step slug, e.g. `bodyweight_squats.gif`) → player uses them automatically;
  falls back to code-drawn figure. See that folder's README for sources.
- ✅ Goals (1/3-month: workouts/calories/minutes) + Progress screen (week/month
  totals, session history)
- ✅ Calories per session (MET × weight × time, equipment- & effort-adjusted);
  completion screen with kcal/minutes/effort + intensity rating
- ✅ Session history stored (bounded at 500); forgiving streaks
- ✅ Step tracking (pedometer, daily baseline, editable step goal)
- ✅ Profile & Settings screen (edit stats/goal/activity/equipment/step target)
- ✅ Nutrition plan (veg/non-veg, goal-based tips), daily reminders (fixed
  instant toggles), notification permissions + boot receivers
- ✅ 6 workouts covering all muscle groups + 2 yoga flows
- ✅ `flutter analyze` clean, widget test passing

## Build notes (Windows)
- ONE build at a time — concurrent Gradle builds corrupt `build/` (seen as
  CXX1429 / R8 NoSuchFile / "used by another process"). Fix: `cd android &&
  ./gradlew --stop`, delete `build/.cxx` (or `flutter clean`), rebuild.
- Add Windows Defender exclusions for `E:\Projects` and `C:\Users\nagen\.gradle`.
- User is building a Blender pipeline (separate session) to generate their own
  3D exercise GIFs → output drops into `assets/exercise_media/`.

## Next steps (roadmap)
1. Own 3D clips from the Blender generator → drop into exercise_media.
2. Weekly check-in (weight/mood) → adapt the plan.
3. Custom user routines; weight progression tracking.
4. **Kids mode** (animal yoga, games) and **Seniors mode** (gentle mobility).
5. **Women's wellness**: cycle-aware workout intensity (strong differentiator).
6. App icon, splash, sound design; media attribution line if licenses need it.

## Safety
Diet/rep/weight numbers are **general guidelines** (Mifflin-St Jeor, ~1.6 g/kg
protein, ~35 ml/kg water). Disclaimers shown in Exercise & Nutrition. Base future
numbers on WHO / ICMR-NIN, not invented values. Add "consult a doctor" prompts for
seniors, kids, pregnancy.
