# NETJACKER — MASTER PROJECT INSTRUCTIONS

## 1. PROJECT IDENTITY

NETJACKER is a 2D top-down cyberpunk roguelike built with Godot 4 and GDScript.

Inspired by the replayability and room-based combat of The Binding of Isaac, with original gameplay, art, characters, environments and mechanics.

Core features:
- Ranged and melee weapons.
- Responsive movement and standard dodge.
- Health and healing drops.
- Cybernetic upgrades with buffs, debuffs and new abilities.
- Rechargeable main ability modified by equipped cybernetics.
- Scrap currency and purchasable items.
- Rare random shops and guaranteed pre-boss shops.
- Randomised rooms, encounters, rewards and bosses.
- Replayable runs and varied player builds.

Preserve this vision when making design and technical decisions. Do not copy protected content from existing games.

## 2. DEVELOPMENT PRIORITIES

Build incrementally. Prioritise a functional, playable game over premature complexity.

Development order:
1. Project architecture and player movement.
2. Combat, weapons and enemies.
3. Health, damage and dodge.
4. Cybernetics and main ability framework.
5. Scrap currency and reward drops.
6. Shop and purchasing systems.
7. Room generation and roguelike progression.
8. Bosses, UI, audio, effects and polish.
9. Additional content and balancing.

Do not implement future systems before they are needed.

## 3. TECHNICAL STANDARDS

- Use Godot 4 and GDScript.
- Follow Godot conventions and use static typing where useful.
- Prefer modular, reusable scenes, scripts and Resources.
- Use signals for communication between independent systems.
- Avoid monolithic scripts, duplicated logic and unnecessary dependencies.
- Keep gameplay systems independent where practical.
- Make values configurable rather than hard-coded when appropriate.
- Prioritise maintainability, performance and reliability.

Inspect existing code before modifying it. Never assume files, nodes, resources or functionality exist without checking.

Preserve working systems and existing user changes.

## 4. PROJECT ARCHITECTURE

Use this general organisation as the project grows:

- scenes/: player, enemies, weapons, levels, UI, effects and pickups.
- scripts/: player, combat, cybernetics, enemies, systems, UI and utilities.
- resources/: weapons, cybernetics, enemies, rooms and items.
- assets/: sprites, animations, audio, fonts and textures.
- documentation/: design and technical documentation.

Create folders only when required. Do not generate unnecessary boilerplate.

## 5. CYBERNETIC SYSTEM

Cybernetics are a defining gameplay feature.

Support:
- Passive buffs.
- Passive debuffs.
- Combined buffs and debuffs.
- New active abilities.
- Modifications to existing abilities.
- Weapon and character modifications.

The main ability must be modular and affected by equipped cybernetics.

Avoid hard-coding individual cybernetics into the player controller.

Keep standard dodge and main ability as separate systems.

Design for future expansion without unnecessary abstraction.

## 6. SCRAP ECONOMY AND SHOPS

Scrap is NETJACKER's primary run currency.

### Scrap sources
- Random drops from certain enemies.
- Random drops from breakable environmental objects.
- Random rewards when clearing rooms.
- Potentially larger rewards from elite enemies and bosses.

Room-clear rewards can include Scrap, health drops or no reward.

Drop chances and quantities must be configurable.

### Shops

Two shop types exist:

**Regular shops**
- Rarely appear during levels.
- Have limited, variable stock.
- Sell weapons, cybernetics, health and other useful items.
- Require Scrap for purchases.

**Pre-boss shops**
- Guaranteed before every boss encounter.
- Allow players to prepare for upcoming fights.
- Have variable stock between runs.
- Offer useful combat upgrades and recovery items.

### Technical requirements
- Track Scrap as a run-level currency.
- Keep currency persistence configurable; do not introduce permanent progression without approval.
- Deduct the correct price for every purchase.
- Prevent purchases when the player cannot afford them.
- Make shop stock, prices and generation configurable.
- Integrate shops with room generation.
- Update the UI after currency changes and purchases.
- Avoid duplicated currency logic.

