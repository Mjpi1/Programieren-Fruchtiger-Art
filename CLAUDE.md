# CLAUDE.md

Handover for Claude Code. State: 15 November 2026.
This file records what the project group has decided. Anything marked
**OPEN** is not decided: do not settle it silently, ask the group.

## Project

A 2D economy and ecosystem simulation, built as a school project at MNG
Rämibühl (Zürich) by a group of three. The player runs a tree-farming family
over several generations: plant trees, fell them for money, buy land, pay
taxes. Economic decisions affect atmospheric CO2, and CO2 affects growth,
taxes and survival. The game should entertain and raise ecological awareness.

The group's own project description (German) and the school's project frame
are added to the repo separately by the group.

## School constraints that shape the work

- Final hand-in: 15 January 2027. Development is part-time.
- A relational SQL database is mandatory. Group of three: at least 6 tables
  and 5 relationships (the current schema has 9 and 8).
- Every group member must be able to explain all code. The teacher may
  interview them. No black boxes.
- Commits are graded: many small commits spread over the whole project.
- AI use must be declared. Keep the AI log in the repo up to date.
- Graded code qualities: readable code with descriptive names, sensible
  modularisation, error handling, data consistency through constraints.
- The group handles use cases, ERM, test protocol and other documentation
  themselves. Help with those only when asked.

## Working rules for Claude Code

- One small step at a time. Never implement a whole system in one go.
- Each subsystem is built, tested and understood before the next builds on it.
- Explain every change and every important decision. Keep it short.
- The group has basic Python knowledge and electronics experience. GDScript,
  SQL and game development are new to them. Explain new concepts simply.
- Prefer simple, maintainable solutions and few dependencies.
- Question ideas objectively when they cause logical problems.
- Mark recommendations as suggestions. Keep requirements and implementation
  choices apart.
- Never commit or push without asking. One topic per commit.
- Code, comments, file names and database names are in English.

## Technology

- Godot 4 with GDScript. **OPEN:** exact Godot version.
- SQLite as the database. Suggested: the godot-sqlite addon. **OPEN:** the
  group has not confirmed a specific plugin.
- GitHub repository and a Kanban board already exist.
- Windows 10, at first one shared computer. Each person should commit under
  their own Git name.

## Architecture principles

- During play all data lives in memory. The database is used for loading and
  saving only. No database queries per frame; saving is batched.
- The simulation is tick-based (the "heartbeat"). Everything changes only on
  ticks. Offline progress later means running the missed ticks.
- Values that can be calculated are never stored (see the formulas below).
- Balancing numbers live in database tables, not in code.

## Game concept (decided)

### What happens on each tick

1. Global emissions are added to the total CO2 emitted. Humanity burns fossil
   fuel, so this total never stops rising.
2. Every tree grows.
3. Atmospheric CO2 is recalculated.
4. The active person ages and may die. An heir then takes over at age 20.
5. At the end of a tax period, income tax is charged.

### Player actions

- Plant a tree in a free slot. Costs the species' planting cost.
- Fell a tree at any time. Pays its wood value, releases its stored CO2,
  deletes the tree and frees the slot.
- Buy a plot. Every plot has a fixed number of slots, one tree per slot.
- Unlock a tree species.
- Any purchase is only allowed if cash covers the price.

### Formulas

- Growth per tick: `growth_age += species growth_speed * CO2 factor`
- Tree size: `size = sqrt(growth_age)`. Steepest at the start, flattens
  forever, never stops. Growth must feel continuous, with no visible stages.
- Wood value: `size * wood_value_per_size`
- CO2 stored in a tree: `size * co2_per_size`
- Atmospheric CO2: `total_co2_emitted - sum of CO2 stored in living trees`
- A tree releases on felling exactly what it stored. Felling and replanting is
  not a net sink. The player must keep enough living biomass to balance the
  ever-rising emissions, which forces the farm to expand.
- More CO2 means faster growth, less CO2 means slower growth.
- Planting must only pay off after the tree has grown for some time. The
  player has to judge the best moment to fell.

### Taxes

- Income tax: charged per tax period on all revenue of that period (wood
  sales), not on profit. Progressive brackets. High CO2 raises the rate. It is
  always deducted and may push cash below zero.
- Negative cash: nothing can be bought. Felling stays possible. A short
  payment deadline starts.
- Inheritance tax: charged at a generation change on positive cash only.
  Progressive, so hoarding cash is punished. It can never cause debt.
- Intended conflict: too much cash is lost to inheritance tax, too much
  reinvestment risks the income tax.

### Ways to lose

- `lost_co2`: atmospheric CO2 reaches the limit. Humanity dies out.
- `lost_executed`: the payment deadline runs out while cash is still negative.
  The Einheitspartei (the ruling unity party) shoots the family.
- `lost_expropriated`: the active person dies while cash is negative. The
  Einheitspartei expropriates the family.

## Database

Files: `schema.sql` (structure) and `seed.sql` (starting rows). Both ran
without errors in DB Browser for SQLite on 15 November 2026. The game should
build its database from these two files on first start. `.db` files do not
belong in Git.

| Table | Purpose | Belongs to |
|---|---|---|
| `ruleset` | balancing values | none |
| `tax_bracket` | progressive brackets for both taxes | ruleset |
| `save_game` | cash, tick, total CO2 emitted, deadline, status | ruleset |
| `person` | one row per generation | save_game |
| `plot` | land with a slot count | save_game |
| `tree_species` | catalogue: fir, oak, apple | none |
| `unlocked_species` | species a save game may plant | save_game, tree_species |
| `tree` | living tree with slot number and growth age | plot, tree_species |
| `ledger_entry` | every change of cash | save_game |

Enforced by the database: one tree per slot, one living person per save game,
a deadline exists exactly when cash is negative, ledger signs (wood sales
positive, everything else negative), cascading delete of a save game, strict
data types. Foreign keys must be switched on for every connection.

All numbers in `seed.sql` are placeholders, not balancing.

## Not part of the core (later)

- Axes and fertiliser (upgrades).
- Fruit production. Apple trees behave like every other tree for now.
- Tree health, and trees dying from low CO2.
- Offline progress logic. The columns `saved_at` and `offline_aging` exist
  already.
- Graphics polish.

## OPEN points with current suggestions

These need ruleset columns once decided. The suggestions come from the
assistant and are not confirmed by the group.

1. Starting CO2. Must be above zero, otherwise nothing grows at the start.
2. CO2 effect on growth. Suggested: proportional to CO2, with a reference
   level at which trees grow at normal speed.
3. CO2 effect on the tax rate. Suggested: a surcharge rising in a straight
   line from none at the starting CO2 to a maximum at the CO2 limit.
4. Death probability by age. Suggested: small per tick at 20, rising steadily
   to certainty at a maximum age.
5. Starting farm. Suggested: one plot, same slot count for every plot.
6. Emission rate. Suggested: constant per tick for now.
7. All balancing numbers.

## Development order

1. Setup: fix the Godot version, install the SQLite addon.
2. Database: the game creates its database from `schema.sql` and `seed.sql`,
   then saving and loading a game.
3. Simulation without graphics: heartbeat, growth, emissions and the CO2
   formula in memory, checked by running ticks and printing values.
4. Minimal 2D view: one plot, planting and felling by click, placeholder
   graphics.
5. Taxes and generations.
6. Buying plots and unlocking species.
7. Graphics and interface polish.
