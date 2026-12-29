# GRIT & ASH — Milestone 1 Architecture (Godot 4.7.2)

## High-Level System Graph

```mermaid
flowchart TD
    MainArena["MainArena (main_arena.gd)\n60 Hz Combat Coordinator"]
    SandWorld["SandWorld (sand_world.gd)\n240x135 CA Grid + 2400 Ballistic Pool"]
    Player["FighterPlayer (fighter_player.gd)\n6f Buffer · Parry · Roll · Weapons · EX"]
    Varek["VarekBoss (varek_boss.gd)\n2 Phases · Poise · Erosion · Telegraphs"]
    HUD["ArenaHUD (arena_hud.gd)\nBars · Vessel · Quips · Popups"]
    Touch["TouchControls (touch_controls.gd)\nMulti-Touch Slide Pad + Thumb Arc"]
    Crucible["CrucibleOverlay (crucible_overlay.gd)\nStats · Moves · Forge · Mastery · Rematch"]
    GameState["GameState (Autoload)\nPersistence · Upgrades · Cycles"]
    AudioSynth["AudioSynth (Autoload)\nProcedural 16-bit PCM SFX Pool"]

    Touch --> Player
    Player -->|attack_hitbox / roll_dust| MainArena
    Varek -->|boss_attack_hitbox / telegraph / slam| MainArena
    MainArena -->|hitstop + damage + parry| Player
    MainArena -->|damage + poise + chill/burn| Varek
    MainArena -->|spawn_sand_burst / disturb_floor / ignite / freeze| SandWorld
    SandWorld -->|hazard sample + siphon_grain_arrived| MainArena
    MainArena --> HUD
    MainArena --> Crucible
    MainArena --> AudioSynth
    Crucible --> GameState
    MainArena --> GameState
    Player --> GameState
    Varek --> GameState
```

## Core Loop & Dataflow

```mermaid
sequenceDiagram
    participant P as Player / Touch
    participant A as MainArena (60Hz)
    participant B as VarekBoss
    participant S as SandWorld
    participant C as CrucibleOverlay
    participant G as GameState

    A->>P: Spawn + Clash Quip (dynamic per attempts/death)
    loop Every Physics Tick (60 Hz)
        P->>A: Buffered Input / Hitbox
        B->>A: Telegraph (Gold/Crimson/Cyan) + Hitbox
        A->>A: Resolve Parry / Dodge / Block / Hit
        A->>S: Shear Grains Along Hit Vector
        S->>S: Ballistic 60Hz + CA Dunes 30Hz
        A->>S: Sample Pyre/Cryo Under Boss
    end
    A->>S: Start Vessel Siphon (Death or Victory)
    S-->>G: Add Carved Sand
    A->>C: Open Crucible (< 1s)
    C->>G: Spend Sand (Stats/Moves/Forge/Mastery)
    C->>A: REMATCH (Instant Arena Reset)
```
