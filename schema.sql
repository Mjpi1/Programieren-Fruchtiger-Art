-- schema.sql
-- First database schema for the tree farm game (SQLite).
-- Run once on a new database file. Foreign keys must be switched on
-- for every connection: PRAGMA foreign_keys = ON;
--
-- Not stored on purpose (always calculated from stored data):
--   atmospheric CO2 = total_co2_emitted - CO2 stored in living trees
--   tree age (ticks) = current tick - planted_tick
--   tree size       = growth_number (the tree's size at the moment)
--   wood value      = growth_number * wood_value_per_size
--   CO2 held        = growth_number * co2_per_size
--   person age      = 20 + (current tick - start_tick) * years_per_tick

PRAGMA foreign_keys = ON;

-- Balancing values. A save game points to exactly one ruleset.
CREATE TABLE ruleset (
    id                     INTEGER PRIMARY KEY,
    name                   TEXT    NOT NULL UNIQUE,
    starting_cash          INTEGER NOT NULL CHECK (starting_cash >= 0),
    emission_per_tick      REAL    NOT NULL CHECK (emission_per_tick > 0),
    co2_limit              REAL    NOT NULL CHECK (co2_limit > 0),
    tax_interval_ticks     INTEGER NOT NULL CHECK (tax_interval_ticks > 0),
    payment_deadline_ticks INTEGER NOT NULL CHECK (payment_deadline_ticks > 0),
    seconds_per_tick       REAL    NOT NULL CHECK (seconds_per_tick > 0),
    years_per_tick         REAL    NOT NULL CHECK (years_per_tick > 0),
    plot_price             INTEGER NOT NULL CHECK (plot_price >= 0),
    starting_co2           REAL    NOT NULL CHECK (starting_co2 > 0),
    death_chance_at_20     REAL    NOT NULL CHECK (death_chance_at_20 BETWEEN 0 AND 1),
    death_chance_per_year  REAL    NOT NULL CHECK (death_chance_per_year BETWEEN 0 AND 1)
) STRICT;

-- Progressive tax: the rate applies from the threshold upwards.
CREATE TABLE tax_bracket (
    id         INTEGER PRIMARY KEY,
    ruleset_id INTEGER NOT NULL REFERENCES ruleset (id) ON DELETE CASCADE,
    tax_type   TEXT    NOT NULL CHECK (tax_type IN ('income', 'inheritance')),
    threshold  INTEGER NOT NULL CHECK (threshold >= 0),
    rate       REAL    NOT NULL CHECK (rate >= 0 AND rate <= 1),
    UNIQUE (ruleset_id, tax_type, threshold)
) STRICT;

-- One row per saved game.
-- cash may be negative, but only income tax can cause that.
-- While cash is negative a deadline is running; otherwise there is none.
CREATE TABLE save_game (
    id                INTEGER PRIMARY KEY,
    name              TEXT    NOT NULL UNIQUE,
    ruleset_id        INTEGER NOT NULL REFERENCES ruleset (id),
    cash              INTEGER NOT NULL,
    tick              INTEGER NOT NULL DEFAULT 0 CHECK (tick >= 0),
    total_co2_emitted REAL    NOT NULL DEFAULT 0 CHECK (total_co2_emitted >= 0),
    tax_deadline_tick INTEGER,
    status            TEXT    NOT NULL DEFAULT 'running'
                      CHECK (status IN ('running', 'lost_co2',
                                        'lost_executed', 'lost_expropriated')),
    offline_aging     INTEGER NOT NULL DEFAULT 0 CHECK (offline_aging IN (0, 1)),
    saved_at          TEXT    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK ((cash < 0) = (tax_deadline_tick IS NOT NULL))
) STRICT;

-- One row per generation. death_tick is NULL for the living person.
CREATE TABLE person (
    id           INTEGER PRIMARY KEY,
    save_game_id INTEGER NOT NULL REFERENCES save_game (id) ON DELETE CASCADE,
    generation   INTEGER NOT NULL CHECK (generation >= 1),
    start_tick   INTEGER NOT NULL CHECK (start_tick >= 0),
    death_tick   INTEGER CHECK (death_tick IS NULL OR death_tick >= start_tick),
    UNIQUE (save_game_id, generation)
) STRICT;

-- At most one living person per save game.
CREATE UNIQUE INDEX one_living_person
    ON person (save_game_id) WHERE death_tick IS NULL;

-- A piece of land with a fixed number of tree slots.
CREATE TABLE plot (
    id            INTEGER PRIMARY KEY,
    save_game_id  INTEGER NOT NULL REFERENCES save_game (id) ON DELETE CASCADE,
    slot_count    INTEGER NOT NULL CHECK (slot_count > 0),
    purchase_tick INTEGER NOT NULL CHECK (purchase_tick >= 0)
) STRICT;

-- Catalogue of tree species. unlock_cost 0 = available from the start.
CREATE TABLE tree_species (
    id                  INTEGER PRIMARY KEY,
    name                TEXT    NOT NULL UNIQUE,
    planting_cost       INTEGER NOT NULL CHECK (planting_cost >= 0),
    growth_speed        REAL    NOT NULL CHECK (growth_speed > 0),
    wood_value_per_size REAL    NOT NULL CHECK (wood_value_per_size > 0),
    co2_per_size        REAL    NOT NULL CHECK (co2_per_size > 0),
    unlock_cost         INTEGER NOT NULL CHECK (unlock_cost >= 0)
) STRICT;

-- Which species a save game may plant.
CREATE TABLE unlocked_species (
    save_game_id    INTEGER NOT NULL REFERENCES save_game (id) ON DELETE CASCADE,
    tree_species_id INTEGER NOT NULL REFERENCES tree_species (id),
    PRIMARY KEY (save_game_id, tree_species_id)
) STRICT;

-- A living tree. Felling deletes the row, which frees the slot.
CREATE TABLE tree (
    id              INTEGER PRIMARY KEY,
    plot_id         INTEGER NOT NULL REFERENCES plot (id) ON DELETE CASCADE,
    slot_number     INTEGER NOT NULL CHECK (slot_number >= 0),
    tree_species_id INTEGER NOT NULL REFERENCES tree_species (id),
    planted_tick    INTEGER NOT NULL CHECK (planted_tick >= 0),
    growth_number   REAL    NOT NULL DEFAULT 0 CHECK (growth_number >= 0),
    UNIQUE (plot_id, slot_number)
) STRICT;

-- Every change of cash. Income is positive, expenses are negative.
-- Income tax is calculated from the wood_sale entries of a tax period.
CREATE TABLE ledger_entry (
    id           INTEGER PRIMARY KEY,
    save_game_id INTEGER NOT NULL REFERENCES save_game (id) ON DELETE CASCADE,
    tick         INTEGER NOT NULL CHECK (tick >= 0),
    entry_type   TEXT    NOT NULL
                 CHECK (entry_type IN ('wood_sale', 'planting', 'plot_purchase',
                                       'species_unlock', 'income_tax',
                                       'inheritance_tax')),
    amount       INTEGER NOT NULL,
    CHECK ((entry_type = 'wood_sale' AND amount >= 0)
        OR (entry_type <> 'wood_sale' AND amount <= 0))
) STRICT;

CREATE INDEX ledger_by_save_and_tick ON ledger_entry (save_game_id, tick);
