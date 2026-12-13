# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Haunted Pumpkin 2D: a small Unity 2D wave-survival shooter. The player pumpkin moves left/right and shoots; zombies (ground) and bats (air) chase it in waves.

- Unity **6000.0.46f1** (see `ProjectSettings/ProjectVersion.txt`), URP 2D, TextMeshPro for UI.
- All game code is in `Assets/Scripts/` (plain MonoBehaviours, no namespaces, no asmdefs).
- `Gameplay ss/` holds screenshots; `Assets.rar` is an archived copy of Assets, not used by the build.
- **Active development moved to the Godot port in `godot/`** (no Unity license on this machine). See "Godot port" below; the Unity sections describe the original project only.

## Godot port (`godot/`)

Godot **4.8-stable**, GDScript, GL Compatibility renderer, 1280x720 viewport (`canvas_items` + `expand`). Godot is installed self-contained at `D:\Godot` (exe `D:\Godot\Godot_v4.8-stable_win64_console.exe`, export templates under `D:\Godot\editor_data\export_templates\4.8.stable\`).

Commands (run from `godot/`, `G` = the Godot exe):
- Tests: `"$G" --headless --path . res://tests/tests.tscn` (prints `passed N, failed M`; exit 1 on any failure; a test that crashes counts as failed).
- Balance sim: `"$G" --headless --path . res://tests/sim.tscn` (autoplay bot runs, prints wave/time/score/coins per run).
- Screenshot: `"$G" --path . res://tests/shot.tscn -- scene=res://scenes/game.tscn wait=3 out=C:/path/x.png [--autoplay] [click=x,y] [w=1600 h=720]` (not headless).
- Web export: `"$G" --headless --path . --export-release "Web" ../build/web/index.html`. Single-threaded build, so no COOP/COEP headers are needed. Serve `build/web/` over HTTP to test (`python -m http.server`).
- Play with the bot: run the game with user arg `-- --autoplay`.

Architecture:
- Scenes are a root node + script; all nodes and UI are built in code. Flow: `splash.tscn` → `menu.tscn` → `game.tscn`.
- Autoloads: `Save` (`user://save.cfg`: coins, best score/wave, shop levels, mute; corrupt file falls back to defaults) and `Music` (bgm loop + shoot sfx, mute on bus 0).
- `scripts/rules.gd` (`Rules`): all tuning in one place: enemy stats, `wave_plan(n)`, `enemy_hp`, upgrades + caps, shop costs, `base_stats(shop)`. Balance changes go here; re-run the sim after.
- `scripts/game.gd`: state machine `play | pick | paused | over`. All gameplay runs in `step(delta)` so tests drive it frame by frame. Collision is manual distance checks. Every enemy removal must go through `kill_enemy`/`remove_enemy` or the wave never clears.
- Loop: wave spawns from a queue → player auto-fires at nearest enemy (tap/click also deals 1 damage) → wave clear banks coins and offers 3 upgrade cards → game over banks coins and records best. Coins buy permanent upgrades in the menu shop.
- `scripts/ui.gd` (`UI`): colors, sprite regions inside `assets/spritesheet.png` etc., and widget helpers. `enemy.gd`, `seed.gd`: per-entity motion and drawing.
- Input: A/D/arrows, on-screen arrows in the bottom corners for touch, Esc/P pause, 1/2/3 pick a card. Focus loss/app pause releases touches and pauses.

## Build / run / test

No CLI build script, linter, or tests exist. Work is done in the Unity Editor:
- Open the project folder in Unity Hub with 6000.0.46f1, open `Assets/Scenes/SplashScreen.unity` (build index 0), press Play.
- Gameplay alone: open `Assets/Scenes/MainScene.unity` and Play.
- Headless compile check: `"<Unity.exe path>" -batchmode -quit -projectPath . -logFile -` (compile errors appear in the log).
- `com.unity.test-framework` is installed but there are no test assemblies yet; adding tests needs an `.asmdef` under e.g. `Assets/Tests/`.

`.csproj`/`.sln` are gitignored; Unity regenerates them.

## Scene flow

Build order (`ProjectSettings/EditorBuildSettings.asset`): SplashScreen → MainMenu → Instructions → MainScene, plus Credits. Scenes are loaded **by name string** in `SplashScreenController`, `MainMenuController`, `InstructionsController`, `CreditsMenu`, `GameOverUIController`, `PlayerHealth`. Renaming a scene means updating those strings and the build settings.

`MusicPlayer` is a `DontDestroyOnLoad` singleton, so music carries across scenes.

## Gameplay architecture (MainScene)

- **WaveManager** drives the loop: each wave it sets `enemiesAlive = zombies + bats`, starts `EnemySpawner.SpawnWave(zombies, bats)` as a coroutine, waits until `enemiesAlive <= 0`, then 2 s, then the next wave. Zombies = `2 + wave`; bats only on even waves (`1 + wave/2`).
- **EnemySpawner** instantiates `zombie.prefab` / `bat.prefab` at hardcoded positions (zombies y = -2.7, bats y = 1.5). Its `SpawnZombieRoutine`, `SpawnZombie`, `SpawnBat`, `Die` are leftovers from an older timed-spawn design and are never started.
- **EnemyHealth** (on both prefabs) is the live kill path: `KillEnemy()` notifies `EnemySpawner.ZombieKilled()`, `WaveManager.EnemyDied()` and `ScoreManager.instance.AddScore(1)`. Any new way to remove an enemy must call `WaveManager.EnemyDied()` or the wave never ends.
  - Damage comes from `Bullet` (trigger with tag `Enemy`) and from clicking the enemy (`OnMouseDown`). `TakeDamage` ignores a bullet unless its direction points from the player toward the enemy (dot ≥ 0.5).
- **ZombieHealth** is also on `zombie.prefab` but nothing calls its `TakeDamage`; it is legacy.
- **ZombieMovement** (Rigidbody2D, horizontal only) finds the player by tag `Player` and damages it via `OnTriggerEnter2D`. **BatMovement** flies straight at the player found by GameObject name `"PlayerPumpkin"` and has no damage code of its own.
- **PlayerHealth**: on damage triggers `DamageFlash` (found via `FindObjectOfType`) and `CameraShake` (on `Camera.main`); at 0 HP shows the game-over UI and sets `Time.timeScale = 0` after 0.1 s realtime. Every scene change from game over must reset `Time.timeScale = 1`.
- **ScoreManager**: static `instance` singleton, scene-local (not persisted).

## Input

`activeInputHandler: 2` (both systems), but code uses only the **legacy** `UnityEngine.Input` API. The `InputSystem_Actions.inputactions` asset is unused.
- `PumpkinMovement`: `Horizontal` axis to move, left mouse to shoot (direction from `spriteRenderer.flipX`, `firePoint` flips to ±0.4 x). Jump logic in `FixedUpdate` is commented out, so Space and `Jump()` currently do nothing.
- `TouchInputController`: swipe > 50 px sets move direction via `PumpkinMovement.SetMoveDirection`; tap calls `Jump()`. Note `Update()` in `PumpkinMovement` overwrites `moveInput` from the keyboard axis every frame, which competes with touch input.

## Scene/prefab wiring to keep in mind

- Tags in use: `Player`, `Enemy`, `Ground`. Player object must be named `PlayerPumpkin` and tagged `Player`.
- Many references are set in the Inspector (`bulletPrefab`, `firePoint`, `groundCheck`, `gameOverUI`, `healthText`, `scoreText`, `waveText`, `spawner`). Changing a public field name breaks the serialized link in `.unity`/`.prefab` files; use `[FormerlySerializedAs]` when renaming.
- Always commit `.meta` files with their assets; scripts are bound to prefabs/scenes by the GUID in the `.meta`.
