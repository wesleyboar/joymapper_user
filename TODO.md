# JoyMapper TODO

## Migrate to InputConfig

- Replace JoyMapper with InputConfig for Joy-Con button and stick mappings.
- Preserve the current Mouseless free-mode workflow and verify free-mode toggling, clicks, scrolling, and modifier behavior.
- Current temporary workaround: Mouseless movement uses `IJKL` only; do not bind the four arrow keys as Mouseless movement keys while the Talon ABXY fast-movement implementation is in use.
- Why the arrow bindings matter: Mouseless listens at `hid_head` and consumes JoyMapper-generated arrow events before Talon sees them. Talon therefore cannot run the ABXY double-tap-and-hold state machine or hold `F` for Mouseless speed increase.
- Revisit whether InputConfig can emit ABXY as `IJKL` directly. That is the simplest migration, but it removes the current Talon-managed double-tap-and-hold fast movement unless the gesture is implemented in InputConfig or another layer.
- If fast ABXY movement remains required, find four distinct InputConfig controller events that Talon can identify without relying on F21–F24. macOS has reliable low-level function-key support through F20; F21 and above should not be assumed to be spare virtual keys.
- Test keyboard arrows and Joy-Con ABXY separately in free mode, with Control, Command, Option, and Shift held, before removing the Talon-specific compatibility code.