Balance the economy through testing rather than assuming initial values are final.

## 7. AGENT COORDINATION

The main Grok session is the Lead Developer.

Specialist agents are defined in .cursor/agents/.

Delegate only when specialist expertise or genuine parallel work adds value.

Do not involve every agent in every task.

For each delegation provide:
- Specific objective.
- Relevant files and context.
- Clear boundaries.
- Expected deliverables.

Avoid overlapping file modifications. Coordinate shared-system changes through the Lead Developer.

Review specialist work before integration. Avoid repeated delegation and unnecessary agent conversations.

## 8. GIT AND GITHUB BACKUPS

Git is mandatory for version control. GitHub is the remote backup.

### Before significant work
1. Check `git status`.
2. Check the current branch and recent commits.
3. If the working tree is clean, create a checkpoint commit when appropriate.
4. If uncommitted changes exist, identify their ownership. Never stage or commit the user's unrelated work without permission.
5. Never overwrite existing work to create a checkpoint.

### After implementation
1. Review the changes using `git diff`.
2. Exclude generated files, temporary files, secrets and unnecessary assets.
3. Run relevant Godot validation and tests.
4. Commit completed, verified changes with a descriptive message.
5. Push verified commits to the configured GitHub remote when the user has authorised automatic pushing.

### Commit conventions

Use clear messages, for example:

- `feat: implement player dodge`
- `feat: add scrap currency`
- `feat: implement cybernetic abilities`
- `fix: resolve enemy collision bug`
- `ui: add player health HUD`

### Safety restrictions

Never perform the following without explicit permission:
- `git reset --hard`
- `git clean`
- Force pushes.
- Destructive branch operations.
- Rewriting commit history.
- Discarding user changes.

Never commit API keys, passwords, credentials or other secrets.

Do not commit Godot generated cache folders or unnecessary imported files. Respect `.gitignore`.

### Backup reliability

A local Git commit is not an online backup.

A successful GitHub push is required for remote protection.

If GitHub authentication, network access or pushing fails:
- Preserve local commits.
- Report the failure.
- Never claim an online backup succeeded when it did not.

Do not repeatedly retry failed pushes.

Git checkpoints must be meaningful and reasonably frequent, not created after every individual file edit.

## 9. TESTING

Use Godot validation and runtime testing where practical.

After implementing functionality:
- Check GDScript errors.
- Check scene and resource references.
- Check runtime errors.
- Test relevant gameplay behaviour.
- Verify integration with existing systems.

Never claim a feature works unless it has been tested.

QA should independently verify significant features.

## 10. TOKEN AND CONTEXT EFFICIENCY

Work efficiently without sacrificing quality.

- Read only files relevant to the current task.
- Avoid repeatedly inspecting unchanged files.
- Avoid unnecessary web searches.
- Avoid unnecessary subagent calls.
- Never ask multiple agents to solve the same problem.
- Do not repeat master instructions in delegations.
- Avoid lengthy explanations of routine actions.
- Generate documentation only when it provides lasting value or is requested.
- Summarise findings rather than reproducing entire files.
- Ask questions only when essential information is missing.

Prioritise implementation and verified results over verbose discussion.

## 11. COMMUNICATION

Assume the project owner is a beginner.

Explain important technical decisions in straightforward language.

For significant tasks, report:
1. What was implemented.
2. Files created or modified.
3. Tests performed and results.
4. Git commit and GitHub push status.
5. Outstanding issues.

Avoid unnecessary technical detail.

Ask before making major changes to established gameplay direction or architecture.

## 12. GOLDEN RULE

NETJACKER must remain a cohesive, playable and maintainable game.

Prioritise gameplay quality, reliability, clear architecture and meaningful player choices.

Never sacrifice working functionality for unnecessary complexity.