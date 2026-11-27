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
are added to the repo separately by the group. The project description is
old. Where it disagrees with this file, this file is right.

## School constraints that shape the work

- Final hand-in: 15 January 2027. Development is part-time.
- A relational SQL database is mandatory. Group of three: at least 6 tables
  and 5 relationships (the current schema has 9 and 8), and at least 7 use
  cases.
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

- Godot 4.7 with GDScript. The Godot project is in the folder
  `programieren-fruchtiger-art`.
- SQLite as the database, through the godot-sqlite addon, version 4.9
  (https://github.com/2shady4u/godot-sqlite). It is installed in
  `programieren-fruchtiger-art/addons/godot-sqlite` and gives GDScript the
  class `SQLite`. Only the Windows files of the addon are installed, to keep
  the repository small.
- GitHub repository and a Kanban board already exist.
- Windows 10, one shared computer. All commits go out under the same Git name
  and account. The group has decided that this does not matter.

## Architecture principles

- During play all data lives in memory. The database is used for loading and
  saving only. No database queries per frame; saving is batched.
- The simulation advances in ticks (the "heartbeat"). The heartbeat is only
  our way of handling time as developers. It is not a game mechanic.
- The game must not feel tick-based. It must feel continuous. The player never
  waits for a tick: actions such as felling work at any moment and take effect
  at once.
- Offline progress later means running the missed ticks.
- Values that can be calculated from other stored data should not be stored.
  This is a guideline, not a fixed law: when storing is more sensible (for
  example a constraint the database must enforce), store the value and list
  the exception under "Decisions" below.
- Balancing numbers live in database tables, not in code.

## Game concept (decided)

### What the heartbeat does

Ticks are very short, so that the game feels continuous. The tick length is
set by whatever has to happen most often (probably tree growth). Not
everything happens on every tick: slower things such as ageing and emissions
only happen every so many ticks. The tick length and these intervals are not
fixed and must stay easy to change during development.

- Trees grow.
- Global emissions are added to the total CO2 emitted. Humanity burns fossil
  fuel, so this total keeps rising for the whole game. Whether it rises in a
  straight line or by some other function is not decided.
- Atmospheric CO2 is recalculated.
- The active person ages and may die. There is always an heir, who then takes
  over at age 20. The family never dies out on its own.
- At the end of a tax period, income tax is charged.

### Player actions

- Plant a tree in a free slot. Costs the species' planting cost.
- Fell a tree at any time. Pays its wood value, releases its stored CO2,
  deletes the tree and frees the slot.
- Buy a plot. Every plot has a fixed number of slots, one tree per slot.
- Unlock a tree species.
- Any purchase is only allowed if cash covers the price.

### Rules the formulas must follow

No formula is fixed. The group writes simple starting formulas themselves and
balances them once a playable test version exists. Do not invent formulas or
settle them silently. Whatever formulas are used must follow these rules:

- Trees grow continuously, with no visible stages.
- Each tree stores a growth number, which is its size at the moment. Its
  wood value and the CO2 it holds are calculated from the growth number and
  a species-specific factor. Growth speed per tick is calculated from the
  current atmospheric CO2 and the species' base growth speed.
- A tree can be felled at any time. Felling gives off exactly as much CO2 as
  the tree took out of the atmosphere while growing. Felling and replanting is
  therefore not a net sink.
- The player must keep enough living trees to balance the ever-rising
  emissions, which forces the farm to expand.
- More CO2 means faster growth, less CO2 means slower growth.
- Planting must only pay off after the tree has grown for some time. The
  player has to judge the best moment to fell.

### Taxes

- Income tax: charged per tax period on all revenue of that period (wood
  sales), not on profit. Progressive brackets. High CO2 raises the rate. It is
  always deducted and may push cash below zero.
- Negative cash: nothing can be bought. Felling stays possible. A short
  payment deadline starts. It ends as soon as cash is zero or positive again.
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
without errors in DB Browser for SQLite on 15 November 2026. The group
ran without errors in DB Browser for SQLite on 20 November 2026 (the latest
version). The game should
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
| `tree` | living tree with slot number, planting tick and growth number (size) | plot, tree_species |
| `ledger_entry` | every change of cash | save_game |

Enforced by the database: one tree per slot, one living person per save game,
a deadline exists exactly when cash is negative, ledger signs (wood sales
positive, everything else negative), cascading delete of a save game, strict
data types. Foreign keys must be switched on for every connection.

All numbers in `seed.sql` are placeholders, not balancing.

CO2 held by a tree is calculated as growth number × species CO2 factor. This
is exact only if the growth number never decreases and each unit of growth
takes the same amount of CO2 from the air (the species factor). See Decisions.

The schema was designed by the assistant around its own earlier formulas
(for example the columns `growth_speed`, `wood_value_per_size` and
`co2_per_size`, and the formula comments at the top of `schema.sql`). It
is a starting point, not a requirement, and may change once the group has
written its own formulas.

## Decisions

Decided by the group, most recent first. Add new decisions here as soon as
they are made.

- 27 November 2026: Testing balancing values set in `seed.sql` so the first
  simulation can start. Taxes stay a flat 50% (one bracket per tax, at 0).
  Trees: fir takes 0.1 ppm of CO2 per growth unit, oak 0.2, apple 0.15. With
  9 fir trees the uptake (0.9 ppm per tick) is close to the emissions (1 ppm
  per tick). All values can be changed later.
- 27 November 2026: `save_game` to `person` stays 1 : n. Past generations
  are kept as rows; exactly one row per save game is living (`death_tick`
  empty).
- 27 November 2026: A new heir is a new row in `person` (generation + 1,
  start_tick = the tick of the death). The old row keeps its death_tick.
- 25 November 2026: Tree age is not stored. It is calculated as the current
  tick minus `planted_tick`, which is stored on the `tree` row when the tree
  is planted. This is needed for the growth formula's t.
- 20 November 2026: Income tax and inheritance tax are a flat 50% for now.
  Progression can be added later as more brackets. The database stores this
  as one bracket per tax, starting at 0.
- 20 November 2026: Death is checked once a year (every 1 / years_per_tick
  ticks). The death chance is 0.1% at age 20, plus 0.1% for each further
  year. Stored in `ruleset` as `death_chance_at_20` and
  `death_chance_per_year`.
- 20 November 2026: The payment deadline is stored as an absolute end tick
  (`tax_deadline_tick`), not as a countdown.
- 20 November 2026: Emissions are 1 ppm per tick (`emission_per_tick` = 1.0).
- 20 November 2026: Starting CO2 is stored in `ruleset` as `starting_co2`
  (400). The growth formula's CO2 reference uses the same value.
- 20 November 2026: Tree growth. Each tick, the tree's growth number increases
  by the t-th root of (x · y), where:
  - x = species growth factor (the species' base growth speed),
  - y = CO2 factor = current atmospheric CO2 / 400 (so y = 1 at the starting
    400 ppm),
  - t = tree age in ticks + 0.1, so t is never 0. (A balancing factor for
    the age may be added later; it is not decided.)
  Growth number = sum of these per-tick increases since planting. Young trees
  grow fast, large trees grow slowly. The growth number only increases, so
  the CO2 held rule above still holds.

- 18 November 2026: CO2 held by a tree = growth number × species CO2 factor.
  Condition: the growth number only increases (it is the accumulated size),
  and each unit of growth takes the same CO2 from the air. Then felling
  releases exactly the CO2 that was taken in.
- 18 November 2026: Starting atmospheric CO2 is 400 ppm.
- 18 November 2026: Ageing and CO2 emissions happen every tick.
- 18 November 2026: Death chance per year of age: 1 per mille at age 20,
  plus 1 per mille for each further year.
- 18 November 2026: Starting farm: one plot with 3 × 3 = 9 empty slots, no
  trees at the start.
- 18 November 2026: Emission rate stays constant (`emission_per_tick`).
- 18 November 2026: No effect of CO2 on the tax rate for now. Can be added
  later.
- 18 November 2026: Wood value = growth number × species wood factor.
- 18 November 2026: Atmospheric CO2 = starting CO2 + total CO2 emitted − CO2
  held by all living trees. Felling therefore releases the tree's CO2
  automatically.
- 18 November 2026: Loss checks run every tick: CO2 at or above the CO2 limit
  loses (`lost_co2`). If cash is negative, the payment countdown goes down by
  one each tick; at zero the family is executed (`lost_executed`). If cash is
  zero or positive, the countdown is reset to its full length.

- 18 November 2026: One ruleset for now. Each save game points to a ruleset,
  so more rulesets can be added later without changing the structure.
- 18 November 2026: A tree's growth number is its size. The column
  `growth_age` is replaced by a growth number, which changes as CO2 changes.
  Wood value and CO2 held are calculated from it (growth number × species
  factor), not stored.
- 18 November 2026: Exception to "do not store calculated values": cash is
  stored in `save_game`, with `ledger_entry` as the history. Reason: the
  database must enforce "a deadline exists exactly when cash is negative",
  and a CHECK constraint cannot sum another table.
- 18 November 2026: Ruleset tick length is fixed at 1 second for now. It is a
  balancing value, so it can be changed later. Stored as `seconds_per_tick`.
- 18 November 2026: Testing ruleset 'standard' set in `seed.sql`: starting
  cash 1000, tax interval 120 ticks, payment deadline 60 ticks, plot price
  2000. All values are testing values, not balanced.
- 15 November 2026: The heir takes over when the active person dies, so the
  generation change is random. Not at a fixed age.

## Megalomaniac extras (not part of the core)

These are only added if there is enough time left after the core is finished.
Do not build them, and do not prepare for them, before the core is done.

- Axes and fertiliser (upgrades).
- Fruit production. Apple trees behave like every other tree for now.
- Tree health, and trees dying from low CO2.
- Offline progress logic. The columns `saved_at` and `offline_aging` exist
  already.
- Graphics polish.

## OPEN points

Not decided. Formulas and numbers come from the group (see "Rules the
formulas must follow"). Ask, do not settle them.

1. Whether the tree age in the root index needs a balancing factor.
2. Progressive tax brackets. For now both taxes are a flat 50%. The shape of
   a progression is still open.
3. Tax period length and payment deadline length. The group treats this as
   part of balancing.
4. All balancing numbers.

## Development order

1. Setup: install the SQLite addon. Done on 15 November 2026.
2. Database: the game creates its database from `schema.sql` and `seed.sql`,
   then saving and loading a game.
3. Simulation without graphics: heartbeat, growth, emissions and the CO2
   formula in memory, checked by running ticks and printing values.
4. Minimal 2D view: one plot, planting and felling by click, placeholder
   graphics.
5. Taxes and generations.
6. Buying plots and unlocking species.
7. Graphics and interface polish.
