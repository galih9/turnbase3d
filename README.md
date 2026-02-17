# Quick Start Guide - 3D Turn-Based Battle System

## 🚀 Run the Battle System

1. Open your project in **Godot 4.6.1**
2. Open scene: `BattleScene.tscn`
3. Press **F6** to run the current scene
4. Watch the automated 4v4 battle!

## 🎮 Controls

- **Mouse**: Click action buttons (Attack, Skill, Guard, Item)
- **Arrow Keys**: Cycle between targets
- **Enter/Space**: Confirm target selection

## 📂 Project Structure

```
turnbased-3d-test/
├── Scripts/
│   ├── Stats.gd             # Character stats resource
│   ├── Character.gd         # Character controller
│   ├── Team.gd              # Team manager
│   ├── CameraRig.gd         # Camera controller
│   ├── BattleController.gd  # State machine (CORE)
│   └── BattleUI.gd          # UI controller
├── Scenes/
│   ├── Character.tscn       # Character scene with markers
│   ├── Team.tscn            # Team with 4 slots
│   └── CameraRig.tscn       # Camera rig
└── BattleScene.tscn         # Main battle scene ⭐

```

## ✅ What's Implemented

- ✅ 11-state battle flow (INTRO → END_BATTLE)
- ✅ Turn-based combat with speed-based turn order
- ✅ 4v4 team battles (extensible to any size)
- ✅ Action selection: Attack, Skill, Guard, Item
- ✅ Target selection with camera focus
- ✅ Damage calculation with variance
- ✅ Status effects: Poison, Burn, Regen
- ✅ Victory conditions and team defeat
- ✅ Cinematic camera transitions
- ✅ AI-controlled enemy teams
- ✅ Signal-based modular architecture

## 🎨 Next Steps: Add Your Models

### Replace Placeholder Characters

1. Open `Scenes/Character.tscn`
2. Delete the `Model/Placeholder` node
3. Drag your `.glb` model from `Assets/GLB format/` into the `Model` node
4. Configure animations:
   - Required: `idle`, `attack`, `skill`, `hurt`, `victory`, `defeated`
   - If missing, create them or update `Character.gd` with your animation names

### Using Your Existing Models

Browse `Assets/GLB format/` - you have:
- `figurine.glb`, `figurine-large.glb` (humanoid characters)
- `animal-dog.glb`, `animal-horse.glb`, `animal-bison.glb` (creatures)
- `weapon-sword.glb`, `weapon-shield.glb` (equipment)

Example replacement in Character.tscn:
```
Model
└── figurine (imported from figurine.glb)
    └── AnimationPlayer
```

## 🔧 Customization Examples

### Change Team Size
Edit `Team.tscn`: Add/remove `Slot` markers
Update `BattleController.gd` `_create_test_teams()` loop range

### Adjust Camera Speed
Edit `CameraRig.gd`:
```gdscript
@export var transition_speed: float = 3.0  # Faster transitions
```

### Modify Character Stats
Edit `BattleController.gd` in `_create_test_teams()`:
```gdscript
stats.max_hp = 150  # Tankier heroes
stats.atk = 20      # Higher damage
stats.spd = 15      # Faster turns
```

### Add New Actions
1. Add button in `BattleScene.tscn` under `BattleUI/ActionMenu`
2. Connect signal in `BattleUI.gd`
3. Add execution logic in `BattleController.gd`

See full customization guide in [walkthrough.md](file:///C:/Users/galih/.gemini/antigravity/brain/3a233580-1384-4f40-9958-3b6f5b3e8b16/walkthrough.md)

## 🐛 Troubleshooting

**"Could not find type 'Character'" warnings?**
- These are harmless during first load
- Run the scene (F6) or restart editor to resolve

**Camera not moving?**
- Check console for errors
- Verify markers exist in Character.tscn and Team.tscn

**Battle not starting?**
- Check Output panel for `[BattleController]` logs
- Verify BattleScene hierarchy matches the implementation plan

## 📚 Documentation Files

- **[task.md](file:///C:/Users/galih/.gemini/antigravity/brain/3a233580-1384-4f40-9958-3b6f5b3e8b16/task.md)** - Implementation checklist (all ✅ complete!)
- **[implementation_plan.md](file:///C:/Users/galih/.gemini/antigravity/brain/3a233580-1384-4f40-9958-3b6f5b3e8b16/implementation_plan.md)** - Technical design document
- **[walkthrough.md](file:///C:/Users/galih/.gemini/antigravity/brain/3a233580-1384-4f40-9958-3b6f5b3e8b16/walkthrough.md)** - Complete guide with diagrams

## 🎯 Architecture Summary

**Signal-Based Design**: All systems communicate via signals
- BattleController orchestrates everything
- Camera, Teams, Characters, UI are independent
- Easy to extend without breaking existing code

**State Machine**: 11 distinct states
```
INTRO → SPAWN → TURN_START → ACTION_SELECTION → 
TARGET_SELECTION → ACTION_EXECUTION → POST_ACTION → 
CHECK_VICTORY → (loop or END_BATTLE)
```

**Modular Organization**:
- `Stats` = Data
- `Character` = Unit logic
- `Team` = Group management
- `CameraRig` = Cinematics
- `BattleController` = Orchestration
- `BattleUI` = Player input

Ready to customize and extend! 🚀
