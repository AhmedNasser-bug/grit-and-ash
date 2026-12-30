# GRIT & ASH — BETA 1.0 Architecture (Godot 4.7.2)

```mermaid
flowchart TD
    Touch["TouchControls\n8-Way Stick + WPN / KICK / PRY / SWP / EX"]
    Player["FighterPlayer (SF2 Soul)\n6 Weapons · 6-Hit Combos · Swiftness Physics\nDual Verlet Cloth · Evolution Tiers 0-3"]
    Boss["VarekBoss (Multi-Boss Engine)\n5 Pixelated Bosses · 1:1 Carving + Ghost Outlines\nGuard/Riposte · Feint · Anti-Air · Shard Volley"]
    Roster["BossRoster\nVarek / Sera / Bram / Kaelen / Malakor\nDeep Lore · Palettes · Stage Paths"]
    AI["TacticalAI\n16-Action Habit Window · Roll-Catch\nParry-Bait Feint · Anti-Air · Mirror Guard"]
    Rig["SkeletonRig\n12-Joint FK · 6 Weapon Silhouettes\nRonin Kasa & Sovereign Halo"]
    FrameData["FrameData\n6 Weapons × Directional + 6-Hit Chains\nSlash Ribbon Colors & Arcs"]
    Arena["MainArena (60Hz)\nContinuous Gauntlet · Endless Aura Mode\nVolt Arcs · Hit-Sparks · 5 Stage Backdrops"]
    Sand["SandWorld\n160x90 @ 3x · 4 Elements\nPyre / Cryo / Volt / Venom + Boss Tint"]
    Crucible["CrucibleOverlay (4 Tabs)\nSkillTree · 6-Weapon Armory · Chronicle · Mastery\nStory / Endless Mode Toggle"]
    TreeGen["SkillTreeGenerator\n5 Radial Branches · Value-Per-Cost Balance\nBoss-Tier Outer Ring Expansion"]
    GS["GameState (Autoload)\nSand + Aura Economy · Boss Caps · Cycles"]
    Audio["AudioSynth (Autoload)\n16-bit PCM SFX · Swiftness Pitch-Shift"]

    Touch --> Player
    Player --> Rig
    Player --> FrameData
    Boss --> Rig
    Boss --> Roster
    Boss --> AI
    Player -->|strike_segment / slash ribbons| Arena
    Boss -->|strike_segment / adapted / defeated| Arena
    Arena -->|rolling siphon + 4 elements| Sand
    Arena -->|seamless Boss N→N+1 gauntlet| Boss
    Arena --> Crucible
    Arena --> Audio
    Crucible --> TreeGen
    Crucible --> GS
    TreeGen --> GS
```
