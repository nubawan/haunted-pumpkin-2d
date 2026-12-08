# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Haunted Pumpkin 2D: a small Unity 2D wave-survival shooter. The player pumpkin moves left/right and shoots; zombies (ground) and bats (air) chase it in waves.

- Unity **6000.0.46f1** (see `ProjectSettings/ProjectVersion.txt`), URP 2D, TextMeshPro for UI.
- All game code is in `Assets/Scripts/` (plain MonoBehaviours, no namespaces, no asmdefs).
- `Gameplay ss/` holds screenshots; `Assets.rar` is an archived copy of Assets, not used by the build.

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
