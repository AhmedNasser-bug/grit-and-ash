# GRIT & ASH — SF2 Combat Overhaul Architecture (Godot 4.7.2)

```mermaid
flowchart TD
    Touch["TouchControls\n8-Way Stick + WPN / KICK / PRY / SWP / EX"]
    Player["FighterPlayer\nSkeletonRig 1.0x (44px) · Auto-Block · Flip/Roll/Throw"]
    Varek["VarekBoss\nSkeletonRig 2.72x (120px Titan) · Kneel · Shock"]
    Rig["SkeletonRig\n12-Joint FK · HEAD/TORSO/LEGS · Swept Segments"]
    Arena["MainArena (60Hz)\nHEAD HIT (+60%) · SHOCK · Slow-Mo · Rolling Siphon"]
    Sand["SandWorld\n160x90 @ 3x · 450 Pool · Auto-Siphon (2-3 Hits)"]
    Crucible["CrucibleOverlay\nSkillTreeCanvas · WeaponCard Armory · Mastery 3x2"]
    GS["GameState (Autoload)\nPersistence · Upgrades · Cycles"]
    Audio["AudioSynth (Autoload)\nProcedural 16-bit PCM SFX"]

    Touch --> Player
    Player --> Rig
    Varek --> Rig
    Player -->|strike_segment / throw| Arena
    Varek -->|strike_segment / footstep / shock| Arena
    Arena -->|rolling siphon every 2-3 hits| Sand
    Sand -->|homing wallet grains| Arena
    Arena --> Crucible
    Arena --> Audio
    Crucible --> GS
```
